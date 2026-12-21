#!/usr/bin/env bash
# Offline bundle smoke test. Run after cargo build --bins --example herdr_app_stub.
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export HOME="$work" HERDR_APP_HOME="$work/app" HERDR_STUB_LOG="$work/log"
export XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config"
export HERDR_NVIM_RUNTIME_DIR="$work/run" HERDR_NVIM_STATE_DIR="$work/state"
export HERDR_APP_BIN="$work/herdr-app" HERDR_NVIM_HC="$work/hc"
cp target/debug/examples/herdr_app_stub "$HERDR_APP_BIN"
cp target/debug/examples/herdr_app_stub "$HERDR_NVIM_HC"
mods="$HERDR_APP_HOME/mods"
mkdir -p "$HERDR_APP_HOME/layouts" "$mods/herdr-nvim-header" "$mods/herdr-nvim-picker"
for name in herdr-nvim-header herdr-nvim-picker; do
  echo "# Written by herdr-nvim's herdr-app/install.sh" > "$mods/$name/.herdr-nvim"
  echo '{}' > "$mods/$name/mod.json"
  echo '// old' > "$mods/$name/main.js"
done
echo '{"global":{"cmd-e":"mine","cmd-o":"herdr-nvim.pick"}}' > "$HERDR_APP_HOME/keys.json"
echo '{"type":"block","content":{"mod":"mine"}}' > "$work/mine.json"
cp "$work/mine.json" "$HERDR_APP_HOME/layouts/mine.json"
bundle=$(herdr-app/bundle.sh target/debug/herdr-nvim test "$work")
sh install.sh --app --bundle "$bundle"
test ! -e "$mods/herdr-nvim-header"
test -x "$mods/herdr-nvim/bin/herdr-nvim"
grep -q 'mod.open:herdr-nvim-picker' "$HERDR_APP_HOME/keys.json"
grep -q '"mine"' "$HERDR_APP_HOME/keys.json"
"$mods/herdr-nvim/bin/herdr-nvim" app-setup check
target/debug/herdr-nvim app-install
cmp "$work/mine.json" "$HERDR_APP_HOME/layouts/mine.json"
target/debug/herdr-nvim app-install --uninstall
test ! -e "$mods/herdr-nvim"
test ! -e "$mods/herdr-nvim-picker"
grep -q '"mine"' "$HERDR_APP_HOME/keys.json"
if grep -q 'herdr-nvim' "$HERDR_APP_HOME/keys.json"; then exit 1; fi
cmp "$work/mine.json" "$HERDR_APP_HOME/layouts/mine.json"
