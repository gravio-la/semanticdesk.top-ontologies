{
  description = "LinkML ontology project (uses ontology-infra)";

  inputs = {
    ontology-infra.url = "github:gravio-la/linkml-ontology-development-template";
    graviola-linkml.url = "github:gravio-la/graviola-linkml";
    # For local dev:
    # ontology-infra.url = "path:../ontology-infra";
    # graviola-linkml.url = "path:../../graviola-next/libraries/graviola-linkml-generator";
    nixpkgs.follows = "ontology-infra/nixpkgs";
  };

  outputs =
    {
      self,
      ontology-infra,
      graviola-linkml,
      nixpkgs,
    }:
    let
      inherit (nixpkgs) lib;
      systems = lib.attrNames ontology-infra.devShells;
      eachSystem = lib.genAttrs systems;

      graviolaPackages = system: graviola-linkml.packages.${system};
      graviolaApps = system: graviola-linkml.apps.${system};

      withGraviolaLinkml =
        system: shell:
        nixpkgs.legacyPackages.${system}.mkShell {
          inputsFrom = [ shell ];
          # Only the CLI package — generate/side-schema are writeShellApplication (nix run apps).
          packages = [
            (graviolaPackages system).graviola-linkml
          ];
        };
    in
    {
      devShells = eachSystem (
        system:
        lib.mapAttrs (
          name: shell:
          if name == "default" || name == "ontology" then
            withGraviolaLinkml system shell
          else
            shell
        ) ontology-infra.devShells.${system}
      );

      apps = eachSystem (
        system:
        let
          glApps = graviolaApps system;
        in
        {
          generate-graviola = glApps.generate;
          side-schema = glApps.side-schema;
        }
      );

      packages = eachSystem (
        system:
        let
          glPkgs = graviolaPackages system;
        in
        {
          generate-graviola = glPkgs.generate;
          side-schema = glPkgs.side-schema;
        }
      );
    };
}
