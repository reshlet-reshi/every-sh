#!/bin/sh

# 1.
# Find or install a Python interpreter for every-sh.
#
# This helper runs before the Python CLI can be assumed to
# exist, so it is written in portable-ish shell.

# 2.
set -eu

# 3.
# These defaults say which Python version is good enough for
# the runner layer. A caller can override them through the
# environment, which is useful for testing this helper.
min_major=${EVERY_SH_PYTHON_MIN_MAJOR:-3}
min_minor=${EVERY_SH_PYTHON_MIN_MINOR:-9}

# 4.
# These flags are set while parsing command-line options
# below. Shell scripts usually use 0 for false and 1 for
# true.
do_install=0
do_print=0
quiet=0

# 5.
# Print the help text one line at a time. This keeps the
# source file structured as shell code, not embedded prose.
usage() {
  printf '%s\n' "usage: every-sh/ensure-python.sh [options]"
  printf '\n'
  printf 'Find Python %s.%s+ for every-sh.\n' \
    "$min_major" \
    "$min_minor"
  printf '\n'
  printf '%s\n' "Options:"
  printf '%s\n' "  --install   Try to install Python."
  printf '%s\n' "  --print     Print Python path to stdout."
  printf '%s\n' "  --quiet     Suppress status messages."
  printf '\n'
  printf '%s\n' "Environment:"
  printf '%s\n' "  EVERY_SH_PYTHON"
  printf '%s\n' "      Explicit Python executable to use."
  printf '%s\n' "  EVERY_SH_PYTHON_MIN_MAJOR"
  printf '%s\n' "      Required major version. Default: 3."
  printf '%s\n' "  EVERY_SH_PYTHON_MIN_MINOR"
  printf '%s\n' "      Required minor version. Default: 9."
}

# 6.
# Print a status line unless --quiet was requested.
say() {
  if [ "$quiet" -eq 0 ]; then
    printf '%s\n' "$*" >&2
  fi
}

# 7.
# Print an error with a common prefix, then stop.
die() {
  printf 'every-sh: %s\n' "$*" >&2
  exit 1
}

# 8.
# Return success if a command name exists on PATH.
have() {
  command -v "$1" >/dev/null 2>&1
}

# 9.
# Ask a candidate Python to check its own version. Passing
# the version check to Python avoids parsing version strings
# in shell.
check_python() {
  candidate=$1
  "$candidate" -c '
import sys
want = (int(sys.argv[1]), int(sys.argv[2]))
raise SystemExit(
    0 if sys.version_info[:2] >= want else 1
)
' \
    "$min_major" \
    "$min_minor" >/dev/null 2>&1
}

# 10.
# Resolve a command name to an executable path.
python_path() {
  command -v "$1" 2>/dev/null || return 1
}

# 11.
# Find the first Python that satisfies the version request.
find_python() {
  # If the caller gave us a specific interpreter, trust only
  # that interpreter. This makes failures predictable.
  if [ -n "${EVERY_SH_PYTHON:-}" ]; then
    if check_python "$EVERY_SH_PYTHON"; then
      printf '%s\n' "$EVERY_SH_PYTHON"
      return 0
    fi
    die "EVERY_SH_PYTHON does not satisfy Python $(
      printf '%s.%s+' "$min_major" "$min_minor"
    )"
  fi

# 12.
  # Otherwise, try common executable names from newest to
  # broadest. The plain "python" name comes last because it
  # can still mean Python 2 on some old systems.
  for name in \
    python3.13 \
    python3.12 \
    python3.11 \
    python3.10 \
    python3.9 \
    python3 \
    python
  do
    if have "$name"; then
      path=$(python_path "$name") || continue
      if check_python "$path"; then
        printf '%s\n' "$path"
        return 0
      fi
    fi
  done

# 13.
  return 1
}

# 14.
# Run a command as root. If we are not root, try common
# privilege helpers.
as_root() {
  if [ "$(id -u 2>/dev/null || printf 1)" = "0" ]; then
    "$@"
  elif have sudo; then
    sudo "$@"
  elif have doas; then
    doas "$@"
  else
    return 127
  fi
}

# 15.
# Try the host package manager we recognize first. This is
# intentionally conservative: it uses distro packages, not
# third-party install scripts.
try_install_python() {
  if have apt-get; then
    say "installing Python with apt-get"
    as_root apt-get update
    as_root apt-get install -y python3

# 16.
  elif have apk; then
    say "installing Python with apk"
    as_root apk add --no-cache python3

# 17.
  elif have dnf; then
    say "installing Python with dnf"
    as_root dnf install -y python3

# 18.
  elif have microdnf; then
    say "installing Python with microdnf"
    as_root microdnf install -y python3

# 19.
  elif have yum; then
    say "installing Python with yum"
    as_root yum install -y python3

# 20.
  elif have zypper; then
    say "installing Python with zypper"
    as_root zypper --non-interactive install python3

# 21.
  elif have pacman; then
    say "installing Python with pacman"
    as_root pacman -Sy --noconfirm python

# 22.
  elif have brew; then
    say "installing Python with Homebrew"
    brew install python

# 23.
  else
    return 1
  fi
}

# 24.
# Parse simple long options. Each recognized option just
# flips one of the flag variables declared above.
while [ "$#" -gt 0 ]; do
  case "$1" in
    --install) do_install=1 ;;
    --print) do_print=1 ;;
    --quiet) quiet=1 ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      usage >&2
      exit 2
      ;;
  esac
  shift
done

# 25.
# First, try to find Python without changing the host.
if python=$(find_python); then
  if [ "$do_print" -eq 1 ]; then
    printf '%s\n' "$python"
  else
    say "found Python: $python"
  fi
  exit 0
fi

# 26.
# If installation was requested, try installing Python
# and then repeat the lookup.
if [ "$do_install" -eq 1 ]; then
  try_install_python || die "$(
    printf '%s' "could not install Python automatically; "
    printf '%s' "install Python "
    printf '%s.%s+' "$min_major" "$min_minor"
    printf '%s' " or set EVERY_SH_PYTHON"
  )"
  if python=$(find_python); then
    if [ "$do_print" -eq 1 ]; then
      printf '%s\n' "$python"
    else
      say "found Python: $python"
    fi
    exit 0
  fi
fi

# 27.
# Reaching this point means lookup failed, and installation
# was not requested or did not produce a usable Python.
die "$(
  printf 'Python %s.%s+ not found. ' \
    "$min_major" \
    "$min_minor"
  printf '%s' "Run 'every-sh/every-sh bootstrap' "
  printf '%s' "to try installing it."
)"
