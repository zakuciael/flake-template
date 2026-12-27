{ inputs, ... }:
{
  flake-file.inputs.flake-parts-builder = {
    url = "github:tsandrini/flake-parts-builder";
    tackType = "fetch";
  };

  perSystem = { pkgs, ... }: {
    packages = {
      # Only the builder executable is needed. The upstream flake also
      # installs its own Nix, formatter, and parts collection.
      builder = pkgs.rustPlatform.buildRustPackage {
        pname = "flake-parts-builder";
        version = "1.0.0-b2";
        src = inputs.flake-parts-builder;
        cargoHash = "sha256-Vb5QPw8inbG3oLLsaMe53jiMTqTWrHsPf/HdeduE2YE=";
        # Upstream tests invoke Nix against remote flakes. Exercise the
        # executable against our packaged store in the template tests.
        doCheck = false;
      };
      flake-parts = pkgs.runCommand "template-parts" { } /* bash */ ''
        mkdir -p "$out/flake-parts"
        cp -R ${../../parts}/. "$out/flake-parts/"
        chmod -R u+w "$out"
        for src in "$out"/flake-parts/rust-*/src; do
          cat ${./package.toml} > "$src/../Cargo.toml"
        done
        for manifest in "$out"/flake-parts/*/Cargo.toml; do
          cat ${./rust-lints.toml} >> "$manifest"
        done
        base="$out/flake-parts/default"
        cp ${../../.envrc} "$base/.envrc"
        cp ${../../.gitignore} "$base/.gitignore"
        cp ${../../justfile} "$base/justfile"
        cp ${../../eval.nix} "$base/eval.nix"
        cp -R ${../../.tack} "$base/.tack"
      '';
    };
  };
}
