{
  inputs,
  flake-parts-lib,
  lib,
  ...
}:
{
  imports = [ "${inputs.just-flake}/flake-module.nix" ];
  config.flake-file.inputs.just-flake = {
    url = "github:juspay/just-flake";
    tackType = "fetch";
  };

  options.perSystem = flake-parts-lib.mkPerSystemOption (
    { config, ... }: {
      options.generate = lib.mkOption { type = lib.types.lines; };
      config = {
        generate = lib.mkAfter /* bash */ "nix run .#write-files";
        just-flake.features = {
          treefmt.enable = true;
          project = {
            enable = true;
            justfile = /* just */ ''
              # Run all CI checks for this system
              check:
                  nix flake check

              # Sync pins without updating existing inputs
              lock:
                  nix run .#write-lock

              # Update named inputs or all inputs by default
              [positional-arguments]
              update *inputs:
                  nix run .#update-inputs -- "$@"

              # Regenerate project files
              generate:
                  ${config.generate |> lib.replaceStrings [ "\n" ] [ "\n    " ]}
            '';
          };
        };
      };
    }
  );
}
