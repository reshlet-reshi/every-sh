#!/bin/sh

# 1.
# Try to install Docker with the current userland package
# manager, then report whether the daemon is reachable.

# 2.
set -eu

# 3.
# Set EVERY_SH_DRY_RUN=1 to print install commands instead
# of running them. This is useful inside early matrix tests.
dry_run=${EVERY_SH_DRY_RUN:-0}

# 4.
# Write status lines with a stable prefix.
log() {
  printf 'install-docker: %s\n' "$*" >&2
}

# 5.
# Print an error through log(), then stop.
die() {
  log "$*"
  exit 1
}

# 6.
# Return success if a command name exists on PATH.
have() {
  command -v "$1" >/dev/null 2>&1
}

# 7.
# Run a command as root. In dry-run mode, print the command
# instead so the package-manager branch can still be tested.
as_root() {
  if [ "$dry_run" = "1" ]; then
    printf '+'
    for arg in "$@"; do
      printf ' %s' "$arg"
    done
    printf '\n'
  elif [ "$(id -u 2>/dev/null || printf 1)" = "0" ]; then
    "$@"
  elif have sudo; then
    sudo "$@"
  elif have doas; then
    doas "$@"
  else
    die "need root, sudo, or doas to install Docker"
  fi
}

# 8.
# Install Docker using the package manager available in this
# userland. These are distro packages, not the official
# Docker convenience script.
install_docker() {
  if have apt-get; then
    log "installing Docker with apt-get"
    as_root apt-get update
    as_root apt-get install -y ca-certificates docker.io

# 9.
  elif have apk; then
    log "installing Docker with apk"
    as_root apk add --no-cache docker

# 10.
  elif have dnf; then
    log "installing Docker with dnf"
    as_root dnf install -y moby-engine docker-cli

# 11.
  elif have microdnf; then
    log "installing Docker with microdnf"
    as_root microdnf install -y moby-engine docker-cli

# 12.
  elif have yum; then
    log "installing Docker with yum"
    as_root yum install -y docker

# 13.
  elif have zypper; then
    log "installing Docker with zypper"
    as_root zypper --non-interactive install docker

# 14.
  elif have pacman; then
    log "installing Docker with pacman"
    as_root pacman -Sy --noconfirm docker

# 15.
  else
    die "no supported package manager found"
  fi
}

# 16.
# If Docker is already present, report the version. If not,
# try to install it.
if have docker; then
  docker --version
else
  install_docker
fi

# 17.
# Dry-run mode stops after proving the branch selection.
if [ "$dry_run" = "1" ]; then
  exit 0
fi

# 18.
# After a real install attempt, the docker client should be
# on PATH.
if ! have docker; then
  die "$(
    printf '%s' "Docker install finished but docker "
    printf '%s' "is still not on PATH"
  )"
fi

# 19.
# Print the installed client version.
docker --version

# 20.
# A reachable daemon is stronger than an installed client.
# Containers often cannot run or contact a daemon, so it is
# reported as information instead of a failure.
if docker info >/dev/null 2>&1; then
  log "Docker daemon is reachable"
else
  log "Docker client is installed; daemon is not reachable"
  log "That is expected inside many containers."
  log "QEMU/VM targets should prove daemon behavior later."
fi
