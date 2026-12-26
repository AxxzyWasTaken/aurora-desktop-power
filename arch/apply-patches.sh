#!/usr/bin/env bash
set -euo pipefail

# Apply aurora-desktop-power patches to a local source checkout or extracted tarball.
# Usage:
#   ./arch/apply-patches.sh <aquamarine|hyprland|chromium> <source-dir> [--omarchy]

if [[ $# -lt 2 || $# -gt 3 ]]; then
  echo "Usage: $0 <aquamarine|hyprland|chromium> <source-dir> [--omarchy]" >&2
  exit 1
fi

component="$1"
src_dir="$2"
mode="${3:---vanilla}"

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "${script_dir}/.." && pwd)"

if [[ ! -d "${src_dir}" ]]; then
  echo "Error: source directory not found: ${src_dir}" >&2
  exit 1
fi

apply_patch() {
  local patch_file="$1"
  echo "==> Applying $(basename "${patch_file}")"
  patch -Np1 --fuzz=0 -d "${src_dir}" -i "${patch_file}"
}

case "${component}" in
  aquamarine)
    if [[ "${mode}" == "--omarchy" ]]; then
      while IFS= read -r p; do
        [[ -z "${p}" || "${p}" == \#* ]] && continue
        apply_patch "${repo_root}/patches/aquamarine/${p}"
      done < "${repo_root}/patches/aquamarine/series"
    else
      apply_patch "${repo_root}/patches/aquamarine/vanilla/aquamarine-0.16.0-aurora-power.patch"
    fi
    ;;
  hyprland)
    if [[ "${mode}" == "--omarchy" ]]; then
      while IFS= read -r p; do
        [[ -z "${p}" || "${p}" == \#* ]] && continue
        apply_patch "${repo_root}/patches/hyprland/${p}"
      done < "${repo_root}/patches/hyprland/series"
    else
      apply_patch "${repo_root}/patches/hyprland/vanilla/hyprland-0.57.2-aurora-power.patch"
    fi
    ;;
  chromium)
    apply_patch "${repo_root}/patches/chromium/chromium-159-wayland-video-overlay.patch"
    ;;
  *)
    echo "Error: unsupported component '${component}' (expected: aquamarine, hyprland, chromium)" >&2
    exit 1
    ;;
esac

echo "Done: ${component} patches applied cleanly to ${src_dir}."
