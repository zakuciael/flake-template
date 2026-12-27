{ lib, ... }: {
  perSystem = { pkgs, ... }: {
    _module.args.writePythonTool =
      {
        name,
        runtimeInputs,
        makeWrapperArgs ? [ ],
      }:
      pkgs.writers.writePython3Bin name {
        # Keep the existing 88-column style and line breaks before operators.
        flakeIgnore = [
          "E501"
          "W503"
        ];
        makeWrapperArgs = [
          "--prefix"
          "PATH"
          ":"
          (runtimeInputs |> lib.makeBinPath)
        ]
        ++ makeWrapperArgs;
      };
  };
}
