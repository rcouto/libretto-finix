{
  inputs,
  system,
  target,
}:
let
  inherit (inputs.nixpkgs-unstable) lib;
  forTarget = pkgs: lib.optionalAttrs (pkgs.stdenv.hostPlatform.config == target.host);
  pkgs = import inputs.nixpkgs-unstable {
    localSystem = system;
    crossSystem = {
      config = target.host;
      gcc.arch = target.cpu;
    };
    # i586 is outside the standard Nixpkgs platform list. Scope the
    # exception to this import. Shadow and util-linux check PAM's metadata
    # independently when deciding whether to include login support.
    config.allowUnsupportedSystem = true;
    overlays = [
      (_: prev: {
        # Nixpkgs names the 32-bit glibc loader for i686 but leaves i586
        # empty. Only fill the missing path in the target linker wrapper.
        bintools = prev.bintools.overrideAttrs (
          old:
          lib.optionalAttrs
            (old.env.targetPrefix == "${target.host}-" && old.env.dynamicLinker == "" && old.env.libc_lib != "")
            {
              env = old.env // {
                dynamicLinker = "${old.env.libc_lib}/lib/ld-linux.so.2";
              };
            }
        );

        # The startup plugin needs only filesystem tools. Use the same
        # minimal util-linux as e2fsprogs for these, leaving the full
        # login and lastlog outputs available to console login.
        util-linux =
          prev.util-linux
          // forTarget prev {
            inherit (prev.util-linuxMinimal) mount swap;
          };
        unixtools =
          prev.unixtools
          // forTarget prev {
            fsck = prev.unixtools.fsck.override {
              pkgs = prev // {
                util-linux = prev.util-linuxMinimal;
              };
            };
          };

        linux-pam = prev.linux-pam.overrideAttrs (old: {
          meta = old.meta // {
            platforms = old.meta.platforms ++ [ "i586-linux" ];
          };
        });
      })
    ];
  };

  finix = import inputs.finix;
  # Ask Finix for the same package it would use to start a text console.
  # The root filesystem selects the early filesystem helpers for the plugin.
  systemConfig = finix.lib.finixSystem {
    inherit lib;
    modules = [
      finix.nixosModules.getty
      finix.nixosModules.mdevd
      {
        nixpkgs.pkgs = pkgs;
        boot.kernel.enable = false;
        boot.initrd.enable = false;
        boot.bootspec.enable = false;
        fileSystems."/" = {
          fsType = "ext4";
          device = "/dev/sda1";
        };
        services.getty = {
          enable = true;
          ttys = [ "tty1" ];
        };
        services.mdevd.enable = true;
      }
    ];
  };
in
assert lib.meta.availableOn pkgs.stdenv.hostPlatform pkgs.pam;
{
  inherit (pkgs.stdenv) cc;
  finit = systemConfig.config.finit.package;
  init = systemConfig.config.boot.init;
}
