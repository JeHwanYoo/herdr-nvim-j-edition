#!/usr/bin/env bash
# side: app
# Reopening follows the focused shell, even deep in a repo or after :cd.
set -euo pipefail
cmde() { app key e Super_L; }
step() { # the frame, nvim's folder and buffers, for check
  sleep "${2:-2}"
  app shot "$SCENE_OUT/$1.png" >/dev/null
  { app eval 'getcwd(-1, -1)' || echo '?'; echo; app eval 'bufnr(expand("~/other/lib/one.txt"))' || echo '?'; echo; } >"$SCENE_OUT/$1.nvim"
}
term_at() { # the shell terminal of pane <n> (1: upper, 2: lower)
  sed -n "${1}p" "$SCENE_OUT/shells"
}
shells() { app hc ls --json | python3 -c 'import json,sys
for t in json.load(sys.stdin)["terminals"]:
  if t.get("state") == "live": print(t["address"])'; }
focus() { app do pane.focus "{\"terminal\":\"$(term_at "$1")\"}" >/dev/null; sleep 0.5; }
case ${1:?setup, play, check or crop} in
  setup)
    mkdir -p ~/other/lib ~/x && printf 'b\n' >~/other/far.txt
    for f in one a b; do printf '1\n' >~/other/lib/$f.txt; done
    git -C ~/other init -q
    app space ~/demo >/dev/null
    app until 'app hc ls --json | grep -q live' 10
    app do pane.split '{"direction":"down"}' >/dev/null
    sleep 1
    shells >"$SCENE_OUT/shells"
    [ "$(wc -l <"$SCENE_OUT/shells" | tr -d " ")" = 2 ]
    focus 1; cmde; app until 'app nvim' 20
    app until 'app dialog' 10 && { app key Escape; app until '! app dialog' 5; }
    cmde; app until '! app nvim' 10
    sleep 1
    ;;
  play)
    focus 2; app type 'cd ~/other/lib'; app key Return; sleep 1
    cmde; app until 'app nvim' 20
    app eval 'execute("edit ~/other/lib/one.txt")' >/dev/null || true
    step b 3
    app click 450 200; step still 3                 # the upper shell, in ~/demo
    focus 1; cmde; app until '! app nvim' 10; sleep 0.5
    focus 1; cmde; app until 'app nvim' 10
    step back 3
    app eval 'execute("cd ~/x")' >/dev/null || true
    focus 2; cmde; app until '! app nvim' 10; sleep 0.5
    focus 2; cmde; app until 'app nvim' 10
    step kept 3
    ;;
  check)
    fail=0
    want() {
      local f buf
      f=$(sed -n 1p "$SCENE_OUT/$1.nvim")
      buf=$(sed -n 2p "$SCENE_OUT/$1.nvim")
      echo "$1: nvim in $f, one.txt buffer $buf"
      [ "$f" = "$2" ] || { echo "FAIL $1 expected $2"; fail=1; }
      [[ "$buf" =~ ^[1-9][0-9]*$ ]] || { echo "FAIL $1 lost one.txt"; fail=1; }
    }
    want b "$HOME/other/lib"
    want still "$HOME/other/lib"
    want back "$HOME/demo"
    want kept "$HOME/other/lib"
    exit "$fail"
    ;;
  crop) echo '1000:780:280:40' ;;
esac
