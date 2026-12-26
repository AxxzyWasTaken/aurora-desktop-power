{
  description = "Standalone Nix flake overlay for aurora-desktop-power (Aquamarine, Hyprland, and Chromium Wayland power patches)";

  inputs = {
    aurora-desktop-power = {
      url = "github:AxxzyWasTaken/aurora-desktop-power";
      flake = false;
    };
  };

  outputs = { self, aurora-desktop-power }:
    let
      mkOverlay = patchesRoot: final: prev:
        let
          aqPatch = "${patchesRoot}/patches/aquamarine/vanilla/aquamarine-0.16.0-aurora-power.patch";
          hyprPatch = "${patchesRoot}/patches/hyprland/vanilla/hyprland-0.57.2-aurora-power.patch";
          chromiumPatch = "${patchesRoot}/patches/chromium/chromium-159-wayland-video-overlay.patch";
        in
        (if prev ? aquamarine then {
          aquamarine = prev.aquamarine.overrideAttrs (old: {
            patches = (old.patches or [ ]) ++ [ aqPatch ];
          });
        } else { })
        // (if prev ? hyprland then {
          hyprland = (prev.hyprland.override {
            aquamarine = final.aquamarine;
          }).overrideAttrs (old: {
            patches = (old.patches or [ ]) ++ [ hyprPatch ];
          });
        } else { })
        // (if prev ? chromium then {
          chromium = prev.chromium.overrideAttrs (old: {
            patches = (old.patches or [ ]) ++ [ chromiumPatch ];
          });
        } else { });
    in
    {
      overlays = {
        default = mkOverlay aurora-desktop-power;
        aurora-desktop-power = mkOverlay aurora-desktop-power;
      };
    };
}
