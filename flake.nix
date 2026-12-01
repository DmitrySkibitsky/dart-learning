{
  description = "Dart and Flutter course: lessons, exercises and their tests";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      devShells = forAllSystems (pkgs: {
        # NoCC: stdenv's compiler wrapper would export NIX_* flags of its own; Flutter's Linux
        # build uses the clang below.
        default = pkgs.mkShellNoCC {
          packages = [
            pkgs.flutter
            # The Flutter wrapper appends its toolchain to PATH, so a clang from another nixpkgs
            # earlier in PATH would win and link against an older glibc. Put this one first.
            pkgs.clang
            pkgs.cmake
            pkgs.ninja
            pkgs.pkg-config
          ];
          shellHook = ''
            # The tool and the SDK must come from the same package.
            export FLUTTER_ROOT=${pkgs.flutter}
            # A global LD_LIBRARY_PATH or FHS flags would mix libraries of another nixpkgs into
            # the build or the running app.
            unset NIX_CFLAGS_COMPILE NIX_CFLAGS_LINK NIX_LDFLAGS PKG_CONFIG_PATH ACLOCAL_PATH
            unset LD_LIBRARY_PATH
          '';
        };
      });
    };
}
