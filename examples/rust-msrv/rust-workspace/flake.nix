{
  nixConfig = {
    extra-experimental-features = [ "pipe-operators" ];
    extra-substituters = [ "https://cache.zakku.eu" ];
    extra-trusted-public-keys = [
      "cache.zakku.eu-1:X219JrBeYMjhvMb0BXYci2gyAAiOQj4dGizzf+yCVcI="
    ];
  };

  outputs =
    { self, ... }@args:
    (import ./eval.nix {
      flakeSelf = self;
      tackOverrides = args.tackOverrides or { };
    }).outputs;
}
