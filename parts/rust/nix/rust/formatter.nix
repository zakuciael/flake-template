{
  perSystem = { toolchain, ... }: {
    treefmt = {
      programs.rustfmt = {
        enable = true;
        package = toolchain;
      };
      settings.global.excludes = [ "Cargo.nix" ];
    };
  };
}
