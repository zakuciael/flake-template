{ flake-parts-lib, lib, ... }:
let
  # Child Nix commands and nixd do not inherit the flake's nixConfig.
  enablePipeOperators = /* bash */ ''
    export NIX_CONFIG="''${NIX_CONFIG-}
    extra-experimental-features = pipe-operators"
  '';
in
{
  options.perSystem = flake-parts-lib.mkPerSystemOption (
    {
      config,
      pkgs,
      tack,
      ...
    }:
    {
      options.shell = {
        packages = lib.mkOption { type = lib.types.listOf lib.types.package; };
        env = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = { };
        };
      };
      config = {
        shell.packages = [
          pkgs.just-lsp
          pkgs.nixd
          pkgs.tombi
          tack
        ];
        devShells.default = pkgs.mkShell {
          shellHook = enablePipeOperators;
          inherit (config.shell) packages env;
          inputsFrom = [
            config.just-flake.outputs.devShell
            config.treefmt.build.devShell
            config.pre-commit.devShell
          ];
        };
      };
    }
  );
}
