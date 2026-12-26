# aurora-desktop-power

Wayland power-efficiency, hardware video underlay/overlay, Retina 2× supersampling, and trackpad gesture patches for **Aquamarine**, **Hyprland**, and **Chromium** on Apple Silicon Linux (and standard Linux KMS/Wayland desktops).

This repository provides self-contained patch sets, Arch/ALARM PKGBUILD snippets, and a Nix flake overlay so users on Arch Linux, Arch Linux ARM, NixOS, Fedora, and source builds can apply the full stack directly without needing distro-specific packaging.

## Measured Hardware Results

Tested on **Apple MacBook Pro 16" M4 Max (J616C / T6041 — 14-core CPU, 32-core GPU, 36 GB LPDDR5X)** running Linux with Apple DCP (`zpos=0` underlay below `zpos=1` primary):

| Workload | Before | After | Key Mechanism |
| --- | --- | --- | --- |
| Windowed hardware-decoded video (`mpv --vo=dmabuf-wayland`) | **8.83 W** | **3.16 W** (`0 GPU IRQ/s`) | Scaled NV12/P010 hardware underlay + overlay-only atomic page flips |
| Continuous 120 Hz scrolling with blurred dock/bar (`decoration:blur:xray = true`) | **7.45 W** (`9` passes/frame) | **6.20–6.46 W** (`1` pass/frame, **-1.0 W**) | Layer `decoration:blur:xray` parity (`728.6 → 484.0 GPU IRQ/s`) |
| Static idle desktop | Periodic compositor timer wakeups | **0 Hz** idle compositor timers | Disarm cursor/ANR/animation timers when idle; re-arm on `config.reloaded` & `config.props_refreshed` |
| Chromium / Helium windowed video | GPU-composited fallback | Hardware NV12/P010 underlay | Drop non-clipping `clip_rect` + integer-snap fractional CSS underlay rects |

## Target Versions & Patch Inventory

| Component | Target Version | Patch Path | Summary |
| --- | --- | --- | --- |
| **Aquamarine** | `0.16.0` | `patches/aquamarine/` (`vanilla/aquamarine-0.16.0-aurora-power.patch`) | Scaled YUV (`NV12`/`P010`) direct scanout with `COLOR_ENCODING`/`COLOR_RANGE`; `DRM_PLANE_TYPE_OVERLAY` + immutable `zpos` underlay detection + overlay-only atomic flips + strict `IN_FENCE_FD` enforcement; `IN_FORMATS` plane modifier validation before KMS import; hardware KMS primary-plane scaling (explicit opt-in for oversized buffers so `DRM_PLANE_NO_SCALING` mode switches stay safe). |
| **Hyprland** | `0.57.2` | `patches/hyprland/` (`vanilla/hyprland-0.57.2-aurora-power.patch`) | Initial XWayland `_NET_WM_STATE_FULLSCREEN` preservation (respecting pre-map `REMOVE` & property delete); HiDPI opaque & subsurface scanout fixes; VRR idle suppression; YUV scaled direct scanout & Direct-to-outFB rendering; windowed & browser transparent-hole underlay promotion; 0 Hz idle timers; layer `decoration:blur:xray` parity; opt-in 2× Retina supersampling (HW KMS + 2-pass linear-light GPU fallback); macOS-style trackpad swipe & scrolling-tape physics; CM SFU reduction & interior border/shadow culling; ABI-safe Wayland compositor fixes (`wp_viewport.source` HiDPI damage scaling, double-buffered synced subsurface z-order & acquire-fence barrier, interior subsurface rounding & cropped UV math, `CSinglePixelBuffer` texture reuse & 1×1 SHM damage, and `LOCK_REASON_FENCE` preservation in `m_renderUnfocusedTimer`). Preserves plugin ABI for `CWindow`, `CMonitor`, `IHyprRenderer`, and pass elements. |
| **Chromium** | `159.0.8154.112` | `patches/chromium/chromium-159-wayland-video-overlay.patch` | Drops non-clipping `surface_quad_clip` `clip_rect` on `NV12`/`P010` video quads in Viz & Ozone/Wayland, and snaps fractional CSS underlay sizes outward to integer pixels behind the compositor punch-hole. |

### Patch Tree Layout

- `patches/aquamarine/*.patch` and `patches/hyprland/*.patch` match the modular Omarchy PR series (`omacom/omarchy-pkgs#6339` and `#6340`, listed in `series`).
- `patches/aquamarine/vanilla/aquamarine-0.16.0-aurora-power.patch` and `patches/hyprland/vanilla/hyprland-0.57.2-aurora-power.patch` are cleanly rebased for **vanilla upstream** `aquamarine-0.16.0.tar.gz` and `Hyprland-0.57.2` release tarballs (`patch -Np1 --fuzz=0`, zero offsets).
- `SHA256SUMS` lists exact SHA-256 digests for every patch file.

## Installation

### 1. Arch Linux & Arch Linux ARM (ALARM)

Verify checksums, then apply with `./arch/apply-patches.sh` or drop the snippets from `arch/*.PKGBUILD.snippet` into your local `PKGBUILD`s (always build and install **Aquamarine** before **Hyprland**):

```bash
git clone https://github.com/AxxzyWasTaken/aurora-desktop-power.git
cd aurora-desktop-power
sha256sum -c SHA256SUMS

# Apply directly to extracted upstream source trees (vanilla Arch/ALARM):
./arch/apply-patches.sh aquamarine /path/to/aquamarine-0.16.0
./arch/apply-patches.sh hyprland   /path/to/Hyprland-0.57.2
./arch/apply-patches.sh chromium   /path/to/chromium-159.0.8154.112
```

For Omarchy-based source trees that already carry Omarchy's base patches, pass `--omarchy` as the third argument to apply the modular `series` patches instead.

### 2. NixOS (Flake Overlay)

Add the flake input and apply `overlays.default` (requires Nixpkgs pinning `aquamarine 0.16.0`, `hyprland 0.57.2`, and optionally `chromium 159.0.8154.112`):

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    aurora-desktop-power.url = "github:AxxzyWasTaken/aurora-desktop-power";
  };

  outputs = { self, nixpkgs, aurora-desktop-power, ... }: {
    nixosConfigurations.my-host = nixpkgs.lib.nixosSystem {
      system = "aarch64-linux";
      modules = [
        { nixpkgs.overlays = [ aurora-desktop-power.overlays.default ]; }
        # your configuration.nix ...
      ];
    };
  };
}
```

A standalone `nix/flake.nix` wrapper is also included for flake setups that reference `?dir=nix`.

### 3. Fedora / Source Builds

```bash
git clone https://github.com/AxxzyWasTaken/aurora-desktop-power.git
cd aurora-desktop-power

# 1. Aquamarine 0.16.0
curl -LO https://github.com/hyprwm/aquamarine/archive/v0.16.0/aquamarine-0.16.0.tar.gz
tar -xzf aquamarine-0.16.0.tar.gz
./arch/apply-patches.sh aquamarine ./aquamarine-0.16.0
cmake -S aquamarine-0.16.0 -B aquamarine-0.16.0/build -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release
cmake --build aquamarine-0.16.0/build -j"$(nproc)"
sudo cmake --install aquamarine-0.16.0/build

# 2. Hyprland 0.57.2
curl -LO https://github.com/hyprwm/Hyprland/releases/download/v0.57.2/source-v0.57.2.tar.gz
tar -xzf source-v0.57.2.tar.gz
./arch/apply-patches.sh hyprland ./hyprland-source
make -C hyprland-source release PREFIX=/usr
sudo make -C hyprland-source install PREFIX=/usr
```

## Runtime Configuration Notes

- **2× Retina supersampling (fractional HiDPI displays):** disabled by default (`render:supersample_2x = 0`). Set `render:supersample_2x = 1` (hardware KMS scaling with automatic 2-pass linear-light GPU fallback) or `2` (force 2-pass GPU downscale); choose filter via `render:supersample_filter` (`0` = Catmull-Rom, `1` = Lanczos2, `2` = Mitchell). Integer scales (such as 2× on built-in Retina panels) bypass supersampling automatically.
- **Unfocused idle frame callback throttling:** defaults to 60 Hz after 2 s without input on unfocused non-game windows; set `AURORA_IDLE_FPS=0` in the Hyprland environment to disable throttling on high-refresh desktop monitors.
- **Chromium Wayland video underlay:** launch Chromium/Helium with native Wayland (`--ozone-platform=wayland`) and hardware video decode enabled.
