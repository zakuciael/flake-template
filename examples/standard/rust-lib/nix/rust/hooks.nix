{ lib, ... }:
{
  perSystem =
    {
      pkgs,
      toolchain,
      clippy,
      checkCargo,
      ...
    }:
    {
      localHooks = {
        rust-clippy = {
          enable = true;
          entry = lib.getExe (
            pkgs.writeShellApplication {
              name = "rust-clippy";
              runtimeInputs = [
                toolchain
                pkgs.stdenv.cc
              ];
              text = clippy;
            }
          );
          files = "(\\.rs|Cargo\\.(toml|lock)|clippy\\.toml|rust-toolchain\\.toml)$";
          pass_filenames = false;
        };
        cargo-nix = {
          enable = true;
          entry = lib.getExe checkCargo;
          always_run = true;
          pass_filenames = false;
        };
      };
    };
}
