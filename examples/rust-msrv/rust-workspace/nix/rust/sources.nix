{ lib, ... }:
{
  # Include embedded data under src/. Extend this list for files
  # read by a build script outside these directories.
  perSystem._module.args.rustSource =
    src:
    let
      root = src.origSrc or src;
      filtered = lib.cleanSourceWith {
        inherit src;
        filter =
          path: type:
          let
            rel = path |> toString |> lib.removePrefix (toString root + "/");
            name = baseNameOf path;
          in
          if type == "directory" then
            !(builtins.elem name [
              ".git"
              ".tack"
              "target"
              ".direnv"
              ".zed"
              "nix"
            ])
          else
            builtins.elem name [
              "Cargo.toml"
              "Cargo.lock"
              "clippy.toml"
            ]
            || lib.hasSuffix ".rs" name
            || builtins.match "(.*/)?src/.*" rel != null;
      };
    in
    # Ignore directories left empty by the filter, such as a new docs/ tree.
    lib.fileset.toSource {
      inherit root;
      fileset = filtered |> lib.fileset.fromSource;
    };
}
