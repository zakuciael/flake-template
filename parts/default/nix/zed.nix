{ flake-parts-lib, lib, ... }:
{
  options.perSystem = flake-parts-lib.mkPerSystemOption (
    { config, pkgs, ... }:
    let
      json = pkgs.formats.json { };
    in
    {
      options.zed.settings = lib.mkOption { inherit (json) type; };
      config = {
        zed.settings = {
          languages = {
            Nix.language_servers = [
              "nixd"
              "statix"
              "deadnix"
              "!nil"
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
