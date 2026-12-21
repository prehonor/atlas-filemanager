{
  description = "Atlas, a modern file manager built with Rust and GPUI";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAll = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAll (pkgs: rec {
        atlas = pkgs.callPackage ./nix/package.nix { };
        atlas-binary = pkgs.callPackage ./nix/package-binary.nix { };
        # For contributors, not for installing next to `atlas` (same bin/atlas): the perf-log frame-timing build
        # without LTO and with 16 codegen units, like the release-perf profile, so it also builds in far less
        # memory. Run: ATLAS_PERF=1 ATLAS_PERF_EVENTS=1 ATLAS_PERF_MS=4 GPUI_FRAME_LOG=0 atlas
        atlas-perf = (atlas.override { features = [ "perf-log" ]; }).overrideAttrs {
          pname = "atlas-perf";
          CARGO_PROFILE_RELEASE_LTO = "off";
          CARGO_PROFILE_RELEASE_CODEGEN_UNITS = "16";
        };
        default = atlas-binary;
      });

      devShells = forAll (pkgs: {
        default = pkgs.mkShell {
          # No rustPlatform — bring your own nightly toolchain via rust-toolchain.toml.
          # These are the system libs the Rust build.rs scripts need (pkg-config + headers).
          nativeBuildInputs = with pkgs; [
            pkg-config
          ];
          buildInputs = with pkgs; [
            fontconfig
            freetype
            openssl
            sqlite
            zstd
            libGL
            libxkbcommon
            vulkan-loader
            wayland
            libx11
            libxcb
            xkeyboard-config
          ];
        };
      });

      formatter = forAll (pkgs: pkgs.nixfmt);
    };
}