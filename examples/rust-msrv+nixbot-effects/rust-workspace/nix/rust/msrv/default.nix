{ inputs, lib, ... }:
{
  perSystem =
    { pkgs, rustSource, ... }:
    let
      manifest = ../../../Cargo.toml |> builtins.readFile |> fromTOML;
      package = manifest.workspace.package or manifest.package or { };
      msrv = package.rust-version or null;
      # Rust 1.85 promises support from 1.85.0, even when a newer patch exists.
      version = if builtins.match "[0-9]+[.][0-9]+" msrv != null then "${msrv}.0" else msrv;
      stable = (pkgs.extend (import inputs.rust-overlay)).rust-bin.stable;
      setMsrv = pkgs.writers.writePython3 "set-msrv" {
        libraries = [ pkgs.python3Packages.tomlkit ];
      } ./set.py;
      targets = "check --workspace --all-targets --locked";
    in
    {
      shell.packages = [ pkgs.cargo-msrv ];
      just-flake.features.msrv = {
        enable = true;
        justfile = /* just */ ''
          # Find a candidate without enforcing the current minimum or using the shell compiler
          msrv-find:
              env -u RUSTC -u RUSTDOC cargo msrv --no-log find --min 1.85.0 --include-all-patch-releases -- cargo ${targets} --ignore-rust-version

          # Set a shared minimum for all workspace members
          [positional-arguments]
          msrv-set version:
              ${setMsrv} "$1"
        '';
      };

      checks = lib.optionalAttrs (msrv != null) {
        msrv = pkgs.stdenv.mkDerivation {
          name = "check-rust-${version}";
          src = rustSource ../../../.;
          cargoDeps = pkgs.rustPlatform.importCargoLock { lockFile = ../../../Cargo.lock; };
          nativeBuildInputs = [
            stable.${version}.minimal
            pkgs.rustPlatform.cargoSetupHook
            pkgs.jq
          ];
          buildPhase = /* bash */ ''
            export CARGO_HOME="$TMPDIR/cargo"
            export CARGO_NET_OFFLINE=true
            cargo metadata --format-version 1 --no-deps --locked |
              jq -e --arg msrv ${lib.escapeShellArg msrv} 'all(.packages[]; .rust_version == $msrv)' || {
                echo "Every workspace member must declare the shared rust-version." >&2
                exit 1
              }
            cargo ${targets}
          '';
          installPhase = /* bash */ "touch $out";
        };
      };
    };
}
