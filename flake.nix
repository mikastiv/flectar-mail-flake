{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    flectar-mail.url = "github:flectar/mail/v0.1.0-beta.2";
    flectar-mail.flake = false;
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
      ];

      perSystem =
        { pkgs, lib, ... }:
        let
          src = inputs.flectar-mail;
          manifest = lib.importTOML "${src}/Cargo.toml";
          runtimeLibs = with pkgs; [
            fontconfig
            libGL
            vulkan-loader
            wayland
            libxkbcommon
            libx11
            libxcb
            libxcursor
            libxi
          ];
        in
        {
          packages.default = pkgs.rustPlatform.buildRustPackage {
            pname = manifest.package.name;
            inherit (manifest.package) version;
            inherit src;

            cargoLock = {
              lockFile = "${src}/Cargo.lock";
              # All three sync crates share this Git revision.
              outputHashes."flectar-mail-sync-client-0.1.0" =
                "sha256-3hNbAlNGnNP1d1CJi1iCLujRXEKyB/Jlk8IvYZGxi5g=";
            };

            nativeBuildInputs = with pkgs; [
              makeWrapper
              pkg-config
              python3
            ];

            buildInputs = with pkgs; [
              dbus
              sqlite
            ];

            cargoBuildFlags = [
              "--bin"
              "flectar-mail"
            ];
            doCheck = false;

            postInstall = ''
              install -Dm644 resources/com.flectar.mail.desktop -t "$out/share/applications"
              install -Dm644 resources/app-icon/flectar-mail-masked-512.png "$out/share/icons/hicolor/512x512/apps/com.flectar.mail.png"
              wrapProgram "$out/bin/flectar-mail" --suffix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}"
            '';

            meta.mainProgram = "flectar-mail";
          };
        };
    };
}
