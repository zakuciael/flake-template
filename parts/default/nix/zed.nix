{ flake-parts-lib, lib, ... }:
{
  options.perSystem = flake-parts-lib.mkPerSystemOption (
    { config, pkgs, ... }:
    let
      json = pkgs.formats.json { };
    in
    {
      options.zed.tasks = lib.mkOption {
        description = "Zed tasks keyed by label. Use a command string or a task object.";
        type = lib.types.attrsOf (
          lib.types.coercedTo lib.types.str (command: { inherit command; }) (
            lib.types.submodule {
              freeformType = lib.types.attrsOf json.type;
              options.command = lib.mkOption { type = lib.types.str; };
            }
          )
        );
      };
      options.zed.settings = lib.mkOption { inherit (json) type; };
      config = {
        zed.tasks = {
          "Format project files" = "just fmt";
          "Run flake checks" = "just check";
          "Regenerate files" = "just generate";
          "Sync Tack pins" = "just lock";
          "Update all inputs" = "just update";
        };
        files.file.".zed/tasks.json".source =
          config.zed.tasks
          |> lib.mapAttrsToList (
            label: task:
            {
              allow_concurrent_runs = false;
              use_new_terminal = false;
            }
            // task
            // {
              inherit label;
            }
          )
          |> json.generate "tasks.json";
        zed.settings = {
          languages = {
            Nix.language_servers = [
              "nixd"
              "statix"
              "deadnix"
              "!nil"
              "..."
            ];
            Just.language_servers = [
              "just-lsp"
              "..."
            ];
            TOML.language_servers = [
              "tombi"
              "!taplo"
              "..."
            ];
          };
          lsp.nixd.settings = {
            nixpkgs.expr = /* nix */ "(import ./nixd.nix).nixpkgs";
            options = {
              flake-parts.expr = /* nix */ "(import ./nixd.nix).debug.options";
              flake-parts-per-system.expr = /* nix */ "(import ./nixd.nix).currentSystem.options";
            };
          };
        };
        files.file.".zed/settings.json".source = config.zed.settings |> json.generate "settings.json";
      };
    }
  );
}
