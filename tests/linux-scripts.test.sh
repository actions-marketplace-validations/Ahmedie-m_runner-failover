#!/usr/bin/env bash
set -u
here="$(cd "$(dirname "$0")" && pwd)"
case "$(uname -s)" in Darwin) os=macos ;; MINGW* | MSYS* | CYGWIN*) os=windows ;; *) os=linux ;; esac
# shellcheck source=SCRIPTDIR/../adapt/linux-caveats.sh
if [ "$os" != linux ]; then . "$here/../adapt/linux-caveats.sh"; fi
fails=0
check() { # name, expected, actual
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; fails=$((fails + 1)); fi
}

tmp="$(mktemp -d)"
printf 'hello\n' > "$tmp/f.txt"
sed -i 's/hello/bye/' "$tmp/f.txt"
check "sed -i edits in place" "bye" "$(cat "$tmp/f.txt")"

mkdir -p "$tmp/a/b"
check "readlink -f gives an absolute path" "$(cd "$tmp/a/b" && pwd -P)" "$(cd "$tmp" && readlink -f a/b)"

check "date -d @0 reads an epoch" "1970" "$(date -u -d @0 +%Y)"

check "python3 runs" "3" "$(python3 -c 'import sys; print(sys.version_info[0])' 2>/dev/null)"

if [ "$os" != linux ]; then
  export RUNNER_FAILOVER_DRY_RUN=1
  case "$os" in
    macos) expected="brew install jq" ;;
    windows)
      if command -v choco >/dev/null 2>&1; then expected="choco install -y jq"
      elif command -v scoop >/dev/null 2>&1; then expected="scoop install jq"
      else expected="runner-failover: no package manager (Homebrew, Chocolatey or Scoop) on this runner"; fi ;;
  esac
  check "apt-get install maps to the OS package manager" "$expected" "$(apt-get install -y jq 2>&1)"
  check "apt-get update is a no-op" "" "$(apt-get update 2>&1)"
  systemctl status x 2>/dev/null
  check "untranslatable commands fail with 127" "127" "$?"
  unset RUNNER_FAILOVER_DRY_RUN
fi

rm -rf "$tmp"
echo "$fails failure(s) on $os"
[ "$fails" -eq 0 ]
