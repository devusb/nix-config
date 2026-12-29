{ inputs, ... }:
let
  customPkgs = final: prev: import ../pkgs { inherit final prev; };

  modifications =
    final: prev:
    let
      system = prev.stdenv.hostPlatform.system;
    in
    {
      stable = import inputs.nixpkgs-stable { inherit system; };
      colmena = inputs.colmena.packages.${system}.colmena;
      flox = inputs.flox.packages.${system}.flox;
      wolweb-cli = inputs.wolweb-cli.packages.${system}.wolweb-cli;
      ghostty-git = inputs.ghostty.packages.${system}.default;
      dms = inputs.dank-material-shell.packages.${system};

      dms-shell = final.dms.dms-shell;

      # steam input and pipewire support
      retroarch-joypad-autoconfig = prev.retroarch-joypad-autoconfig.overrideAttrs (old: {
        postInstall = ''
          cp $out/share/libretro/autoconfig/udev/'Microsoft X-Box 360 pad.cfg' $out/share/libretro/autoconfig/udev/'Microsoft X-Box 360 pad 0.cfg'
          substituteInPlace $out/share/libretro/autoconfig/udev/'Microsoft X-Box 360 pad 0.cfg' \
            --replace-fail "pad" "pad 0"
        '';
      });

      xwayland-satellite = prev.xwayland-satellite.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [
          # fix for xwayland screen size lagging behind output mode changes: https://github.com/Supreeeme/xwayland-satellite/pull/495
          (prev.fetchpatch {
            url = "https://patch-diff.githubusercontent.com/raw/Supreeeme/xwayland-satellite/pull/495.patch";
            hash = "sha256-XqxdSAiX7lPduZw4WtfCDyJbpHKEDcJgYwaUr3ZVa7w=";
          })
        ];
      });

      # https://github.com/NixOS/nixpkgs/pull/599542
      chiaki-ng = prev.chiaki-ng.overrideAttrs (old: {
        cmakeFlags = (old.cmakeFlags or [ ]) ++ [
          "-DNANOPB_GENERATOR_PY=${prev.nanopb}/bin/.nanopb_generator.py-wrapped"
        ];
      });

      # https://github.com/NixOS/nixpkgs/issues/607735
      geos =
        if prev.stdenv.hostPlatform.isDarwin then
          prev.geos.overrideAttrs { doCheck = false; }
        else
          prev.geos;

      # https://github.com/NixOS/nixpkgs/pull/607718
      gfxstream =
        if prev.stdenv.hostPlatform.isDarwin then
          prev.gfxstream.overrideAttrs (old: {
            postPatch = (old.postPatch or "") + ''
              substituteInPlace host/gl/glestranslator/EGL/MacNative.m \
                --replace-fail 'IOSurfaceRef* surface = (IOSurfaceRef*)iosurface;' 'IOSurfaceRef surface = (IOSurfaceRef)iosurface;'
            '';
          })
        else
          prev.gfxstream;
    };
in
inputs.nixpkgs.lib.composeManyExtensions [
  customPkgs
  modifications
  inputs.llm-agents.overlays.shared-nixpkgs
]
