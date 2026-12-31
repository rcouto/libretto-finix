# Libretto Finix

This repository tracks [Finix](https://github.com/finix-community/finix)
for the Toshiba Libretto 100CT. It currently provides a read-only dependency
preview for the Pentium MMX target. It does not build an image or update pins.

## Preview updates

Run **Preview dependencies** in GitHub Actions. The manual workflow uses the
[shared Libretto action](https://github.com/rcouto/libretto-kernel/tree/560dfb92c1873cc3304a471ff4e1fb3d6fa4a3b4/preview)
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
