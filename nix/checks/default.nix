_: {
  perSystem =
    {
      pkgs,
      self',
      writePythonTool,
      ...
    }:
    let
      inherit (self'.packages) builder flake-parts;
    in
    {
      # Flake checks cannot access the host daemon. Give the real builder its
      # own temporary store for local metadata and exercise every composition.
      checks.parts =
        pkgs.runCommandCC "check-parts"
          {
            nativeBuildInputs = [
              pkgs.nix
              pkgs.nixfmt
              pkgs.python3
              pkgs.cargo
              pkgs.cargo-nextest
              pkgs.jq
              pkgs.rustc
              pkgs.crate2nix
              builder
            ];
            FLAKE_ENTRY = ../../flake.nix;
            TEMPLATE_CLI_SCRIPT = ../cli/script.py;
          }
          /* bash */ ''
            export HOME="$TMPDIR/home" NIX_STORE_DIR="$TMPDIR/store"
            export NIX_LOCALSTATE_DIR="$TMPDIR/var" NIX_CONF_DIR="$TMPDIR/etc"
            export NIX_STATE_DIR="$TMPDIR/var/nix" NIX_LOG_DIR="$TMPDIR/var/log/nix"
            export NIX_CONFIG="experimental-features = nix-command flakes pipe-operators
            build-users-group =
            substituters ="
            mkdir -p "$HOME"
            export PARTS_STORE
            PARTS_STORE=$(nix store add-path ${flake-parts})
            python3 ${./project.py}
          '';
      # Full generation also runs nix develop and nix flake check in each project.
      packages.test = writePythonTool {
        name = "test-template";
        runtimeInputs = [
          pkgs.gitMinimal
          self'.packages.default
        ];
      } ./project.py;
    };
}
