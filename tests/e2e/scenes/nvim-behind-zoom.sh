#!/usr/bin/env bash
# side: app
# Reveal the existing sidebar behind another pane’s zoom.
set -euo pipefail
cmde() { app key e Super_L; }
shell() { cat "$SCENE_OUT/shell"; }
cols() { app hc get "$1" --json | python3 -c 'import json,sys; print(json.load(sys.stdin)["cols"])'; }
pane_of() {
  app ls | python3 -c 'import json,sys
print(next(x["pane"] for s in json.load(sys.stdin)["spaces"] for t in s["tabs"] for x in t["terminals"] if x["terminal"] == sys.argv[1]))' "$1"
}
# A zoomed pane draws the tab's width; the one behind it keeps its split width.
zoomed() { # zoomed <terminal> <other>
  [ $(($(cols "$1") - $(cols "$2"))) -gt 10 ]
}
# The tab's nvim on screen: a pane shows it, nothing is zoomed over it, it has the keyboard.
nvim_shown() {
  local nv; nv=$(app nvim) || return 1
  ! zoomed "$(shell)" "$nv" && [ "$(app status | python3 -c 'import json,sys; print(json.load(sys.stdin)["focused_pane"])')" = "$(pane_of "$nv")" ]
}
zoom() { # zoom <terminal> <other>: the person zooms that pane
  app do pane.focus "{\"terminal\":\"$1\"}" >/dev/null
  app do pane.zoom >/dev/null
  app until "zoomed $1 $2" 5
}
open_nvim() { app nvim >/dev/null || { cmde; app until 'app nvim' 10; }; }
# want <step> <condition> <what the user should see>: waits for it, then notes
# whether it held (check reads the notes).
want() {
  if app until "$2" 6; then echo "ok $1" >>"$SCENE_OUT/steps"; else echo "FAIL $1: $3" >>"$SCENE_OUT/steps"; fi
  app shot "$SCENE_OUT/$1.png" >/dev/null
}
export -f cols shell pane_of zoomed nvim_shown
case ${1:?setup, play, check or crop} in
  setup)
    app space ~/demo >/dev/null
    app until '[ "$(app hc ls --json | grep -c "\"state\":\"live\"")" -ge 1 ]' 10
    app hc ls --json | python3 -c 'import json,sys
print(next(t["address"] for t in json.load(sys.stdin)["terminals"] if t.get("state") == "live"))' >"$SCENE_OUT/shell"
    cmde; app until 'app nvim' 20                 # the first nvim brings the welcome card
    app until 'app dialog' 10 && { app key Escape; app until '! app dialog' 5; }
    cmde; app until '! app nvim' 10
    : >"$SCENE_OUT/steps"
    ;;
  play)
    cmde; want nvim-open 'app nvim && [ "$(app panel)" = hidden ]' "cmd-e did not open nvim alone"
    zoom "$(shell)" "$(app nvim)" || true
    cmde; want nvim-behind-zoom 'nvim_shown' "cmd-e on nvim behind the shell's zoom did not show nvim with the keyboard"
    cmde; want nvim-close '! app nvim' "cmd-e did not close nvim"
    open_nvim; zoom "$(app nvim)" "$(shell)" || true
    cmde; want nvim-nvim-zoomed '! app nvim' "cmd-e on a zoomed nvim did not close it"
    ;;
  check)
    cat "$SCENE_OUT/steps"
    [ "$(grep -c '^ok ' "$SCENE_OUT/steps")" = 4 ] || { grep -q '^FAIL ' "$SCENE_OUT/steps" || echo "FAIL play did not reach every step"; exit 1; }
    ;;
esac
