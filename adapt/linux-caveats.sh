# shellcheck shell=bash
# Loaded into every bash step on macOS and Windows for written_for: linux. Must work with bash 3.2, which macOS ships.
# RUNNER_FAILOVER_DRY_RUN=1 prints package installs instead of running them.

_rf_install() {
  local pm
  if command -v brew >/dev/null 2>&1; then pm=brew
  elif command -v choco >/dev/null 2>&1; then pm="choco"
  elif command -v scoop >/dev/null 2>&1; then pm=scoop
  else echo "runner-failover: no package manager (Homebrew, Chocolatey or Scoop) on this runner" >&2; return 1
  fi
  if [ "$pm" = choco ]; then set -- -y "$@"; fi
  if [ "${RUNNER_FAILOVER_DRY_RUN:-}" = 1 ]; then echo "$pm install $*"; else "$pm" install "$@"; fi
}

apt-get() {
  local sub="" pkgs=() arg
  for arg in "$@"; do
    case "$arg" in
      -*) ;;
      *) if [ -z "$sub" ]; then sub="$arg"; else pkgs+=("$arg"); fi ;;
    esac
  done
  case "$sub" in
    install) _rf_install "${pkgs[@]}" ;;
    update | upgrade | clean | autoremove) return 0 ;;
    *) echo "runner-failover: 'apt-get $sub' has no translation" >&2; return 127 ;;
  esac
}
apt() { apt-get "$@"; }

systemctl() { echo "runner-failover: 'systemctl' has no translation" >&2; return 127; }
service() { echo "runner-failover: 'service' has no translation" >&2; return 127; }

case "$(uname -s)" in
  MINGW* | MSYS* | CYGWIN*)
    command -v sudo >/dev/null 2>&1 || sudo() { "$@"; }
    # On Windows python3 is often a stub that opens the Microsoft Store.
    if ! command python3 --version >/dev/null 2>&1 && command -v python >/dev/null 2>&1; then
      python3() { python "$@"; }
    fi ;;
esac
