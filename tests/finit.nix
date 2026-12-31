{
  pkgs,
  startup,
  target,
}:
let
  inherit (pkgs) lib;
  inherit (startup) cc finit;
  prefix = "--with-plugin-path=";
  pluginFlag =
    lib.lists.findSingle (lib.hasPrefix prefix) (throw "Missing Finix startup plugin")
      (throw "More than one Finit plugin search path")
      finit.configureFlags;
  pluginDir = lib.removePrefix prefix pluginFlag;
in
pkgs.runCommand "libretto-finit-check"
  {
    nativeBuildInputs = [ pkgs.binutils ];
    passthru.exportRoots = {
      compiler = cc.outPath;
      finit = finit.outPath;
      plugin = lib.removeSuffix "/lib/finit/plugins" pluginDir;
    };
  }
  ''
    bash ${./check.sh} \
      ${lib.getExe cc} \
      ${lib.escapeShellArg target.host} \
      ${startup.init} \
      ${lib.escapeShellArg pluginDir} \
      ${lib.escapeShellArg cc.bintools.dynamicLinker} \
      "$out"
  ''
