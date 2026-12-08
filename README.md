# Rastakware GNU/Linux

Rastakware is an experimental GNU/Linux distribution project.

## Project status

The [bootstrap script](toolchain.sh) implements the LFS 13.1 (systemd)
cross-toolchain stage for `x86_64-rastakware-linux-gnu` without multilib. It
builds Binutils 2.47 and GCC 16.2.0, installs the Linux 7.1.8 API headers, and
builds glibc 2.44 and Libstdc++. The temporary tools and final system
are later stages of the LFS build.

## Building the cross-toolchain

On an x86-64 Linux host that meets the [LFS host requirements](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter02/hostreqs.html),
run the script as an unprivileged user with a writable sysroot on a Linux
filesystem. Under WSL, use a directory in your Linux home. Place the seven
source archives and the two glibc patches in one directory and verify them
against the [LFS checksums](https://www.linuxfromscratch.org/lfs/downloads/13.1-systemd/md5sums).

```bash
./toolchain.sh "$HOME/rastakware" "$HOME/rastakware-sources"
```

The script reports missing inputs before starting, installs the cross-compiler
under `SYSROOT/tools`, and checks that C and C++ programs link against the
target system. It prints and keeps the per-run build directory under the sysroot
for troubleshooting. The [original bootstrap and build notes](https://github.com/lalyre/rastakware.org/tree/5fe76ec81a0c5cca06411571d35bd176c53b8012)
are available in Git history.

## Documentation

| Reference | Local copy | Official publication |
| --- | --- | --- |
| Filesystem Hierarchy Standard 3.0 (November 20, 2026) | [Standalone HTML](documentation/fhs-3.0.html) | [freedesktop.org](https://specifications.freedesktop.org/fhs/latest-single/) |
| Linux From Scratch 13.1 (systemd, September 1, 2026) | [Official PDF](documentation/LFS-SYSD-BOOK-13.1.pdf) | [Linux From Scratch](https://www.linuxfromscratch.org/lfs/view/stable-systemd/) |

## Packages and patches

The source lists follow the published LFS 13.1 (systemd) release. Each CSV row
contains a name, a version and an upstream source URL, separated by semicolons.
The version in a patch row is the target package version.

- [toolchain.csv](toolchain.csv) lists sources for the cross-toolchain and temporary tools.
- [system.csv](system.csv) lists the remaining base system sources and supplemental archives.
- [patches.csv](patches.csv) lists the patches required by the book and upstream
  patch series for the listed GNU sources.

Use the [LFS build instructions](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/)
with the [upstream checksums](https://www.linuxfromscratch.org/lfs/downloads/13.1-systemd/md5sums).
Check the [LFS errata](https://www.linuxfromscratch.org/lfs/errata/13.1-systemd/)
and [security advisories](https://www.linuxfromscratch.org/advisories/) for updates
published after the release.

Apply the upstream series in the order listed for each package, from the root
of its extracted source tree.

| Source package | Upstream series | Patch format |
| --- | --- | --- |
| Bash 5.3 | [GNU Bash patches](https://ftp.gnu.org/gnu/bash/bash-5.3-patches/) | `patch -p0` |
| Readline 8.3 | [GNU Readline patches](https://ftp.gnu.org/gnu/readline/readline-8.3-patches/) | `patch -p0` in the standalone Readline tree |
| Ncurses 6.6 | [Maintainer's weekly patches](https://invisible-mirror.net/archives/ncurses/6.6/) | Decompress each `.patch.gz`, then use `patch -p1`. The source archive is dated 2025-12-30. Apply the series starting with 2025-12-31. |

GNU also publishes a [GCC 16.1.0 to 16.2.0 diff](https://ftp.gnu.org/gnu/gcc/gcc-16.2.0/gcc-16.1.0-16.2.0.diff.xz)
for upgrading the 16.1.0 source tree. The toolchain list already uses the
16.2.0 archive. Glibc publishes ongoing fixes on its
[2.44 stable branch](https://sourceware.org/glibc/sources.html). The LFS
Glibc patch in the CSV is a snapshot of fixes from that branch.

