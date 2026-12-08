#!/bin/sh
# Tools/check_lua51.sh - run the harness on the floor CI uses, not just the one installed.
#
# Why this exists: Lua 5.1 refuses to *compile* a function holding more than 200 live
# locals, and Tests/wow_stub.lua keeps every scenario in one function (the main chunk).
# Lua 5.4/5.5 lift that cap, so a check added near the end of that file runs green on the
# box that wrote it and fails CI having executed nothing. This script was written the
# afternoon that happened, three commits after the file stopped compiling on 5.1.
#
# It also compiles the shipped files on 5.1, because the harness's own newer-Lua audit is a
# grep, and a grep is not a parser.
#
# No 5.1 is a FAILURE, not a skip: "I could not ask" is how the gap got in.
#
# Usage:  Tools/check_lua51.sh          # from the addon folder

set -e
cd "$(dirname "$0")/.."

find51() {
    for c in lua5.1 lua51 /opt/homebrew/opt/lua@5.1/bin/lua5.1 /usr/local/opt/lua@5.1/bin/lua5.1; do
        if command -v "$c" >/dev/null 2>&1; then echo "$c"; return 0; fi
    done
    # A source build is two minutes and matches CI exactly:
    #   curl -R https://www.lua.org/ftp/lua-5.1.5.tar.gz | tar xz
    #   cd lua-5.1.5 && make posix          # binary lands in src/lua
    if [ -n "${LUA51:-}" ] && [ -x "$LUA51" ]; then echo "$LUA51"; return 0; fi
    for c in /tmp/lua51build/lua-5.1.5/src/lua "$HOME"/tmp/lua-5.1.5/src/lua; do
        if [ -x "$c" ]; then echo "$c"; return 0; fi
    done
    return 1
}

LUA51=$(find51) || {
    echo "NO LUA 5.1 TO ASK - this is a failure, not a skip."
    echo "CI runs 'lua5.1 Tests/wow_stub.lua'; nothing else here proves the floor."
    echo "Get one:  brew install lua@5.1   (or build lua-5.1.5 with 'make posix',"
    echo "           or point LUA51 at a binary and re-run)."
    exit 1
}

echo "interpreter: $($LUA51 -v 2>&1 | head -1)"

SHIPPED="Core.lua Commands.lua Config.lua ConfigSpellIDs.lua Probe.lua ScreenAlert.lua"
for f in $SHIPPED Modules/*.lua; do
    if ! "$LUA51" -e "assert(loadfile('$f'))" 2>/dev/null; then
        echo "5.1 COMPILE FAIL: $f"
        "$LUA51" -e "assert(loadfile('$f'))"
        exit 1
    fi
done
# The harness is compiled, not run, first: its failure mode is a compile error that a newer
# interpreter hides, and a run that dies at load time prints the same thing anyway.
"$LUA51" -e "assert(loadfile('Tests/wow_stub.lua'))" >/dev/null
echo "5.1 compile: shipped files + harness ok"

echo "--- lua5.1 (CI floor) ---"
"$LUA51" Tests/wow_stub.lua | tail -1

if command -v lua >/dev/null 2>&1; then
    echo "--- $(lua -v 2>&1 | head -1) ---"
    lua Tests/wow_stub.lua | tail -1
fi
