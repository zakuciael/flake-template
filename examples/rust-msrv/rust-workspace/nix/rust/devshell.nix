{
  perSystem = { pkgs, toolchain, ... }: {
    shell = {
      packages = [
        toolchain
        pkgs.crate2nix
        pkgs.jq
        pkgs.cargo-nextest
      ];
      env = {
        RUST_SRC_PATH = "${toolchain}/lib/rustlib/src/rust/library";
        RUSTC = "${toolchain}/bin/rustc";
        RUSTDOC = "${toolchain}/bin/rustdoc";
      };
    };
  };
}
