import sys
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest import mock

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO / "check"))
import nginx_config
from nginx_config import parse, private_file_mode


class NginxParserTests(unittest.TestCase):
    def test_password_file_mode_rejects_group_read_and_other_access(self):
        self.assertTrue(private_file_mode(0o600))
        self.assertTrue(private_file_mode(0o400))
        self.assertFalse(private_file_mode(0o640))
        self.assertFalse(private_file_mode(0o604))

    def test_tracks_nested_location_context(self):
        items = parse(r'http { server { location ~ \.php$ { fastcgi_pass unix:/run/php.sock; } } }')
        handler = next(item for item in items if item["name"] == "fastcgi_pass")
        self.assertEqual(handler["context"], ("http", "server", r"location ~ \.php$"))
        self.assertEqual(handler["args"], ("unix:/run/php.sock",))

    def test_ignores_comments_and_reads_auth_file(self):
        items = parse('http { # note\n server { auth_basic_user_file /etc/nginx/users.htpasswd; } }')
        auth = next(item for item in items if item["name"] == "auth_basic_user_file")
        self.assertEqual(auth["args"], ("/etc/nginx/users.htpasswd",))

    def test_rejects_unbalanced_configuration(self):
        with self.assertRaises(ValueError):
            parse("http { server { listen 80; }")
        with self.assertRaises(ValueError):
            parse("http { } }")

    def test_load_config_expands_includes(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            (root / "conf.d").mkdir()
            (root / "nginx.conf").write_text(
                "events {} http { include conf.d/*.conf; }", encoding="utf-8")
            (root / "conf.d" / "site.conf").write_text(
                "server { listen 8080; server_name example.test; }", encoding="utf-8")
            with mock.patch.object(nginx_config, "MAIN", root / "nginx.conf"), \
                    mock.patch.object(nginx_config.subprocess, "run",
                                      return_value=SimpleNamespace(returncode=0)):
                result = nginx_config.load_config()
        self.assertTrue(any(item["name"] == "server_name" and
                            item["args"] == ("example.test",) for item in result))

    def test_load_config_rejects_include_outside_root(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary) / "nginx"
            root.mkdir()
            outside = Path(temporary) / "outside.conf"
            outside.write_text("server { listen 80; }", encoding="utf-8")
            (root / "nginx.conf").write_text(
                "events {} http { include ../outside.conf; }", encoding="utf-8")
            with mock.patch.object(nginx_config, "MAIN", root / "nginx.conf"), \
                    mock.patch.object(nginx_config.subprocess, "run",
                                      return_value=SimpleNamespace(returncode=0)):
                with self.assertRaises(ValueError):
                    nginx_config.load_config()


if __name__ == "__main__":
    unittest.main()
