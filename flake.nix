{
  description = "Toshiba Libretto 100CT Finix userland";

  inputs = {
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs-unstable";
    den.url = "github:denful/den";
    import-tree.url = "github:denful/import-tree";
    finix = {
      url = "github:finix-community/finix/main";
      flake = false;
    };
  };

  outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);
}
