#!/usr/bin/env bash
# lib/common.sh - Shared read-only helpers for LinuxScripts utilities.
# Designed to be sourced by scripts or bin/linux-toolbox.

# Avoid re-sourcing side effects
if [[ -n "${LINUXSCRIPTS_COMMON_LOADED:-}" ]]; then
  # shellcheck disable=SC2317
  return 0 2>/dev/null || exit 0
fi
readonly LINUXSCRIPTS_COMMON_LOADED=1

ls_has_cmd() {
  command -v "$1" >/dev/null 2>&1
}

ls_detect_distro() {
  if [[ -r /etc/os-release ]]; then
    local pretty="" id=""
    # shellcheck disable=SC1091
    pretty="$(. /etc/os-release && printf '%s' "${PRETTY_NAME:-}")"
    # shellcheck disable=SC1091
    id="$(. /etc/os-release && printf '%s' "${ID:-}")"
    if [[ -n "$pretty" ]]; then
      printf '%s\n' "$pretty"
      return 0
    elif [[ -n "$id" ]]; then
      printf '%s\n' "$id"
      return 0
    fi
  fi
  uname -s 2>/dev/null || printf 'Linux\n'
}

ls_detect_distro_id() {
  if [[ -r /etc/os-release ]]; then
    local id=""
    # shellcheck disable=SC1091
    id="$(. /etc/os-release && printf '%s' "${ID:-}")"
    if [[ -n "$id" ]]; then
      printf '%s\n' "${id,,}"
      return 0
    fi
  fi
  printf 'unknown\n'
}

ls_detect_pkg_manager() {
  local pm
  for pm in pacman apt-get apt dnf zypper apk; do
    if ls_has_cmd "$pm"; then
      if [[ "$pm" == "apt-get" ]]; then
        printf 'apt\n'
      else
        printf '%s\n' "$pm"
      fi
      return 0
    fi
  done
  printf 'none\n'
}

ls_detect_init() {
  if [[ -d /run/systemd/system ]] && ls_has_cmd systemctl; then
    printf 'systemd\n'
  elif ls_has_cmd rc-status && [[ -d /run/openrc ]]; then
    printf 'openrc\n'
  elif ls_has_cmd sv && [[ -d /run/runit ]]; then
    printf 'runit\n'
  elif [[ -f /.dockerenv || -f /run/.containerenv ]]; then
    printf 'container\n'
  else
    printf 'unknown\n'
  fi
}

ls_is_container() {
  if [[ -f /.dockerenv || -f /run/.containerenv ]]; then
    return 0
  fi
  if [[ -r /proc/1/cgroup ]] && grep -qE '(docker|lxc|kubepods|containerd|podman)' /proc/1/cgroup 2>/dev/null; then
    return 0
  fi
  return 1
}

ls_install_hint() {
  local pkg="$1"
  local pm
  pm="$(ls_detect_pkg_manager)"
  case "$pm" in
    pacman) printf 'sudo pacman -S %s\n' "$pkg" ;;
    apt)    printf 'sudo apt install %s\n' "$pkg" ;;
    dnf)    printf 'sudo dnf install %s\n' "$pkg" ;;
    zypper) printf 'sudo zypper install %s\n' "$pkg" ;;
    apk)    printf 'sudo apk add %s\n' "$pkg" ;;
    *)      printf 'Install package: %s\n' "$pkg" ;;
  esac
}

ls_run_privileged() {
  if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
    "$@"
  elif ls_has_cmd sudo; then
    sudo "$@"
  else
    printf 'Error: Root privileges or sudo are required for: %s\n' "$*" >&2
    return 1
  fi
}

ls_file_size_bytes() {
  local file="$1"
  if [[ ! -e "$file" ]]; then
    return 1
  fi
  if stat -c%s "$file" >/dev/null 2>&1; then
    stat -c%s "$file"
  else
    wc -c < "$file" | tr -d '[:space:]'
  fi
}

ls_supports_color() {
  if [[ -n "${NO_COLOR:-}" ]]; then
    return 1
  fi
  if [[ -t 1 && "${TERM:-dumb}" != "dumb" ]]; then
    return 0
  fi
  return 1
}

ls_supports_unicode() {
  local loc="${LC_ALL:-${LC_CTYPE:-${LANG:-}}}"
  case "$loc" in
    *[Uu][Tt][Ff]-8*|*[Uu][Tt][Ff]8*) return 0 ;;
    *) return 1 ;;
  esac
}

ls_confirm() {
  local prompt="${1:-Proceed?}"
  local reply=""
  if [[ ! -t 0 ]]; then
    return 1
  fi
  read -r -p "$prompt [y/N] " reply || return 1
  case "$reply" in
    y|Y|yes|YES) return 0 ;;
    *) return 1 ;;
  esac
}
