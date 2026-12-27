{ lib, ... }: {
  perSystem =
    {
      pkgs,
      config,
      self',
      system,
      writePythonTool,
      ...
    }:
    let
      projects = config.checks.parts;
      # Evaluate the example writers outside the sandbox. Inside it, the
      # builders can render files and validate frozen pins without a daemon.
      examples = ../../examples;
      writers =
        examples
        |> builtins.readDir
        |> lib.mapAttrs (
          group: _:
          (examples + "/${group}")
          |> builtins.readDir
          |> lib.mapAttrs (
            layout: _:
            let
              example = import (examples + "/${group}/${layout}/eval.nix") { };
              packages = example.outputs.packages.${system};
            in
            {
              files = lib.getExe packages.write-files;
              lock = lib.getExe packages.write-lock;
            }
          )
        );
    in
    {
      files.file.".gitattributes".text = lib.mkAfter /* gitattributes */ ''
        /examples/** linguist-generated=true
        # Preserve the final blank line emitted by crate2nix.
        /examples/**/Cargo.nix whitespace=-blank-at-eof
      '';
      treefmt.settings.global.excludes = [ "examples/**" ];
      just-flake.features.examples = {
        enable = true;
        justfile = /* just */ ''
          # Regenerate all template examples
          examples:
              nix run .#examples
        '';
      };
      packages.examples = writePythonTool {
        name = "update-examples";
        runtimeInputs = [
          pkgs.gitMinimal
          pkgs.rsync
          self'.packages.default
        ];
        makeWrapperArgs = [
          "--add-flag"
          projects
          "--add-flag"
          "--update"
        ];
      } ./examples.py;
      checks.examples =
        pkgs.runCommand "check-examples"
          {
            nativeBuildInputs = [
              pkgs.gitMinimal
              pkgs.python3
            ];
            EXAMPLES = examples;
            WRITERS = builtins.toJSON writers;
          }
          /* bash */ ''
            export HOME="$TMPDIR"
            cp -R ${projects} projects
            chmod -R u+w projects
            python3 ${./examples.py} "$PWD/projects"
            touch "$out"
          '';
    };
}
