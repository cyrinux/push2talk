{
  description = "Push-to-Talk: seamless integration with Wayland, X11, PulseAudio & PipeWire for Linux";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      # The package, as a function of a nixpkgs set, so it also works as an overlay.
      push2talkFor = pkgs:
        let
          inherit (pkgs) lib;
          manifest = (lib.importTOML ./Cargo.toml).package;
        in
        pkgs.rustPlatform.buildRustPackage {
          pname = "push2talk";
          inherit (manifest) version;

          # Only what the build needs; a README edit does not rebuild.
          src = lib.fileset.toSource {
            root = ./.;
            fileset = lib.fileset.unions [
              ./Cargo.toml
              ./Cargo.lock
              ./src
            ];
          };
          cargoLock.lockFile = ./Cargo.lock;

          nativeBuildInputs = [ pkgs.pkg-config ];
          buildInputs = with pkgs; [
            libxkbcommon
            libinput
            libpulseaudio
            systemd
          ];

          meta = {
            description = "Push-to-Talk: seamless integration with Wayland, X11, PulseAudio & PipeWire for Linux";
            homepage = "https://github.com/cyrinux/push2talk";
            license = lib.licenses.mit;
            platforms = lib.platforms.linux;
            mainProgram = "push2talk";
          };
        };
    in
    {
      packages = forAllSystems (pkgs: rec {
        push2talk = push2talkFor pkgs;
        default = push2talk;
      });

      apps = forAllSystems (pkgs: {
        default = {
          type = "app";
          program = "${push2talkFor pkgs}/bin/push2talk";
          meta.description = "Push-to-Talk for Linux";
        };
      });

      overlays.default = final: _prev: { push2talk = push2talkFor final; };

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          inputsFrom = [ (push2talkFor pkgs) ];
          packages = [ pkgs.cargo pkgs.rustc pkgs.clippy pkgs.rustfmt pkgs.rust-analyzer ];
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixpkgs-fmt);
    };
}
