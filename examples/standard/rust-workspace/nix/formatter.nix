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
      # The pre-commit check already runs the full formatter.
      flakeCheck = false;
      settings.global.excludes = [
        ".tack/*"
        "just-flake.just"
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
        just.enable = true;
        jsonfmt.enable = true;
        mdformat.enable = true;
      };
    };
  };
}
