{ lib, ... }: {
  perSystem = { pkgs, toolchain, ... }: {
    files.file.".gitattributes".text = lib.mkAfter /* gitattributes */ ''
      /Cargo.lock linguist-generated=true
      # Preserve the final blank line emitted by crate2nix.
      /Cargo.nix linguist-generated=true whitespace=-blank-at-eof
    '';
    generate = /* bash */ "nix run .#generate-cargo";
    packages.generate-cargo = pkgs.writeShellApplication {
      name = "generate-cargo";
      runtimeInputs = [
        toolchain
        pkgs.crate2nix
      ];
      text = /* bash */ ''
        if [[ ! -f Cargo.lock ]]; then cargo generate-lockfile; fi
        crate2nix generate
      '';
    };
  };
}
