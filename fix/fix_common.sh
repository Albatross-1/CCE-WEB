# Shared entry point for CCE-DBMS and CCE-WEB fix scripts.
FIX_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 3

fix_main() {
    local script=$1
    shift
    exec python3 "$FIX_DIR/fix_state.py" run "$CODE" "$TITLE" "$FIX_MODE" \
        "$FIX_METADATA" "${script##*/}" "$@"
}
