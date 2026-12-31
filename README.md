# Arise Gentoo overlay

The overlay retains the current release, one previous release for explicit
fallback, and the live source ebuild. Older artifacts remain available on
GitHub. Contract checks follow the current Makefile version and test phases
abort when Go tests fail. The fallback intentionally retains a redundant
keyworded version for recovery.

This is the maintained Gentoo packaging repository for
[Arise](https://github.com/airencracken/arise).

## Add the repository

With `app-eselect/eselect-repository` installed:

```bash
eselect repository add arise-overlay git \
  https://github.com/airencracken/arise-overlay.git
emaint sync -r arise-overlay
```

Or create `/etc/portage/repos.conf/arise-overlay.conf`:

```ini
[arise-overlay]
location = /var/db/repos/arise-overlay
sync-type = git
sync-uri = https://github.com/airencracken/arise-overlay.git
auto-sync = yes
```

Then install:

```bash
emerge --ask sys-apps/arise-bin
```

`sys-apps/arise-bin` is the fast bootstrap path. It installs the official
statically linked release bundle without installing Go or compiling Arise.
Use `sys-apps/arise` instead when you want a local source build or the optional
`pie` build mode. The two packages install the same command and are mutually
exclusive.

For a minimal, newly unpacked stage3, use the tested
[bootstrap handoff](BOOTSTRAP.md). It documents the testing keyword, the exact
Portage boundary, and the first Arise commands.

The versioned source package builds without network access using a small,
release-bound vendor archive from
[`arise-overlay-assets`](https://github.com/airencracken/arise-overlay-assets).
The ebuild verifies the archive's provenance manifest against its source
commit and module metadata before compiling with `GOPROXY=off`.

The `9999` ebuild follows the main branch and is intended for development.
Arise remains experimental and the versioned release is testing-keyworded for
`~amd64`; keep Portage installed as the reference and recovery implementation.

## USE flags

- `info`: build and install the GNU Info manual where the release supports it;
- `pie`: build a position-independent executable instead of the default
  standalone recovery binary.
- `rsync`: install the optional rsync repository transport.
- Enable `tui` on the live source ebuild for `arise explore @world` and
  `arise history --tui`. The default build leaves out the terminal UI.
- `test`: run the upstream non-live test suite.

The default binary is statically linked. The ebuild explicitly selects Go's
executable build mode instead of Gentoo's normal PIE default, keeping the Arise
recovery control plane independent of the host dynamic loader and
shared-library state. Users who prefer Gentoo's normal hardening tradeoff can
enable `pie` on `sys-apps/arise`. The `arise-bin` release artifact is static by
design. Both packages install the man page and Bash completion.

The binary release format, provenance manifest, architecture policy, and
publication gates are maintained in
[`BINARY_RELEASE_CONTRACT.md`](BINARY_RELEASE_CONTRACT.md).

See `USE_FLAGS.md` for the longer-term capability policy.
Arise has built-in readers for gzip, bzip2, and zstd binary packages.
Individual ebuilds can still call system tools during builds.

## Live companion packages

- [Awaken](https://github.com/airencracken/awaken) checks a mounted
  destination and reviews Gentoo stage archives without extracting them.
- [Maize](https://github.com/airencracken/maize) reviews kernel configuration
  and boot requirements.

Both live packages follow upstream master. Accept live keywords only for
the specific packages you plan to test. For example, add these entries
under `/etc/portage/package.accept_keywords`.

```text
=sys-apps/awaken-9999::arise-overlay **
=sys-apps/maize-9999::arise-overlay **
```

Review the plan first.

```sh
arise --pretend =sys-apps/awaken-9999 =sys-apps/maize-9999
```

Both build static executables by default. Enable `tui` for interactive
review in the same executable. For example, run `awaken plan --target
/mnt/gentoo --tui` or `maize review --tui`. A static executable can still
need external tools. Awaken uses xz and zstd for those archive formats.

## Maintenance

```bash
make check
make manifest VERSION=0.0.1
make manifest PACKAGE=arise-bin VERSION=0.0.23
make local-build ARISE_SOURCE_DIR=/path/to/arise
```

`make local-build` exercises the current source through Portage in disposable
state without merging it. `make local-install` is the explicit live-system
mutation step. See `LOCAL_DEVELOPMENT.md`.

Cross-repository releases are prepared, verified, and published by the
dedicated [arise-release](https://github.com/airencracken/arise-release)
manager:

```bash
arise-release prepare 0.0.10
arise-release verify 0.0.10
arise-release publish 0.0.10
```

This repository retains Manifest generation, metadata cache, package QA, and
local Portage build primitives that intrinsically belong to the overlay. The
release manager owns the versioned ebuild template as well as tagging,
publishing, asset uploads, and cross-repository coordination.

Published tags and dependency archives are immutable. Fix a bad release with a
new patch version rather than replacing its inputs.
