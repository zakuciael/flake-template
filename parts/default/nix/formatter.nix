{ inputs, ... }:
{
  imports = [ "${inputs.treefmt-nix}/flake-module.nix" ];
  flake-file.inputs.treefmt-nix = {
    url = "github:numtide/treefmt-nix";
    tackType = "fetch";
  };

  perSystem = { config, ... }: {
    treefmt = {
      projectRootFile = "flake.nix";
      flakeFormatter = true;
      settings.global.excludes = [
        ".tack/*"
        "LICENSE"
        "LICENSE.*"
        "LICENSE-*"
        "LICENSES/**"
      ]
      ++ builtins.attrNames config.files.file;
      programs = {
        nixfmt.enable = true;
        deadnix.enable = true;
        statix.enable = true;
        jsonfmt.enable = true;
        mdformat.enable = true;
      };
    };
  };
}
