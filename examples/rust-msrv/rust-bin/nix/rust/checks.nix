_: {
  perSystem =
    {
      pkgs,
      toolchain,
      rustSource,
      ...
    }:
    let
      clippy = /* bash */ "cargo clippy --workspace --all-targets --locked";
      checkCargo = pkgs.writeShellApplication {
        name = "check-cargo";
        runtimeInputs = [
          toolchain
          pkgs.crate2nix
          pkgs.diffutils
          pkgs.coreutils
        ];
        # Keep the output beside Cargo.nix so relative crate paths match.
        # Only the recorded invocation differs because it includes -o.
        text = /* bash */ ''
          tmp=$(mktemp ./Cargo.nix.XXXXXXXX)
          trap 'rm -f "$tmp"' EXIT
          crate2nix generate -o "$tmp"
          diff -u -I '^#   "generate"' Cargo.nix "$tmp"
        '';
      };
    in
    {
      _module.args = { inherit clippy checkCargo; };
      packages.check-cargo = checkCargo;
      # CI runs the local Cargo hooks with vendored dependencies instead.
      checks = {
        rust = pkgs.stdenv.mkDerivation {
          name = "rust-checks";
          src = rustSource ../../.;
          cargoDeps = pkgs.rustPlatform.importCargoLock { lockFile = ../../Cargo.lock; };
          nativeBuildInputs = [
            toolchain
            pkgs.rustPlatform.cargoSetupHook
            checkCargo
            pkgs.cargo-nextest
            pkgs.jq
          ];
          buildPhase = /* bash */ ''
            export CARGO_HOME="$TMPDIR/cargo"
            export CARGO_NET_OFFLINE=true
            cp ${../../Cargo.nix} Cargo.nix
            check-cargo
            ${clippy}
            bash ${./test.sh}
          '';
          installPhase = /* bash */ "touch $out";
        };
      };
    };
}
