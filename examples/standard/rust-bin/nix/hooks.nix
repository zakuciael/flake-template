{
  inputs,
  lib,
  config,
  flake-parts-lib,
  ...
}:
let
  inherit (config) flake-file;
in
{
  imports = [ "${inputs.git-hooks}/flake-module.nix" ];
  config.flake-file.inputs.git-hooks = {
    url = "github:cachix/git-hooks.nix";
    tackType = "fetch";
  };

  options.perSystem = flake-parts-lib.mkPerSystemOption (
    {
      pkgs,
      self',
      system,
      config,
      ...
    }:
    let
      # check-tack verifies pins.toml. The lock must still match the declared URLs.
      checkLock = pkgs.writeShellApplication {
        name = "check-lock";
        runtimeInputs = [ pkgs.jq ];
        text = /* bash */ ''
          jq -e --argjson urls ${
            flake-file.inputs
            |> lib.mapAttrs (_: pin: pin.url)
            |> builtins.toJSON
            |> lib.escapeShellArg
          } \
            '.["$declared"] == $urls and (del(.["$declared"]) | keys) == ($urls | keys)' .tack/pins.lock.json >/dev/null ||
            { echo "Stale Tack lock. Run just lock." >&2; exit 1; }
        '';
      };
      always = entry: {
        enable = true;
        inherit entry;
        always_run = true;
        pass_filenames = false;
      };
    in
    {
      options.localHooks = lib.mkOption {
        type = lib.types.attrsOf lib.types.raw;
        description = "Git hooks covered by separate flake checks in the sandbox.";
      };
      config = {
        # The sandbox cannot run a nested build. CI runs check-tack directly.
        localHooks.check-tack = always "nix build --offline --no-link .#checks.${system}.check-tack";
        pre-commit = {
          check.enable = false;
          settings.hooks = config.localHooks // {
            treefmt.enable = true;
            check-lock = always (lib.getExe checkLock);
            write-files = always (lib.getExe self'.packages.write-files);
          };
        };
        checks.pre-commit = config.pre-commit.settings.run.overrideAttrs {
          SKIP = config.localHooks |> builtins.attrNames |> lib.concatStringsSep ",";
        };
      };
    }
  );
}
