{ inputs, ... }:
{
  flake-file.inputs.rust-overlay = {
    url = "github:oxalica/rust-overlay";
    tackType = "fetch";
  };

  perSystem = { pkgs, ... }: {
    _module.args.toolchain = (pkgs.extend (import inputs.rust-overlay)).rust-bin.fromRustupToolchainFile ../../rust-toolchain.toml;
  };
}
