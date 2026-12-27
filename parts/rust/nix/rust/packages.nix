{ lib, ... }:
{
  # Generation must remain available when Cargo.nix has not been written yet.
  perSystem =
    {
      pkgs,
      toolchain,
      rustSource,
      ...
    }:
    let
      crates = import ../../Cargo.nix {
        inherit pkgs;
        buildRustCrateForPkgs =
          p: args:
          let
            build = p.buildRustCrate.override {
              rustc = toolchain;
              cargo = toolchain;
            };
          in
          build (
            args
            // lib.optionalAttrs (args.src ? origSrc) {
              src = rustSource args.src;
            }
          );
      };
      manifest = ../../Cargo.toml |> builtins.readFile |> fromTOML;
      defaultMember = manifest.workspace.default-members |> builtins.head;
      defaultName =
        (../../. + "/${defaultMember}/Cargo.toml" |> builtins.readFile |> fromTOML).package.name;
      packages = crates.workspaceMembers |> lib.mapAttrs (_: crate: crate.build);
    in
    lib.optionalAttrs (builtins.pathExists ../../Cargo.nix) {
      packages = packages // {
        default = if manifest ? package then crates.rootCrate.build else packages.${defaultName};
      };
      checks = packages |> lib.mapAttrs' (name: lib.nameValuePair "build-${name}");
    };
}
