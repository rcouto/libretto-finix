# Libretto Finix

This repository tracks [Finix](https://github.com/finix-community/finix)
for the Toshiba Libretto 100CT. The Nix build targets a Pentium MMX
from x86_64 Linux. It builds the Finit startup program selected by Finix
and its early boot plugin. A complete operating system image is separate.

## Build and check Finit

Run these commands from this checkout with Nix flakes enabled.

```sh
nix build --dry-run .#finit
nix build .#finit
cat "$(nix build --no-link --print-out-paths .#checks.x86_64-linux.finit)"
```

The first build can take hours because Nix needs an i586 cross compiler
and C library. The check inspects the compiler's default CPU features, the
two 32-bit x86 binaries, the glibc loader and the plugin path embedded in Finit. It runs on
the build host without executing the target binaries. A boot test is still
needed to demonstrate that they work on a Pentium MMX.

The test configuration selects one text console, mdevd and ext4 filesystem
helpers. The disk name is an input to the Finix configuration only. No
disk is accessed. The cross package set opts into i586 locally and declares
Linux-PAM available for that platform so the login tools retain PAM
support. The linker wrapper also supplies the target glibc loader when
Nixpkgs leaves its path empty for i586. The host package set keeps its
usual platform settings.

The startup plugin uses the mount, swap and filesystem check tools from
`util-linuxMinimal`, already needed for ext4. This keeps SQLite out of early
boot. The full console login configuration still selects PAM and the
SQLite-backed last-login module. The startup build does not test login.

In GitHub Actions, manually run **Libretto Finix** and select **Build
and check the Pentium MMX startup programs**. The build job has a four-hour
limit and reports elapsed time and disk usage in the log. It uses the public
Nix cache and publishes no packages by default. The workflow never runs on a schedule.

After the checks pass, the same runner measures two temporary exports.
A compressed archive contains Finit, its plugin and their runtime store
paths. A file-backed Nix cache contains these paths plus the i586 cross
compiler and its dependencies. The job compares the exported path list,
hashes, sizes and references to the local store and reports the extra
space the compiler needs. This checks metadata only. Both exports are
discarded. A separate import test is needed to establish package reuse.

## Publish tested Nix outputs

On `main`, select **Build, test and publish to Cachix on main** for the
same four-hour job with a signed package download check. This option
includes the build even if the ordinary trial option is unchecked. It
requires the protected `cachix` environment and a dedicated write token
as described in the [shared cache setup](https://github.com/rcouto/libretto-kernel#publish-tested-nix-outputs).

After the binary checks and temporary size measurements pass, the job
pushes Finit, the startup plugin, the i586 cross compiler and their
dependencies. It retrieves them in an empty store with builds disabled,
verifies the selected cache signature on each requested package and
compares the complete dependency graph and hashes. The job summary lists
the verified store paths. This does not publish an image or prove login.

## Preview updates

Leave both options off for a dependency preview. The workflow uses the
[shared Libretto action](https://github.com/rcouto/libretto-kernel/tree/9510bc83faa5bbe21352c4c6d07a58d6e43aacbf/preview)
at a pinned commit. It reports available input updates and published kernel
candidates in the job summary. It has read-only access.

To run locally, place `libretto-kernel` and `libretto-finix` beside each other.
Use the kernel revision pinned in `.github/workflows/preview.yml` to reproduce
the hosted preview. From the root of `libretto-finix`, run the following
commands with Nix and its `nix-command` and `flakes` features enabled.

```sh
nix eval --impure --raw --refresh --file ../libretto-kernel/preview/default.nix
nix eval --json .#lib.libretto
```

The first command reads public metadata and the local pins. The second shows
the selected Finix revision and hardware target. The development shell and
formatter run on x86_64 Linux.

A `null` value in `kernel.json` means no kernel release has been adopted.
Finix waits for a verified kernel and matching modules from
[libretto-kernel](https://github.com/rcouto/libretto-kernel). The preview
does not fall back to another kernel or install a release.

The MIT license covers the original files here. Upstream projects retain
their own licenses.
