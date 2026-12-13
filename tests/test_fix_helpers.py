import io
import json
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest import mock


REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO / "fix"))
import fix_state


class NginxPlanTests(unittest.TestCase):
    def make_config(self, temporary, body):
        root = Path(temporary)
        (root / "conf.d").mkdir()
        main = root / "nginx.conf"
        main.write_text("events {} http { include conf.d/*.conf; }", encoding="utf-8")
        (root / "conf.d" / "site.conf").write_text(body, encoding="utf-8")
        return root, main

    def plan(self, code, body):
        with tempfile.TemporaryDirectory() as temporary:
            root, main = self.make_config(temporary, body)
            with mock.patch.object(fix_state, "NGINX_ROOT", root), \
                    mock.patch.object(fix_state, "NGINX_MAIN", main):
                return fix_state.nginx_plan(code)

    def test_web04_disables_autoindex(self):
        changes = self.plan("WEB-04", "server { location / { autoindex on; } }")
        result = b"".join(changes.values()).decode("utf-8")
        self.assertIn("autoindex off;", result)
        self.assertNotIn("autoindex on;", result)

    def test_web16_adds_global_server_tokens_directive(self):
        changes = self.plan("WEB-16", "server { listen 80; }")
        result = b"".join(changes.values()).decode("utf-8")
        self.assertIn("http {\n    server_tokens off;", result)

    def test_web18_and_web19_disable_active_directives(self):
        body = "server { dav_methods PUT DELETE; dav_ext_methods PROPFIND; ssi on; }"
        for code, directive in (("WEB-18", "dav_methods"), ("WEB-18", "dav_ext_methods"),
                                ("WEB-19", "ssi")):
            with self.subTest(code=code, directive=directive):
                changes = self.plan(code, body)
                result = b"".join(changes.values()).decode("utf-8")
                self.assertIn(directive + " off;", result)

    def test_already_compliant_config_has_no_changes(self):
        self.assertEqual(self.plan("WEB-04", "server { autoindex off; }"), {})


class ApplyFlowTests(unittest.TestCase):
    def make_config(self, root):
        (root / "conf.d").mkdir()
        main = root / "nginx.conf"
        main.write_text("events {} http { include conf.d/*.conf; }", encoding="utf-8")
        site = root / "conf.d" / "site.conf"
        site.write_text("server { location / { autoindex on; } }", encoding="utf-8")
        return main, site

    def argv(self, code, metadata, *options):
        return ["run", code, "Web control", "auto", json.dumps(metadata),
                code + "-fix.sh", *options]

    def patched_environment(self, root, main, checks, backup, manifest, reload_result=None):
        return [
            mock.patch.object(fix_state, "NGINX_ROOT", root),
            mock.patch.object(fix_state, "NGINX_MAIN", main),
            mock.patch.object(fix_state, "LOCK_PATH", root / "lock"),
            mock.patch.object(fix_state, "run_check", side_effect=checks),
            mock.patch.object(fix_state, "backup_plan",
                              return_value=("20261213T000000Z.deadbeef", backup, manifest)),
            mock.patch.object(fix_state, "nginx_validate_reload", side_effect=reload_result),
            mock.patch.object(fix_state.os, "geteuid", return_value=0),
        ]

    def test_web04_apply_rewrites_config_and_rechecks(self):
        output = io.StringIO()
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            main, site = self.make_config(root)
            before = fix_state.fingerprint(site)
            manifest = {"records": [{"path": str(site), "before": before}]}
            backup = root / "backup"
            metadata = {"consent_flag": None}
            patches = self.patched_environment(
                root, main,
                [({"code": "WEB-04", "status": "fail"}, 1),
                 ({"code": "WEB-04", "status": "pass"}, 0)],
                backup, manifest)
            with patches[0], patches[1], patches[2], patches[3], patches[4], \
                    patches[5], patches[6], redirect_stdout(output):
                result = fix_state.main(self.argv("WEB-04", metadata, "--apply",
                                                   "--backup-root", str(root / "backups")))
            report = json.loads(output.getvalue())
            self.assertEqual(result, 0)
            self.assertEqual(report["outcome"], "applied")
            self.assertIn("autoindex off;", site.read_text(encoding="utf-8"))

    def test_dry_run_shows_plan_without_writing_or_backing_up(self):
        output = io.StringIO()
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            main, site = self.make_config(root)
            original = site.read_text(encoding="utf-8")
            with mock.patch.object(fix_state, "NGINX_ROOT", root), \
                    mock.patch.object(fix_state, "NGINX_MAIN", main), \
                    mock.patch.object(fix_state, "run_check",
                                      return_value=({"code": "WEB-04", "status": "fail"}, 1)), \
                    mock.patch.object(fix_state, "backup_plan") as backup_plan, \
                    redirect_stdout(output):
                result = fix_state.main(self.argv("WEB-04", {"consent_flag": None},
                                                  "--dry-run"))
            report = json.loads(output.getvalue())
            self.assertEqual(result, 0)
            self.assertEqual(report["outcome"], "would_change")
            self.assertTrue(report["resolution_steps"])
            self.assertTrue(report["verification_steps"])
            self.assertTrue(any("자동 조치" in step for step in report["resolution_steps"]))
            self.assertEqual(site.read_text(encoding="utf-8"), original)
            backup_plan.assert_not_called()

    def test_unknown_check_blocks_automatic_change_with_guidance(self):
        output = io.StringIO()
        with mock.patch.object(fix_state, "run_check",
                               return_value=({"code": "WEB-04", "status": "unknown"}, 2)), \
                mock.patch.object(fix_state, "nginx_plan") as nginx_plan, \
                redirect_stdout(output):
            result = fix_state.main(self.argv("WEB-04", {"consent_flag": None}, "--dry-run"))
        report = json.loads(output.getvalue())
        self.assertEqual(result, 2)
        self.assertEqual(report["outcome"], "blocked")
        self.assertTrue(report["resolution_steps"])
        self.assertTrue(report["verification_steps"])
        self.assertIn("before.evidence", report["messages"][0])
        nginx_plan.assert_not_called()

    def test_failed_recheck_restores_original_config(self):
        output = io.StringIO()
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            main, site = self.make_config(root)
            original = site.read_text(encoding="utf-8")
            before = fix_state.fingerprint(site)
            manifest = {"records": [{"path": str(site), "before": before}]}
            backup = root / "backup"

            def restore(_backup, _code, automatic=False):
                self.assertTrue(automatic)
                site.write_text(original, encoding="utf-8")
                return [str(site)]

            patches = self.patched_environment(
                root, main,
                [({"code": "WEB-04", "status": "fail"}, 1),
                 ({"code": "WEB-04", "status": "fail"}, 1),
                 ({"code": "WEB-04", "status": "fail"}, 1)],
                backup, manifest)
            with patches[0], patches[1], patches[2], patches[3], patches[4], \
                    patches[5], patches[6], \
                    mock.patch.object(fix_state, "restore_backup", side_effect=restore), \
                    redirect_stdout(output):
                result = fix_state.main(self.argv("WEB-04", {"consent_flag": None},
                                                   "--apply", "--backup-root",
                                                   str(root / "backups")))
            report = json.loads(output.getvalue())
            self.assertEqual(result, 1)
            self.assertEqual(report["outcome"], "rolled_back")
            self.assertEqual(site.read_text(encoding="utf-8"), original)

    def test_feature_disabling_apply_requires_explicit_consent(self):
        with self.assertRaises(fix_state.FixError):
            fix_state.main(self.argv("WEB-18", {"consent_flag": "--accept-access-impact"},
                                     "--apply"))


if __name__ == "__main__":
    unittest.main()
