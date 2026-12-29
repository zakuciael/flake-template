{
  inputs,
  config,
  lib,
  ...
}:
let
  inherit (config) flake-file;
in
{
  imports = [ inputs.flake-file.flakeModules.tack ];
  systems = [ "x86_64-linux" ];
  debug = true;
  flake-file = {
    inputs = {
      nixpkgs.url = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.zst";
      flake-parts.url = "github:hercules-ci/flake-parts";
      flake-file.url = "github:denful/flake-file";
      import-tree.url = "github:denful/import-tree";
      tack.url = "github:manic-systems/tack";
    };
    # An unqualified sync must only lock new inputs.
    preProcess = lib.mapAttrs (_: pin: pin // { frozen = true; });
    tack = {
      allFollow = {
        nixpkgs = "nixpkgs";
        nixpkgs-lib = "nixpkgs";
        flake-parts = "flake-parts";
      };
      package =
        pkgs:
        let
          tack = inputs.tack.packages.${pkgs.stdenv.hostPlatform.system}.default;
        in
        pkgs.symlinkJoin {
          name = "tack";
          paths = [ tack ];
          nativeBuildInputs = [ pkgs.makeWrapper ];
          postBuild = /* bash */ ''
            wrapProgram "$out/bin/tack" \
              --set-default TACK_NIX_CONF_TOKENS 1 \
              --set-default SSL_CERT_FILE ${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt
          '';
          meta.mainProgram = "tack";
        };
    };
  };
  perSystem =
    { pkgs, ... }:
    let
      writer = flake-file.apps.write-tack pkgs;
    in
    {
      _module.args.tack = flake-file.tack.package pkgs;
      checks.check-tack = flake-file.check-tack pkgs;
      packages = {
        write-lock = writer;
        update-inputs = pkgs.writeShellApplication {
          name = "update-inputs";
          text = /* bash */ ''
            if (( $# == 0 )); then
              set -- ${flake-file.inputs |> builtins.attrNames |> lib.escapeShellArgs}
            fi
            exec ${lib.getExe writer} "$@"
          '';
        };
      };
    };
}
