{ inputs, ... }:
let
  target = {
    host = "i586-unknown-linux-gnu";
    cpu = "pentium-mmx";
  };
in
{
  imports = [ inputs.den.flakeModule ];
  systems = [ "x86_64-linux" ];

  flake.lib.libretto = target // {
    kernel = builtins.fromJSON (builtins.readFile ../kernel.json);
    finixRevision = inputs.finix.rev;
  };

  perSystem =
    { system, ... }:
    let
      pkgs = inputs.nixpkgs-unstable.legacyPackages.${system};
      startup = import ../startup.nix { inherit inputs system target; };
    in
    {
      packages.finit = startup.finit;
      checks.finit = import ../tests/finit.nix { inherit pkgs startup target; };

      formatter = pkgs.nixfmt;
      devShells.default = pkgs.mkShellNoCC {
        packages = [
          pkgs.actionlint
          pkgs.nixfmt
          pkgs.shellcheck
        ];
      };
    };
}
