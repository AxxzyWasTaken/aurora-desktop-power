{
  description = "Wayland power-efficiency, hardware video underlay, Retina scaling, and trackpad patches for Aquamarine, Hyprland, and Chromium";

  outputs = { self }:
    let
      mkOverlay = patchesRoot: final: prev:
        let
          aqPatch = "${patchesRoot}/patches/aquamarine/vanilla/aquamarine-0.16.0-aurora-power.patch";
          hyprPatch = "${patchesRoot}/patches/hyprland/vanilla/hyprland-0.57.2-aurora-power.patch";
          chromiumPatch = "${patchesRoot}/patches/chromium/chromium-159-wayland-video-overlay.patch";

          patchAquamarine = pkg:
            pkg.overrideAttrs (old: {
              patches = (old.patches or [ ]) ++ [ aqPatch ];
            });

          patchHyprland = pkg: aqPkg:
            (pkg.override { aquamarine = aqPkg; }).overrideAttrs (old: {
              patches = (old.patches or [ ]) ++ [ hyprPatch ];
            });

          patchChromium = pkg:
            pkg.overrideAttrs (old: {
              patches = (old.patches or [ ]) ++ [ chromiumPatch ];
            });
        in
        (if prev ? aquamarine then {
          aquamarine = patchAquamarine prev.aquamarine;
        } else { })
        // (if prev ? hyprland then {
          hyprland = patchHyprland prev.hyprland final.aquamarine;
        } else { })
        // (if prev ? chromium then {
          chromium = patchChromium prev.chromium;
        } else { });
    in
    {
      overlays = {
        default = mkOverlay self;
        aurora-desktop-power = mkOverlay self;
      };

      lib = {
        inherit mkOverlay;
      };
    };
}
