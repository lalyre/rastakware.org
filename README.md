# Rastakware GNU/Linux

Rastakware is an experimental GNU/Linux distribution project.

## Project status

The [bootstrap script](toolchain.sh) implements the LFS 13.1 (systemd)
cross-toolchain stage for `x86_64-rastakware-linux-gnu` without multilib. It
builds Binutils 2.47 and GCC 16.2.0, installs the Linux 7.1.8 API headers, and
builds glibc 2.44 and Libstdc++. The cross-toolchain and chapter 6 temporary
tools were built successfully under WSL, and the temporary chroot opened.
The final base system was built in the WSL chroot, where the final GCC and
G++ compiled and ran test programs. The system booted from its virtual disk
in QEMU and passed the console login, network, filesystem, shutdown, and
restart checks. The first public preview is available on [GitHub Releases](https://github.com/lalyre/rastakware.org/releases/tag/v0.1.0-alpha.1).

## Roadmap

The first release goal is a minimal x86-64 systemd image that boots to a
console in a virtual machine.

| Milestone | Work | Done when | Status |
| --- | --- | --- | --- |
| 1. Validate the cross-toolchain | Prepare a Linux build host, verify the sources, and run the [bootstrap](#building-the-cross-toolchain). | A real build completes and the cross-compilers link C and C++ programs against the target libraries. | Done |
| 2. Build the temporary system | [Cross-compile the base utilities and enter the target `chroot`](#building-the-temporary-system), then finish the temporary tools. | A shell opens in the `chroot` and can compile a test program. | Done |
| 3. Build the final base system | [Build the final base system](#building-the-final-base-system), including its libraries, compiler, shell, core utilities, and systemd. | The final filesystem can be rebuilt from an empty directory with the same source versions and patches. | Done |
| 4. Boot the system in a VM | [Build the QEMU kernel](#build-the-qemu-kernel), then [prepare and boot a virtual disk](#booting-the-system-in-a-vm). Check the final filesystem layout, configure the guest, and install GRUB. | The filesystem checks pass, the kernel mounts the root filesystem, systemd reaches the console, and login, networking, and reboot work. | Done |
| 5. Publish a preview | [Prepare and publish the preview](#publishing-a-preview) with a bootable image, checksum, startup instructions, and build manifest. | A reader can boot the image or rebuild it using the project documentation. | Done |

## Building the cross-toolchain

### Prepare the host

Use an x86-64 Linux host and run the
[LFS host requirements check](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter02/hostreqs.html).
On Ubuntu, including Ubuntu under WSL, install the build tools with:

```bash
sudo apt update
sudo apt install build-essential bison gawk m4 texinfo perl python3 patch xz-utils curl git
```

Use a regular user account for the build and a dedicated, writable sysroot on
a Linux filesystem.

### Clone the repository

Run these commands in the Linux build host's terminal.

```bash
cd "$HOME"
git clone https://github.com/lalyre/rastakware.org.git
```

If you already cloned Rastakware to `$HOME/rastakware.org`, continue to the
next section. The guide uses three sibling directories in your Linux home:

- `$HOME/rastakware.org` for the Git checkout and build scripts.
- `$HOME/rastakware-sources` for the downloaded archives and patches.
- `$HOME/rastakware` for the system being built.

### Download and verify the inputs

Fetch the seven archives and two patches used by `toolchain.sh`. The
downloader reads their URLs from `toolchain.csv` and `patches.csv`, reuses
valid files already on disk, and verifies them against the published
[LFS 13.1 checksums](https://www.linuxfromscratch.org/lfs/downloads/13.1-systemd/md5sums).
The archives include `linux-7.1.8.tar.xz`. The bootstrap installs its API
headers for glibc. The same archive is used later to [build the QEMU kernel](#build-the-qemu-kernel).

```bash
python3 "$HOME/rastakware.org/fetch-sources.py" bootstrap "$HOME/rastakware-sources"
```

### Run the build

Once all nine checksum checks report `OK`, enter the Git checkout and run the
bootstrap.

```bash
cd "$HOME/rastakware.org"
(
    set -o pipefail
    MAKEFLAGS=-j4 ./toolchain.sh "$HOME/rastakware" "$HOME/rastakware-sources" \
        2>&1 | tee "$HOME/rastakware-toolchain.log"
)
```

A successful run ends with `Cross-toolchain ready` after linking both test
programs. The compiled tools are under `$HOME/rastakware/tools/bin`. The script
prints and keeps the per-run build directory for troubleshooting. The
[original bootstrap and build notes](https://github.com/lalyre/rastakware.org/tree/5fe76ec81a0c5cca06411571d35bd176c53b8012)
are available in Git history.

## Building the temporary system

Start after the cross-toolchain build succeeds. These steps use the same
sysroot, `$HOME/rastakware`, and follow LFS 13.1 systemd chapters 6 and 7.
Work in a dedicated Linux build environment and complete the
[LFS host checks](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter02/hostreqs.html),
including the required shell and tool aliases.

1. **Stage the full source set.** Populate `$LFS/sources`, where the inputs
   will also be visible from inside the chroot. The downloader reads
   `toolchain.csv`, `system.csv`, and `patches.csv`, reuses verified files
   from the bootstrap cache, and verifies the LFS sources and the supplemental
   archive for `pax`.

   ```bash
   export LFS="$HOME/rastakware"
   python3 "$HOME/rastakware.org/fetch-sources.py" system \
       "$LFS/sources" "$HOME/rastakware-sources"
   ```

2. **Cross-compile the temporary tools.** In a dedicated Bash session on
   the host, as the same unprivileged user who built the toolchain, set
   the following environment.

   ```bash
   set +h
   umask 022
   export LFS="$HOME/rastakware"
   export LFS_TGT=x86_64-rastakware-linux-gnu
   export LC_ALL=POSIX
   export CONFIG_SITE="$LFS/usr/share/config.site"
   export PATH="$LFS/tools/bin:/usr/bin:/bin"
   export MAKEFLAGS=-j4
   cd "$LFS/sources"
   ```

   This block only sets shell variables and selects the source directory.
   Start with [Installing M4 in LFS §6.2.1](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter06/m4.html#:~:text=Installation%20of%20M4).
   In the same shell, extract M4 and enter its source directory.

   ```bash
   tar -xf m4-1.4.21.tar.xz
   cd m4-1.4.21
   ```

   From the `m4-1.4.21` directory, build and install M4 as your regular user.

   ```bash
   (
       set -e
       : "${LFS:?Set LFS first}" "${LFS_TGT:?Set LFS_TGT first}"
       mkdir -p "$LFS/usr/share"
       cat > "$LFS/usr/share/config.site" <<'EOF'
   ac_cv_func_posix_spawn_file_actions_addchdir=yes
   ac_cv_func_posix_spawn_file_actions_addfchdir=yes
   EOF

       ./configure --prefix=/usr --host="$LFS_TGT" \
           --build="$(sh build-aux/config.guess)"
       make
       make DESTDIR="$LFS" install
       test -x "$LFS/usr/bin/m4"
   )
   ```

   Once M4 is installed in `$LFS/usr/bin`, paste the helper below into the
   same Bash session. It extracts each package into a fresh directory under
   `$LFS/sources` and prints the path so you can inspect the build if it fails.
   Run the package blocks in order and wait for each one to finish. You can
   skip packages you already installed successfully. Define the helper again
   if you open a new Bash session, after setting the environment above.

   ```bash
   cd "$LFS/sources"
   unpack_temporary_source() {
       local archive=$1 work
       work=$(mktemp -d "${LFS:?Set LFS first}/sources/.temporary-build.XXXXXXXX") || return
       printf 'Building %s in %s\n' "$archive" "$work"
       tar -xf "$LFS/sources/$archive" -C "$work" || return
       cd "$work/${archive%.tar.*}"
   }
   ```

   **Ncurses 6.6**

   Build `tic` for the Linux host first, then build Ncurses for Rastakware.

   ```bash
   (
       set -e
       unpack_temporary_source ncurses-6.6.tar.gz

       mkdir build
       (
           cd build
           ../configure --prefix="$LFS/tools" AWK=gawk
           make -C include
           make -C progs tic
           install progs/tic "$LFS/tools/bin/"
       )

       ./configure --prefix=/usr --host="$LFS_TGT" --build="$(./config.guess)" \
           --mandir=/usr/share/man --with-manpage-format=normal --with-shared \
           --without-normal --with-cxx-shared --without-debug --without-ada \
           --disable-stripping AWK=gawk
       make
       make DESTDIR="$LFS" install
       ln -sfT libncursesw.so "$LFS/usr/lib/libncurses.so"
       sed -i 's/^#if.*XOPEN.*$/#if 1/' "$LFS/usr/include/curses.h"
   )
   ```

   **Bash 5.3**

   ```bash
   (
       set -e
       unpack_temporary_source bash-5.3.tar.gz
       ./configure --prefix=/usr --host="$LFS_TGT" --build="$(sh support/config.guess)" \
           --without-bash-malloc --docdir=/usr/share/doc/bash-5.3
       make
       make DESTDIR="$LFS" install
       ln -sfT bash "$LFS/bin/sh"
   )
   ```

   **Coreutils 9.11**

   ```bash
   (
       set -e
       unpack_temporary_source coreutils-9.11.tar.xz
       ./configure --prefix=/usr --host="$LFS_TGT" --build="$(build-aux/config.guess)" \
           --enable-install-program=hostname
       make
       make DESTDIR="$LFS" install
       mv "$LFS/usr/bin/chroot" "$LFS/usr/sbin/"
       mkdir -p "$LFS/usr/share/man/man8"
       mv "$LFS/usr/share/man/man1/chroot.1" "$LFS/usr/share/man/man8/chroot.8"
       sed -i 's/"1"/"8"/' "$LFS/usr/share/man/man8/chroot.8"
   )
   ```

   **Diffutils 3.12**

   ```bash
   (
       set -e
       unpack_temporary_source diffutils-3.12.tar.xz
       ./configure --prefix=/usr --host="$LFS_TGT" --build="$(build-aux/config.guess)" \
           gl_cv_func_strcasecmp_works=yes
       make
       make DESTDIR="$LFS" install
   )
   ```

   **File 5.48**

   Build a host copy of `file` to generate the magic database for the target.

   ```bash
   (
       set -e
       unpack_temporary_source file-5.48.tar.gz
       mkdir build
       (
           cd build
           ../configure --disable-bzlib --disable-libseccomp --disable-xzlib --disable-zlib
           make
       )
       ./configure --prefix=/usr --host="$LFS_TGT" --build="$(./config.guess)"
       make FILE_COMPILE="$PWD/build/src/file"
       make DESTDIR="$LFS" install
       rm -f -- "$LFS/usr/lib/libmagic.la"
   )
   ```

   **Findutils 4.11.0**

   ```bash
   (
       set -e
       unpack_temporary_source findutils-4.11.0.tar.xz
       ./configure --prefix=/usr --host="$LFS_TGT" --build="$(build-aux/config.guess)" \
           --localstatedir=/var/lib/locate
       make
       make DESTDIR="$LFS" install
   )
   ```

   **Gawk 5.4.1**

   ```bash
   (
       set -e
       unpack_temporary_source gawk-5.4.1.tar.xz
       sed -i 's/extras//' Makefile.in
       ./configure --prefix=/usr --host="$LFS_TGT" --build="$(build-aux/config.guess)"
       make
       make DESTDIR="$LFS" install
   )
   ```

   **Grep 3.12**

   ```bash
   (
       set -e
       unpack_temporary_source grep-3.12.tar.xz
       ./configure --prefix=/usr --host="$LFS_TGT" --build="$(build-aux/config.guess)"
       make
       make DESTDIR="$LFS" install
   )
   ```

   **Gzip 1.14**

   ```bash
   (
       set -e
       unpack_temporary_source gzip-1.14.tar.xz
       ./configure --prefix=/usr --host="$LFS_TGT"
       make
       make DESTDIR="$LFS" install
   )
   ```

   **Make 4.4.1**

   ```bash
   (
       set -e
       unpack_temporary_source make-4.4.1.tar.gz
       ./configure --prefix=/usr --host="$LFS_TGT" --build="$(build-aux/config.guess)"
       make
       make DESTDIR="$LFS" install
   )
   ```

   **Patch 2.8**

   ```bash
   (
       set -e
       unpack_temporary_source patch-2.8.tar.xz
       ./configure --prefix=/usr --host="$LFS_TGT" --build="$(build-aux/config.guess)"
       make
       make DESTDIR="$LFS" install
   )
   ```

   **Sed 4.10**

   ```bash
   (
       set -e
       unpack_temporary_source sed-4.10.tar.xz
       ./configure --prefix=/usr --host="$LFS_TGT" --build="$(build-aux/config.guess)"
       make
       make DESTDIR="$LFS" install
   )
   ```

   **Tar 1.35**

   ```bash
   (
       set -e
       unpack_temporary_source tar-1.35.tar.xz
       ./configure --prefix=/usr --host="$LFS_TGT" --build="$(build-aux/config.guess)"
       make
       make DESTDIR="$LFS" install
   )
   ```

   **Xz 5.8.3**

   ```bash
   (
       set -e
       unpack_temporary_source xz-5.8.3.tar.xz
       ./configure --prefix=/usr --host="$LFS_TGT" --build="$(build-aux/config.guess)" \
           --disable-static --docdir=/usr/share/doc/xz-5.8.3
       make
       make DESTDIR="$LFS" install
       rm -f -- "$LFS/usr/lib/liblzma.la"
   )
   ```

   **Binutils 2.47, pass 2**

   ```bash
   (
       set -e
       unpack_temporary_source binutils-2.47.tar.xz
       sed -i '6031s/$add_dir//' ltmain.sh
       mkdir build
       cd build
       ../configure --prefix=/usr --host="$LFS_TGT" --build="$(../config.guess)" \
           --disable-nls --enable-shared --enable-gprofng=no --disable-werror \
           --enable-64-bit-bfd --enable-new-dtags --enable-default-hash-style=gnu
       make
       make DESTDIR="$LFS" install
       rm -f -- "$LFS/usr/lib/"lib{bfd,ctf,ctf-nobfd,opcodes,sframe}.{a,la}
   )
   ```

   **GCC 16.2.0, pass 2**

   ```bash
   (
       set -e
       unpack_temporary_source gcc-16.2.0.tar.xz
       for dependency in gmp-6.3.0 mpfr-4.2.2 mpc-1.4.1; do
           tar -xf "$LFS/sources/$dependency.tar.xz"
           mv "$dependency" "${dependency%%-*}"
       done
       sed -i.orig '/m64=/s/lib64/lib/' gcc/config/i386/t-linux64

       mkdir build
       cd build
       unset CFLAGS CXXFLAGS CPPFLAGS LDFLAGS CFLAGS_FOR_TARGET CXXFLAGS_FOR_TARGET
       ../configure --prefix=/usr --build="$(../config.guess)" \
           --host="$LFS_TGT" --target="$LFS_TGT" --with-build-sysroot="$LFS" \
           --enable-default-pie --enable-default-ssp --disable-fixincludes \
           --disable-nls --disable-multilib --disable-libatomic --disable-libgomp \
           --disable-libquadmath --disable-libsanitizer --disable-libssp \
           --disable-libvtv --enable-languages=c,c++ \
           CXX_FOR_TARGET="$LFS_TGT-gcc -nostdinc++" \
           LDFLAGS_FOR_TARGET="-L$PWD/$LFS_TGT/libgcc" \
           target_configargs=gcc_cv_target_thread_file=posix
       make
       make DESTDIR="$LFS" install
       ln -sfT gcc "$LFS/usr/bin/cc"
       test -x "$LFS/usr/bin/gcc"
   )
   ```

   These commands follow [LFS 13.1 systemd, chapter 6](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter06/introduction.html).

3. **Enter the chroot.** After GCC pass 2 succeeds, paste this whole block
   into the Linux host terminal as the same user who built the temporary tools.
   It makes root the owner of the target root directory and transfers the
   temporary system files to root. It then mounts the virtual filesystems
   and opens a shell in the target. Existing mounts are reused
   if you run the block again. This follows [LFS §§7.2–7.4](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter07/changingowner.html).

   <a name="enter-the-chroot"></a>

   ```bash
   (
       set -e
       LFS=$(realpath -e -- "${LFS:-$HOME/rastakware}")
       if [[ $LFS -ef / || $LFS -ef "$HOME" || ! -r $LFS/sources/md5sums ||
             ! -x $LFS/usr/bin/gcc || ! -x $LFS/usr/bin/env || ! -x $LFS/bin/bash ]]; then
           printf 'Set LFS to the dedicated Rastakware sysroot after completing chapter 6.\n' >&2
           exit 1
       fi

       sudo chown -h root:root -- "$LFS"
       sudo chown -hR --from="$(id -u)" root:root -- "$LFS"/{usr,var,etc,lib64}
       if [[ -d $LFS/tools ]]; then
           sudo chown -hR --from="$(id -u)" root:root -- "$LFS/tools"
       fi
       sudo mkdir -p -- "$LFS"/{dev,proc,sys,run}

       mountpoint -q "$LFS/dev"     || sudo mount --bind /dev "$LFS/dev"
       mountpoint -q "$LFS/dev/pts" || sudo mount -t devpts -o gid=5,mode=0620 devpts "$LFS/dev/pts"
       mountpoint -q "$LFS/proc"    || sudo mount -t proc proc "$LFS/proc"
       mountpoint -q "$LFS/sys"     || sudo mount -t sysfs sysfs "$LFS/sys"
       mountpoint -q "$LFS/run"     || sudo mount -t tmpfs tmpfs "$LFS/run"

       if [[ -L $LFS/dev/shm ]]; then
           shm_dir=$(realpath -m -- /dev/shm)
           case $shm_dir in
               /run/*) sudo install -d -m 1777 -- "$LFS$shm_dir" ;;
               *) printf 'Unexpected /dev/shm target: %s\n' "$shm_dir" >&2; exit 1 ;;
           esac
       elif ! mountpoint -q "$LFS/dev/shm"; then
           sudo mount -t tmpfs -o nosuid,nodev tmpfs "$LFS/dev/shm"
       fi

       sudo chroot "$LFS" /usr/bin/env -i \
           PATH=/usr/bin:/usr/sbin HOME=/root TERM="${TERM:-dumb}" \
           PS1='(rastakware chroot) \u:\w\$ ' \
           MAKEFLAGS=-j4 TESTSUITEFLAGS=-j4 /bin/bash --login
   )
   ```

4. **Finish and save the temporary system.** Run the following blocks in
   order at the `(rastakware chroot)` prompt. The first block creates the
   accounts and opens a new shell, so `I have no name!` changes to `root`.
   These steps follow [LFS 13.1 systemd, chapter 7](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter07/creatingdirs.html).

   **Directories and essential files**

   ```bash
   (
       set -e
       test -r /sources/md5sums
       test "$(gcc -dumpmachine)" = x86_64-rastakware-linux-gnu

       mkdir -p /{boot,home,mnt,opt,srv} /etc/{opt,sysconfig} /lib/firmware
       mkdir -p /media/{floppy,cdrom} /usr/lib/locale /usr/{,local/}{include,src}
       mkdir -p /usr/local/{bin,lib,sbin}
       mkdir -p /usr/{,local/}share/{color,dict,doc,info,locale,man,misc,terminfo,zoneinfo}
       mkdir -p /usr/{,local/}share/man/man{1..8}
       mkdir -p /var/{cache,local,log,mail,opt,spool} /var/lib/{color,misc,locate}
       install -d -m 0750 /root
       install -d -m 1777 /tmp /var/tmp
       ln -sfT /run /var/run
       ln -sfT /run/lock /var/lock
       ln -sfT /proc/self/mounts /etc/mtab

       if [[ ! -e /etc/hosts ]]; then
           printf '127.0.0.1 localhost %s\n::1 localhost\n' "$(hostname)" > /etc/hosts
       fi

       if [[ ! -e /etc/passwd ]]; then
           cat > /etc/passwd <<'EOF'
   root:x:0:0:root:/root:/bin/bash
   bin:x:1:1:bin:/dev/null:/usr/bin/false
   daemon:x:6:6:Daemon User:/dev/null:/usr/bin/false
   messagebus:x:18:18:D-Bus Message Daemon User:/run/dbus:/usr/bin/false
   systemd-journal-gateway:x:73:73:systemd Journal Gateway:/:/usr/bin/false
   systemd-journal-remote:x:74:74:systemd Journal Remote:/:/usr/bin/false
   systemd-journal-upload:x:75:75:systemd Journal Upload:/:/usr/bin/false
   systemd-network:x:76:76:systemd Network Management:/:/usr/bin/false
   systemd-resolve:x:77:77:systemd Resolver:/:/usr/bin/false
   systemd-timesync:x:78:78:systemd Time Synchronization:/:/usr/bin/false
   systemd-coredump:x:79:79:systemd Core Dumper:/:/usr/bin/false
   uuidd:x:80:80:UUID Generation Daemon User:/dev/null:/usr/bin/false
   systemd-oom:x:81:81:systemd Out Of Memory Daemon:/:/usr/bin/false
   tester:x:101:101::/home/tester:/bin/bash
   nobody:x:65534:65534:Unprivileged User:/dev/null:/usr/bin/false
   EOF
       fi

       if [[ ! -e /etc/group ]]; then
           cat > /etc/group <<'EOF'
   root:x:0:
   bin:x:1:daemon
   sys:x:2:
   kmem:x:3:
   tape:x:4:
   tty:x:5:
   daemon:x:6:
   floppy:x:7:
   disk:x:8:
   lp:x:9:
   dialout:x:10:
   audio:x:11:
   video:x:12:
   utmp:x:13:
   clock:x:14:
   cdrom:x:15:
   adm:x:16:
   messagebus:x:18:
   systemd-journal:x:23:
   input:x:24:
   mail:x:34:
   kvm:x:61:
   systemd-journal-gateway:x:73:
   systemd-journal-remote:x:74:
   systemd-journal-upload:x:75:
   systemd-network:x:76:
   systemd-resolve:x:77:
   systemd-timesync:x:78:
   systemd-coredump:x:79:
   uuidd:x:80:
   systemd-oom:x:81:
   wheel:x:97:
   tester:x:101:
   users:x:999:
   nogroup:x:65534:
   EOF
       fi

       install -d -o tester /home/tester
       touch /var/log/{btmp,lastlog,faillog,wtmp}
       chgrp utmp /var/log/lastlog
       chmod 664 /var/log/lastlog
       chmod 600 /var/log/btmp
   )
   if [[ $? -eq 0 ]]; then
       exec /bin/bash --login
   fi
   ```

   **Package setup**

   Paste this helper once in the new shell. It verifies the chroot and
   extracts each archive into its own working directory.

   ```bash
   unpack_chroot_source() {
       local archive=$1 work
       if [[ ! -r /sources/md5sums || $(gcc -dumpmachine) != x86_64-rastakware-linux-gnu ]]; then
           printf 'Run this from the Rastakware chroot.\n' >&2
           return 1
       fi
       work=$(mktemp -d /sources/.temporary-build.XXXXXXXX) || return
       printf 'Building %s in %s\n' "$archive" "$work"
       tar -xf "/sources/$archive" -C "$work" || return
       cd "$work/${archive%.tar.*}"
   }
   ```

   **Gettext 1.0**

   ```bash
   (
       set -e
       unpack_chroot_source gettext-1.0.tar.xz
       ./configure --disable-shared
       make
       install -m 0755 gettext-tools/src/{msgfmt,msgmerge,xgettext} /usr/bin/
   )
   ```

   **Bison 3.8.2**

   ```bash
   (
       set -e
       unpack_chroot_source bison-3.8.2.tar.xz
       ./configure --prefix=/usr --docdir=/usr/share/doc/bison-3.8.2
       make
       make install
   )
   ```

   **Perl 5.44.0**

   ```bash
   (
       set -e
       unpack_chroot_source perl-5.44.0.tar.xz
       perl_lib=/usr/lib/perl5/5.44
       sh Configure -des -D prefix=/usr -D vendorprefix=/usr -D useshrplib \
           -D privlib="$perl_lib/core_perl" -D archlib="$perl_lib/core_perl" \
           -D sitelib="$perl_lib/site_perl" -D sitearch="$perl_lib/site_perl" \
           -D vendorlib="$perl_lib/vendor_perl" -D vendorarch="$perl_lib/vendor_perl"
       make
       make install
   )
   ```

   **Zlib 1.3.2 and mpdecimal 4.0.1**

   ```bash
   (
       set -e
       unpack_chroot_source zlib-1.3.2.tar.gz
       ./configure --prefix=/usr
       make
       make install
       rm -f /usr/lib/libz.a

       unpack_chroot_source mpdecimal-4.0.1.tar.gz
       ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/mpdecimal-4.0.1
       make
       make install
   )
   ```

   **Python 3.14.7**

   The temporary build can finish with optional modules such as `_ssl`
   missing. The final package build provides them.

   ```bash
   (
       set -e
       unpack_chroot_source Python-3.14.7.tar.xz
       ./configure --prefix=/usr --enable-shared --without-ensurepip --without-static-libpython
       make
       make install
   )
   ```

   **Texinfo 7.3**

   ```bash
   (
       set -e
       unpack_chroot_source texinfo-7.3.tar.xz
       ./configure --prefix=/usr
       make
       make install
   )
   ```

   **Util-linux 2.42.2**

   ```bash
   (
       set -e
       unpack_chroot_source util-linux-2.42.2.tar.xz
       mkdir -p /var/lib/hwclock
       ./configure --libdir=/usr/lib --runstatedir=/run \
           --disable-chfn-chsh --disable-login --disable-nologin --disable-su \
           --disable-setpriv --disable-runuser --disable-pylibmount \
           --disable-static --disable-liblastlog2 --without-python \
           --docdir=/usr/share/doc/util-linux-2.42.2 ADJTIME_PATH=/var/lib/hwclock/adjtime
       make
       make install
   )
   ```

   **Check and clean the temporary system**

   Run this inside the chroot after all eight packages finish. It verifies
   that GCC can compile and run a native program, then removes the cross-toolchain
   and temporary documentation. The command keeps the source archives.

   ```bash
   (
       set -e
       test -r /sources/md5sums
       test "$(gcc -dumpmachine)" = x86_64-rastakware-linux-gnu
       probe=$(mktemp -d /tmp/rastakware-gcc.XXXXXXXX)
       printf 'int main(void) { return 0; }\n' > "$probe/main.c"
       gcc "$probe/main.c" -o "$probe/main"
       "$probe/main"
       rm -f "$probe/main" "$probe/main.c"
       rmdir "$probe"

       rm -rf /usr/share/{info,man,doc}/*
       find /usr/lib -name '*.la' -delete
       if [[ -d /usr/libexec ]]; then
           find /usr/libexec -name '*.la' -delete
       fi
       rm -rf /tools
       printf 'Temporary system ready.\n'
   )
   ```

   **Save a backup before chapter 8**

   Type `exit` to leave the chroot. Run the next block in the Linux host shell.
   It saves the system and source archives, leaving the compilation
   work directories out of the backup.

   ```bash
   (
       set -e
       LFS=$(realpath -e -- "${LFS:-$HOME/rastakware}")
       test ! "$LFS" -ef /
       test ! "$LFS" -ef "$HOME"
       test -r "$LFS/sources/md5sums"
       test -x "$LFS/usr/bin/gcc"
       cd "$HOME"

       for directory in dev/shm dev/pts sys proc run dev; do
           if mountpoint -q "$LFS/$directory"; then
               sudo umount -- "$LFS/$directory"
           fi
       done

       backup=$(mktemp --suffix=.tar.xz "$HOME/rastakware-temporary.XXXXXXXX")
       sudo tar --one-file-system \
           --exclude='./.toolchain-build.*' --exclude='./sources/.temporary-build.*' \
           -C "$LFS" -cJpf - . > "$backup"
       printf 'Temporary system backup: %s\n' "$backup"
   )
   ```

   After the backup finishes, copy and run the [Enter the chroot](#enter-the-chroot)
   block again before starting chapter 8.

## Building the final base system

Run the following blocks **as root inside the Rastakware chroot**, in order.
If you exited after the backup, run [Enter the chroot](#enter-the-chroot)
first. Start with **Build setup**, then copy one package block at a time.

Tests that exit with an error pause the build. Read the failure above the
prompt and compare it with the package recipe before deciding whether to
continue. Keep the chapter 7 backup for retries.

### Build setup

```bash
unpack_final_source() {
    local archive=$1 directory=$2 work
    if [[ $EUID -ne 0 || ! -r /sources/md5sums || ! -x /usr/bin/gcc ]]; then
        printf 'Run this from the Rastakware chroot.\n' >&2
        return 1
    fi
    work=$(mktemp -d /sources/.temporary-build.XXXXXXXX) || return
    chmod 0755 "$work" || return
    printf 'Building %s in %s\n' "$archive" "$work"
    tar -xf "/sources/$archive" -C "$work" || return
    cd "$work/$directory"
}

run_final_test() {
    local status answer
    if "$@"; then
        return 0
    else
        status=$?
    fi
    printf 'Test command failed (status %s). Review the test output.\n' "$status" > /dev/tty
    printf 'Continue installing this package? [y/N] ' > /dev/tty
    read -r answer < /dev/tty || return "$status"
    if [[ $answer != y && $answer != Y ]]; then
        return "$status"
    fi
}

export -f unpack_final_source run_final_test
```

### Man-pages-6.18

```bash
(
    set -e
    unpack_final_source man-pages-6.18.tar.xz man-pages-6.18

    rm -v man3/crypt*

    make -R GIT=false prefix=/usr install
)
```

### Iana-Etc-20260805

```bash
(
    set -e
    unpack_final_source iana-etc-20260805.tar.gz iana-etc-20260805

    cp -v services protocols /etc
)
```

### Glibc-2.44

The test suite can take a while. For a failed run, use the test list for this version to identify known failures. This image uses UTC initially.

```bash
(
    set -e
    unpack_final_source glibc-2.44.tar.xz glibc-2.44

    patch -Np1 -i /sources/glibc-fhs-1.patch

    patch -Np1 -i /sources/glibc-2.44-upstream_fixes-1.patch

    mkdir -v build
    cd       build

    ../configure --prefix=/usr                   \
                 --disable-werror                \
                 --disable-nscd                  \
                 libc_cv_slibdir=/usr/lib        \
                 --enable-stack-protector=strong \
                 --enable-kernel=5.10

    make

    run_final_test make check

    touch /etc/ld.so.conf

    sed '/test-installation/s@$(PERL)@echo not running@' -i ../Makefile

    make install

    sed '/RTLDLIST=/s@/usr@@g' -i /usr/bin/ldd

    localedef -i C -f UTF-8 C.UTF-8
    localedef -i cs_CZ -f UTF-8 cs_CZ.UTF-8
    localedef -i de_DE -f ISO-8859-1 de_DE
    localedef -i de_DE@euro -f ISO-8859-15 de_DE@euro
    localedef -i de_DE -f UTF-8 de_DE.UTF-8
    localedef -i el_GR -f ISO-8859-7 el_GR
    localedef -i en_GB -f ISO-8859-1 en_GB
    localedef -i en_GB -f UTF-8 en_GB.UTF-8
    localedef -i en_HK -f ISO-8859-1 en_HK
    localedef -i en_PH -f ISO-8859-1 en_PH
    localedef -i en_US -f ISO-8859-1 en_US
    localedef -i en_US -f UTF-8 en_US.UTF-8
    localedef -i es_ES -f ISO-8859-15 es_ES@euro
    localedef -i es_MX -f ISO-8859-1 es_MX
    localedef -i fa_IR -f UTF-8 fa_IR
    localedef -i fr_FR -f ISO-8859-1 fr_FR
    localedef -i fr_FR@euro -f ISO-8859-15 fr_FR@euro
    localedef -i fr_FR -f UTF-8 fr_FR.UTF-8
    localedef -i is_IS -f ISO-8859-1 is_IS
    localedef -i is_IS -f UTF-8 is_IS.UTF-8
    localedef -i it_IT -f ISO-8859-1 it_IT
    localedef -i it_IT -f ISO-8859-15 it_IT@euro
    localedef -i it_IT -f UTF-8 it_IT.UTF-8
    localedef -i ja_JP -f EUC-JP ja_JP
    localedef -i ja_JP -f UTF-8 ja_JP.UTF-8
    localedef -i nl_NL@euro -f ISO-8859-15 nl_NL@euro
    localedef -i ru_RU -f KOI8-R ru_RU.KOI8-R
    localedef -i ru_RU -f UTF-8 ru_RU.UTF-8
    localedef -i se_NO -f UTF-8 se_NO.UTF-8
    localedef -i ta_IN -f UTF-8 ta_IN.UTF-8
    localedef -i tr_TR -f UTF-8 tr_TR.UTF-8
    localedef -i zh_CN -f GB18030 zh_CN.GB18030
    localedef -i zh_HK -f BIG5-HKSCS zh_HK.BIG5-HKSCS
    localedef -i zh_TW -f UTF-8 zh_TW.UTF-8

    cat > /etc/nsswitch.conf << "EOF"
# Begin /etc/nsswitch.conf

passwd: files systemd
group: files systemd
shadow: files systemd

hosts: mymachines resolve [!UNAVAIL=return] files myhostname dns
networks: files

protocols: files
services: files
ethers: files
rpc: files

# End /etc/nsswitch.conf
EOF

    tar -xf /sources/tzdata2026c.tar.gz

    ZONEINFO=/usr/share/zoneinfo
    mkdir -pv $ZONEINFO/{posix,right}

    for tz in etcetera southamerica northamerica europe africa antarctica  \
              asia australasia backward; do
        zic -L /dev/null   -d $ZONEINFO       ${tz}
        zic -L /dev/null   -d $ZONEINFO/posix ${tz}
        zic -L leapseconds -d $ZONEINFO/right ${tz}
    done

    cp -v zone.tab zone1970.tab iso3166.tab $ZONEINFO
    zic -d $ZONEINFO -p Etc/UTC
    unset ZONEINFO tz
    ln -sfT /usr/share/zoneinfo/Etc/UTC /etc/localtime

    cat > /etc/ld.so.conf << "EOF"
# Begin /etc/ld.so.conf
/usr/local/lib
/opt/lib

EOF

    cat >> /etc/ld.so.conf << "EOF"
# Add an include directory
include /etc/ld.so.conf.d/*.conf

EOF
    mkdir -pv /etc/ld.so.conf.d
)
```

### Zlib-1.3.2

```bash
(
    set -e
    unpack_final_source zlib-1.3.2.tar.gz zlib-1.3.2

    ./configure --prefix=/usr

    make

    run_final_test make check

    make install

    rm -fv /usr/lib/libz.a
)
```

### Bzip2-1.0.8

```bash
(
    set -e
    unpack_final_source bzip2-1.0.8.tar.gz bzip2-1.0.8

    patch -Np1 -i /sources/bzip2-1.0.8-install_docs-1.patch

    sed -i 's@\(ln -s -f \)$(PREFIX)/bin/@\1@' Makefile

    sed -i "s@(PREFIX)/man@(PREFIX)/share/man@g" Makefile

    make -f Makefile-libbz2_so
    make clean

    make

    make PREFIX=/usr install

    cp -av libbz2.so.* /usr/lib
    ln -sfv libbz2.so.1.0.8 /usr/lib/libbz2.so

    ln -sfv libbz2.so.1.0.8 /usr/lib/libbz2.so.1

    cp -v bzip2-shared /usr/bin/bzip2
    for i in /usr/bin/{bzcat,bunzip2}; do
      ln -sfv bzip2 $i
    done

    rm -fv /usr/lib/libbz2.a
)
```

### Xz-5.8.3

```bash
(
    set -e
    unpack_final_source xz-5.8.3.tar.xz xz-5.8.3

    ./configure --prefix=/usr    \
                --disable-static \
                --docdir=/usr/share/doc/xz-5.8.3

    make

    run_final_test make check

    make install
)
```

### Lz4-1.10.0

```bash
(
    set -e
    unpack_final_source lz4-1.10.0.tar.gz lz4-1.10.0

    make BUILD_STATIC=no PREFIX=/usr

    run_final_test make -j1 check

    make BUILD_STATIC=no PREFIX=/usr install
)
```

### Zstd-1.5.7

```bash
(
    set -e
    unpack_final_source zstd-1.5.7.tar.gz zstd-1.5.7

    make prefix=/usr

    run_final_test make check

    make prefix=/usr install

    rm -v /usr/lib/libzstd.a
)
```

### File-5.48

```bash
(
    set -e
    unpack_final_source file-5.48.tar.gz file-5.48

    ./configure --prefix=/usr

    make

    run_final_test make check

    make install
)
```

### Readline-8.3

```bash
(
    set -e
    unpack_final_source readline-8.3.tar.gz readline-8.3

    sed -i '/MV.*old/d' Makefile.in
    sed -i '/{OLDSUFF}/c:' support/shlib-install

    sed -i 's/-Wl,-rpath,[^ ]*//' support/shobj-conf

    sed -e '270a\
         else\
           chars_avail = 1;'      \
        -e '288i\   result = -1;' \
        -i.orig input.c

    ./configure --prefix=/usr    \
                --disable-static \
                --with-curses    \
                --docdir=/usr/share/doc/readline-8.3

    make SHLIB_LIBS="-lncursesw"

    make install
)
```

### Pcre2-10.47

```bash
(
    set -e
    unpack_final_source pcre2-10.47.tar.bz2 pcre2-10.47

    ./configure --prefix=/usr                       \
                --docdir=/usr/share/doc/pcre2-10.47 \
                --enable-unicode                    \
                --enable-jit                        \
                --enable-pcre2-16                   \
                --enable-pcre2-32                   \
                --enable-pcre2grep-libz             \
                --enable-pcre2grep-libbz2           \
                --enable-pcre2test-libreadline      \
                --disable-static

    make

    run_final_test make check

    make install
)
```

### M4-1.4.21

```bash
(
    set -e
    unpack_final_source m4-1.4.21.tar.xz m4-1.4.21

    ./configure --prefix=/usr

    make

    run_final_test make check

    make install
)
```

### Bc-7.0.3

```bash
(
    set -e
    unpack_final_source bc-7.0.3.tar.xz bc-7.0.3

    CC='gcc -std=c99' ./configure --prefix=/usr -G -O3 -r

    make

    run_final_test make test

    make install
)
```

### Flex-2.6.4

```bash
(
    set -e
    unpack_final_source flex-2.6.4.tar.gz flex-2.6.4

    ./configure --prefix=/usr    \
                --disable-static \
                --docdir=/usr/share/doc/flex-2.6.4

    make

    run_final_test make check

    make install

    ln -sv flex   /usr/bin/lex
    ln -sv flex.1 /usr/share/man/man1/lex.1
)
```

### Tcl-8.6.18

```bash
(
    set -e
    unpack_final_source tcl8.6.18-src.tar.gz tcl8.6.18

    SRCDIR=$(pwd)
    cd unix
    ./configure --prefix=/usr           \
                --mandir=/usr/share/man \
                --disable-rpath

    make

    sed -e "s|$SRCDIR/unix|/usr/lib|" \
        -e "s|$SRCDIR|/usr/include|"  \
        -i tclConfig.sh

    sed -e "s|$SRCDIR/unix/pkgs/tdbc1.1.13|/usr/lib/tdbc1.1.13|" \
        -e "s|$SRCDIR/pkgs/tdbc1.1.13/generic|/usr/include|"     \
        -e "s|$SRCDIR/pkgs/tdbc1.1.13/library|/usr/lib/tcl8.6|"  \
        -e "s|$SRCDIR/pkgs/tdbc1.1.13|/usr/include|"             \
        -i pkgs/tdbc1.1.13/tdbcConfig.sh

    sed -e "s|$SRCDIR/unix/pkgs/itcl4.3.7|/usr/lib/itcl4.3.7|" \
        -e "s|$SRCDIR/pkgs/itcl4.3.7/generic|/usr/include|"    \
        -e "s|$SRCDIR/pkgs/itcl4.3.7|/usr/include|"            \
        -i pkgs/itcl4.3.7/itclConfig.sh

    unset SRCDIR

    run_final_test env LC_ALL=C.UTF-8 make test

    make install
    chmod 644 /usr/lib/libtclstub8.6.a

    chmod -v u+w /usr/lib/libtcl8.6.so

    make install-private-headers

    ln -sfv tclsh8.6 /usr/bin/tclsh

    mv -v /usr/share/man/man3/{Thread,Tcl_Thread}.3
)
```

### Expect-5.45.4

```bash
(
    set -e
    unpack_final_source expect5.45.4.tar.gz expect5.45.4

    python3 -c 'from pty import spawn; spawn(["echo", "ok"])'

    patch -Np1 -i /sources/expect-5.45.4-gcc15-1.patch

    ./configure --prefix=/usr           \
                --with-tcl=/usr/lib     \
                --enable-shared         \
                --disable-rpath         \
                --mandir=/usr/share/man \
                --with-tclinclude=/usr/include

    make

    run_final_test make test

    make install
    ln -svf expect5.45.4/libexpect5.45.4.so /usr/lib
)
```

### DejaGNU-1.6.3

```bash
(
    set -e
    unpack_final_source dejagnu-1.6.3.tar.gz dejagnu-1.6.3

    mkdir -v build
    cd       build

    ../configure --prefix=/usr
    makeinfo --html --no-split -o doc/dejagnu.html ../doc/dejagnu.texi
    makeinfo --plaintext       -o doc/dejagnu.txt  ../doc/dejagnu.texi

    run_final_test make check

    make install
    install -v -dm755  /usr/share/doc/dejagnu-1.6.3
    install -v -m644   doc/dejagnu.{html,txt} /usr/share/doc/dejagnu-1.6.3
)
```

### Ninja-1.13.2

```bash
(
    set -e
    unpack_final_source ninja-1.13.2.tar.gz ninja-1.13.2

    python3 configure.py --bootstrap --verbose

    install -vm755 ninja /usr/bin/
    install -vDm644 misc/bash-completion /usr/share/bash-completion/completions/ninja
    install -vDm644 misc/zsh-completion  /usr/share/zsh/site-functions/_ninja
)
```

### Pkgconf-3.0.5

```bash
(
    set -e
    unpack_final_source pkgconf-3.0.5.tar.xz pkgconf-3.0.5

    tar -xf /sources/meson-1.12.0.tar.gz

    mkdir build
    cd    build

    python3 ../meson-1.12.0/meson.py setup --prefix=/usr --buildtype=release ..

    ninja

    run_final_test ninja test

    ninja install
    mv /usr/share/doc/pkgconf{,-3.0.5}

    ln -sv pkgconf   /usr/bin/pkg-config
    ln -sv pkgconf.1 /usr/share/man/man1/pkg-config.1
)
```

### Binutils-2.47

```bash
(
    set -e
    unpack_final_source binutils-2.47.tar.xz binutils-2.47

    mkdir -v build
    cd       build

    ../configure --prefix=/usr       \
                 --sysconfdir=/etc   \
                 --enable-ld=default \
                 --enable-plugins    \
                 --enable-shared     \
                 --disable-werror    \
                 --enable-64-bit-bfd \
                 --enable-new-dtags  \
                 --with-system-zlib  \
                 --with-lib-path=/usr/lib \
                 --enable-default-hash-style=gnu

    make tooldir=/usr

    run_final_test make -k check

    find . -name '*.log' -exec grep -H '^FAIL:' {} + || true

    make tooldir=/usr install

    rm -rfv /usr/lib/lib{bfd,ctf,ctf-nobfd,gprofng,opcodes,sframe}.a \
            /usr/share/doc/gprofng/
)
```

### GMP-6.3.0

```bash
(
    set -e
    unpack_final_source gmp-6.3.0.tar.xz gmp-6.3.0

    sed -i '/long long t1;/,+1s/()/(...)/' configure

    ./configure --prefix=/usr    \
                --enable-cxx     \
                --disable-static \
                --docdir=/usr/share/doc/gmp-6.3.0

    make
    make html

    run_final_test make check

    cat $(find -name '*.log') | grep -c ^PASS

    make install
    make install-html
)
```

### MPFR-4.2.2

```bash
(
    set -e
    unpack_final_source mpfr-4.2.2.tar.xz mpfr-4.2.2

    ./configure --prefix=/usr        \
                --disable-static     \
                --enable-thread-safe \
                --docdir=/usr/share/doc/mpfr-4.2.2

    make
    make html

    run_final_test make check

    make install
    make install-html
)
```

### MPC-1.4.1

```bash
(
    set -e
    unpack_final_source mpc-1.4.1.tar.xz mpc-1.4.1

    ./configure --prefix=/usr    \
                --disable-static \
                --docdir=/usr/share/doc/mpc-1.4.1

    make
    make html

    run_final_test make check

    make install
    make install-html
)
```

### Attr-2.6.0

```bash
(
    set -e
    unpack_final_source attr-2.6.0.tar.gz attr-2.6.0

    ./configure --prefix=/usr     \
                --disable-static  \
                --sysconfdir=/etc \
                --docdir=/usr/share/doc/attr-2.6.0

    make

    run_final_test make check

    make install
)
```

### Acl-2.4.0

```bash
(
    set -e
    unpack_final_source acl-2.4.0.tar.xz acl-2.4.0

    ./configure --prefix=/usr    \
                --disable-static \
                --docdir=/usr/share/doc/acl-2.4.0

    make

    run_final_test make check

    make install
)
```

### Libcap-2.78

```bash
(
    set -e
    unpack_final_source libcap-2.78.tar.xz libcap-2.78

    sed -i '/install -m.*STA/d' libcap/Makefile

    make prefix=/usr lib=lib

    run_final_test make test

    make prefix=/usr lib=lib install
)
```

### Libxcrypt-4.5.2

```bash
(
    set -e
    unpack_final_source libxcrypt-4.5.2.tar.xz libxcrypt-4.5.2

    sed -i '/strchr/s/const//' lib/crypt-{sm3,gost}-yescrypt.c

    ./configure --prefix=/usr                \
                --enable-hashes=strong,glibc \
                --enable-obsolete-api=no     \
                --disable-static             \
                --disable-failure-tokens

    make

    run_final_test make check

    make install
)
```

### Shadow-4.20.2

After this block completes, run the separate password command below.

```bash
(
    set -e
    unpack_final_source shadow-4.20.2.tar.xz shadow-4.20.2

    find man -name Makefile.in -exec sed -i 's/getspnam\.3 / /' {} \;
    find man -name Makefile.in -exec sed -i 's/passwd\.5 / /'   {} \;

    sed -e 's:#ENCRYPT_METHOD SHA512:ENCRYPT_METHOD YESCRYPT:' \
        -e 's:/var/spool/mail:/var/mail:'                      \
        -e '/PATH=/{s@/sbin:@@;s@/bin:@@}'                     \
        -i etc/login.defs

    touch /usr/bin/passwd
    ./configure --sysconfdir=/etc   \
                --disable-static    \
                --with-{b,yes}crypt \
                --without-libbsd    \
                --disable-logind    \
                --with-group-name-max-length=32

    make

    make exec_prefix=/usr install
    make -C man install-man

    pwconv

    grpconv

    mkdir -p /etc/default
    useradd -D --gid 999

    sed -i '/MAIL/s/yes/no/' /etc/default/useradd

    touch /etc/sub{u,g}id
)
```

```bash
passwd root
```

### Gawk-5.4.1

```bash
(
    set -e
    unpack_final_source gawk-5.4.1.tar.xz gawk-5.4.1

    sed -i 's/extras//' Makefile.in

    ./configure --prefix=/usr

    make

    chown -R tester .
    run_final_test su tester -c "PATH=$PATH make check"

    rm -f /usr/bin/gawk-5.4.1
    make install

    ln -sv gawk.1 /usr/share/man/man1/awk.1
)
```

### GCC-16.2.0

The GCC test suite can take a long time. The block prints the test summary before installing GCC.
Installation runs with one job and keeps the temporary compiler's components
available in case `make install` recompiles a file while replacing `g++`.

```bash
(
    set -e
    unpack_final_source gcc-16.2.0.tar.xz gcc-16.2.0

    case $(uname -m) in
      x86_64)
        sed -e '/m64=/s/lib64/lib/' \
            -i.orig gcc/config/i386/t-linux64
      ;;
    esac

    mkdir -v build
    cd       build

    ../configure --prefix=/usr            \
                 LD=ld                    \
                 --enable-languages=c,c++ \
                 --enable-default-pie     \
                 --enable-default-ssp     \
                 --enable-host-pie        \
                 --enable-targets=all     \
                 --disable-multilib       \
                 --disable-bootstrap      \
                 --disable-fixincludes    \
                 --with-system-zlib

    make

    ulimit -s -H unlimited

    chown -R tester .
    gcc_test_status=0
    su tester -c "PATH=$PATH make -k check" || gcc_test_status=$?

    ../contrib/test_summary -t
    if (( gcc_test_status != 0 )); then
        run_final_test bash -c 'exit "$1"' gcc-test "$gcc_test_status"
    fi

    temporary_cc1plus=$(g++ -print-prog-name=cc1plus)
    if [[ $temporary_cc1plus != /* || ! -x $temporary_cc1plus ]]; then
        printf 'Cannot find the temporary C++ compiler component cc1plus.\n' >&2
        exit 1
    fi
    COMPILER_PATH="${temporary_cc1plus%/*}" make -j1 install

    gcc_include=$(gcc -print-file-name=include)
    chown -R root:root "$gcc_include"
    if [[ -d ${gcc_include}-fixed ]]; then
        chown -R root:root "${gcc_include}-fixed"
    fi

    ln -svr /usr/bin/cpp /usr/lib

    ln -sv gcc.1 /usr/share/man/man1/cc.1

    ln -sfvr $(gcc -print-prog-name=liblto_plugin.so) /usr/lib/bfd-plugins/

    echo 'int main(){}' | cc -x c - -v -Wl,--verbose &> dummy.log
    readelf -l a.out | grep ': /lib'

    grep -E -o '/usr/lib.*/S?crt[1in].*succeeded' dummy.log

    grep -B4 '^ /usr/include' dummy.log || true

    grep 'SEARCH.*/usr/lib' dummy.log |sed 's|; |\n|g' || true

    grep "/lib.*/libc.so.6 " dummy.log || true

    grep found dummy.log || true

    rm -v a.out dummy.log

    mkdir -pv /usr/share/gdb/auto-load/usr/lib
    mv -v /usr/lib/*gdb.py /usr/share/gdb/auto-load/usr/lib
)
```

### Ncurses-6.6

```bash
(
    set -e
    unpack_final_source ncurses-6.6.tar.gz ncurses-6.6

    ./configure --prefix=/usr           \
                --mandir=/usr/share/man \
                --with-shared           \
                --without-debug         \
                --without-normal        \
                --with-cxx-shared       \
                --enable-pc-files       \
                --with-pkg-config-libdir=/usr/lib/pkgconfig

    make

    make DESTDIR=$PWD/dest install
    sed -e 's/^#if.*XOPEN.*$/#if 1/' \
        -i dest/usr/include/curses.h
    cp --remove-destination -av dest/* /

    for lib in ncurses form panel menu ; do
        ln -sfv lib${lib}w.so /usr/lib/lib${lib}.so
        ln -sfv ${lib}w.pc    /usr/lib/pkgconfig/${lib}.pc
    done

    ln -sfv libncursesw.so /usr/lib/libcurses.so
)
```

### Sed-4.10

```bash
(
    set -e
    unpack_final_source sed-4.10.tar.xz sed-4.10

    ./configure --prefix=/usr

    make
    make html

    chown -R tester .
    run_final_test su tester -c "PATH=$PATH make check"

    make install
    install -vDm644 doc/sed.html -t /usr/share/doc/sed-4.10
)
```

### Psmisc-23.7

```bash
(
    set -e
    unpack_final_source psmisc-23.7.tar.xz psmisc-23.7

    ./configure --prefix=/usr

    make

    run_final_test make check

    make install
)
```

### Gettext-1.0

```bash
(
    set -e
    unpack_final_source gettext-1.0.tar.xz gettext-1.0

    ./configure --prefix=/usr    \
                --disable-static \
                --docdir=/usr/share/doc/gettext-1.0

    make

    run_final_test make check

    make install
    chmod -v 0755 /usr/lib/preloadable_libintl.so
)
```

### Bison-3.8.2

```bash
(
    set -e
    unpack_final_source bison-3.8.2.tar.xz bison-3.8.2

    ./configure --prefix=/usr --docdir=/usr/share/doc/bison-3.8.2

    make

    run_final_test make check

    make install
)
```

### Grep-3.12

```bash
(
    set -e
    unpack_final_source grep-3.12.tar.xz grep-3.12

    sed -i "s/echo/#echo/" src/egrep.sh

    ./configure --prefix=/usr

    make

    run_final_test make check

    make install
)
```

### Bash-5.3

After installing Bash, the separate command reloads the new shell. Both build helpers carry over to it.

```bash
(
    set -e
    unpack_final_source bash-5.3.tar.gz bash-5.3

    ./configure --prefix=/usr             \
                --without-bash-malloc     \
                --with-installed-readline \
                --docdir=/usr/share/doc/bash-5.3

    make

    chown -R tester .

    run_final_test env LC_ALL=C.UTF-8 su -s /usr/bin/expect tester << "EOF"
set timeout -1
spawn make tests
expect eof
lassign [wait] _ _ _ value
exit $value
EOF

    make install
)
```

```bash
exec /usr/bin/bash --login
```

### Libtool-2.6.2

```bash
(
    set -e
    unpack_final_source libtool-2.6.2.tar.xz libtool-2.6.2

    ./configure --prefix=/usr

    make

    run_final_test make check

    make install

    rm -fv /usr/lib/libltdl.a
)
```

### GDBM-1.26

```bash
(
    set -e
    unpack_final_source gdbm-1.26.tar.gz gdbm-1.26

    ./configure --prefix=/usr    \
                --disable-static \
                --enable-libgdbm-compat

    make

    run_final_test make check

    make install
)
```

### Gperf-3.3

```bash
(
    set -e
    unpack_final_source gperf-3.3.tar.gz gperf-3.3

    ./configure --prefix=/usr --docdir=/usr/share/doc/gperf-3.3

    make

    run_final_test make check

    make install
)
```

### Expat-2.8.3

```bash
(
    set -e
    unpack_final_source expat-2.8.3.tar.xz expat-2.8.3

    ./configure --prefix=/usr    \
                --disable-static \
                --docdir=/usr/share/doc/expat-2.8.3

    make

    run_final_test make check

    make install
)
```

### Inetutils-2.8

```bash
(
    set -e
    unpack_final_source inetutils-2.8.tar.gz inetutils-2.8

    sed -i 's/def HAVE_TERMCAP_TGETENT/ 1/' telnet/telnet.c

    ./configure --prefix=/usr        \
                --bindir=/usr/bin    \
                --localstatedir=/var \
                --disable-logger     \
                --disable-whois      \
                --disable-rcp        \
                --disable-rexec      \
                --disable-rlogin     \
                --disable-rsh        \
                --disable-servers

    make

    run_final_test make check

    make install

    mv -v /usr/{,s}bin/ifconfig
)
```

### Less-704

```bash
(
    set -e
    unpack_final_source less-704.tar.gz less-704

    ./configure --prefix=/usr --sysconfdir=/etc

    make

    run_final_test make check

    make install
)
```

### Perl-5.44.0

```bash
(
    set -e
    unpack_final_source perl-5.44.0.tar.xz perl-5.44.0

    export BUILD_ZLIB=False
    export BUILD_BZIP2=0

    sh Configure -des                                          \
                 -D prefix=/usr                                \
                 -D vendorprefix=/usr                          \
                 -D privlib=/usr/lib/perl5/5.44/core_perl      \
                 -D archlib=/usr/lib/perl5/5.44/core_perl      \
                 -D sitelib=/usr/lib/perl5/5.44/site_perl      \
                 -D sitearch=/usr/lib/perl5/5.44/site_perl     \
                 -D vendorlib=/usr/lib/perl5/5.44/vendor_perl  \
                 -D vendorarch=/usr/lib/perl5/5.44/vendor_perl \
                 -D man1dir=/usr/share/man/man1                \
                 -D man3dir=/usr/share/man/man3                \
                 -D pager="/usr/bin/less -isR"                 \
                 -D useshrplib                                 \
                 -D usethreads

    make

    run_final_test env TEST_JOBS=$(nproc) make test_harness

    make install
    unset BUILD_ZLIB BUILD_BZIP2
)
```

### Autoconf-2.73

```bash
(
    set -e
    unpack_final_source autoconf-2.73.tar.xz autoconf-2.73

    ./configure --prefix=/usr

    make

    run_final_test make check

    make install
)
```

### Automake-1.18.1

```bash
(
    set -e
    unpack_final_source automake-1.18.1.tar.xz automake-1.18.1

    ./configure --prefix=/usr --docdir=/usr/share/doc/automake-1.18.1

    make

    run_final_test make -j$(($(nproc)>4?$(nproc):4)) check

    make install
)
```

### OpenSSL-4.0.1

```bash
(
    set -e
    unpack_final_source openssl-4.0.1.tar.gz openssl-4.0.1

    ./config --prefix=/usr         \
             --openssldir=/etc/ssl \
             --libdir=lib          \
             shared                \
             zlib-dynamic

    make

    run_final_test make test

    make INSTALL_LIBS= MANSUFFIX=ssl install

    mv -v /usr/share/doc/openssl /usr/share/doc/openssl-4.0.1
)
```

### Libelf from Elfutils-0.195

```bash
(
    set -e
    unpack_final_source elfutils-0.195.tar.bz2 elfutils-0.195

    ./configure --prefix=/usr        \
                --disable-debuginfod \
                --enable-libdebuginfod=dummy

    make -C lib
    make -C libelf

    run_final_test make -k check

    make -C libelf install
    install -vm644 config/libelf.pc /usr/lib/pkgconfig
    rm /usr/lib/libelf.a
)
```

### Libffi-3.8.0

```bash
(
    set -e
    unpack_final_source libffi-3.8.0.tar.gz libffi-3.8.0

    ./configure --prefix=/usr    \
                --disable-static \
                --with-gcc-arch=native

    make

    run_final_test make check

    make install
)
```

### Sqlite-3530400

```bash
(
    set -e
    unpack_final_source sqlite-autoconf-3530400.tar.gz sqlite-autoconf-3530400

    ./configure --prefix=/usr     \
                --disable-static  \
                --enable-fts{4,5} \
                CPPFLAGS="-D SQLITE_ENABLE_COLUMN_METADATA=1 \
                          -D SQLITE_ENABLE_UNLOCK_NOTIFY=1   \
                          -D SQLITE_ENABLE_DBSTAT_VTAB=1     \
                          -D SQLITE_SECURE_DELETE=1"

    make LDFLAGS.rpath=""

    make install
)
```

### mpdecimal-4.0.1

```bash
(
    set -e
    unpack_final_source mpdecimal-4.0.1.tar.gz mpdecimal-4.0.1

    ./configure --prefix=/usr    \
                --disable-static \
                --docdir=/usr/share/doc/mpdecimal-4.0.1

    make

    run_final_test make check_local

    make install
)
```

### Python-3.14.7

```bash
(
    set -e
    unpack_final_source Python-3.14.7.tar.xz Python-3.14.7

    patch -Np1 -i /sources/Python-3.14.7-openssl_4-1.patch

    ./configure --prefix=/usr          \
                --enable-shared        \
                --with-system-expat    \
                --enable-optimizations \
                --without-static-libpython

    make

    run_final_test make test TESTOPTS="--timeout 120"

    make install

    cat > /etc/pip.conf << EOF
[global]
root-user-action = ignore
disable-pip-version-check = true
EOF
)
```

### Flit-Core-4.0.2

```bash
(
    set -e
    unpack_final_source flit_core-4.0.2.tar.gz flit_core-4.0.2

    pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD

    pip3 install --no-index --find-links dist flit_core
)
```

### Packaging-26.3

```bash
(
    set -e
    unpack_final_source packaging-26.3.tar.gz packaging-26.3

    pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD

    pip3 install --no-index --find-links dist packaging
)
```

### Wheel-0.48.0

```bash
(
    set -e
    unpack_final_source wheel-0.48.0.tar.gz wheel-0.48.0

    pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD

    pip3 install --no-index --find-links dist wheel
)
```

### Setuptools-84.0.0

```bash
(
    set -e
    unpack_final_source setuptools-84.0.0.tar.gz setuptools-84.0.0

    pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD

    pip3 install --no-index --find-links dist setuptools
)
```

### Meson-1.12.0

```bash
(
    set -e
    unpack_final_source meson-1.12.0.tar.gz meson-1.12.0

    pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD

    pip3 install --no-index --find-links dist meson
    install -vDm644 data/shell-completions/bash/meson /usr/share/bash-completion/completions/meson
    install -vDm644 data/shell-completions/zsh/_meson /usr/share/zsh/site-functions/_meson
)
```

### Kmod-34.2

```bash
(
    set -e
    unpack_final_source kmod-34.2.tar.xz kmod-34.2

    mkdir -p build
    cd       build

    meson setup --prefix=/usr ..    \
                --buildtype=release \
                -D manpages=false

    ninja

    ninja install
)
```

### Coreutils-9.11

```bash
(
    set -e
    unpack_final_source coreutils-9.11.tar.xz coreutils-9.11

    patch -Np1 -i /sources/coreutils-9.11-i18n-1.patch

    autoreconf -fv
    automake -af
    FORCE_UNSAFE_CONFIGURE=1 ./configure \
                --prefix=/usr

    make

    run_final_test make NON_ROOT_USERNAME=tester check-root

    groupadd -g 102 dummy -U tester
    trap 'groupdel dummy' EXIT

    chown -R tester .

    run_final_test su tester -c "PATH=$PATH make -k RUN_EXPENSIVE_TESTS=yes check" \
       < /dev/null

    groupdel dummy
    trap - EXIT

    make install

    mv -v /usr/bin/chroot /usr/sbin
    mv -v /usr/share/man/man1/chroot.1 /usr/share/man/man8/chroot.8
    sed -i 's/"1"/"8"/' /usr/share/man/man8/chroot.8
)
```

### Diffutils-3.12

```bash
(
    set -e
    unpack_final_source diffutils-3.12.tar.xz diffutils-3.12

    ./configure --prefix=/usr

    make

    run_final_test make check

    make install
)
```

### Findutils-4.11.0

```bash
(
    set -e
    unpack_final_source findutils-4.11.0.tar.xz findutils-4.11.0

    ./configure --prefix=/usr --localstatedir=/var/lib/locate

    make

    chown -R tester .
    run_final_test su tester -c "PATH=$PATH make check -k"

    make install
)
```

### Groff-1.24.1

```bash
(
    set -e
    unpack_final_source groff-1.24.1.tar.gz groff-1.24.1

    PAGE=A4 ./configure --prefix=/usr

    make -j1

    run_final_test make check

    make install
)
```

### GRUB-2.14

Build the x86-64 UEFI target used by the Rastakware VM.

```bash
(
    set -e
    unpack_final_source grub-2.14.tar.xz grub-2.14

    unset {C,CPP,CXX,LD}FLAGS

    sed 's/--image-base/--nonexist-linker-option/' -i configure

    ./configure --prefix=/usr       \
                --sysconfdir=/etc   \
                --target=x86_64     \
                --with-platform=efi \
                --disable-efiemu    \
                --disable-werror

    make

    make install
)
```

### Gzip-1.14

```bash
(
    set -e
    unpack_final_source gzip-1.14.tar.xz gzip-1.14

    ./configure --prefix=/usr

    make

    run_final_test make check

    make install
)
```

### IPRoute2-7.1.0

```bash
(
    set -e
    unpack_final_source iproute2-7.1.0.tar.xz iproute2-7.1.0

    sed -i /ARPD/d Makefile
    rm -fv man/man8/arpd.8

    make NETNS_RUN_DIR=/run/netns

    make SBINDIR=/usr/sbin install
)
```

### Kbd-2.10.0

```bash
(
    set -e
    unpack_final_source kbd-2.10.0.tar.xz kbd-2.10.0

    patch -Np1 -i /sources/kbd-2.10.0-backspace-1.patch

    sed -i '/RESIZECONS_PROGS=/s/yes/no/' configure
    sed -i 's/resizecons.8 //' docs/man/man8/Makefile.in

    ./configure --prefix=/usr --disable-vlock

    make

    run_final_test make check

    make install
)
```

### Libpipeline-1.5.8

```bash
(
    set -e
    unpack_final_source libpipeline-1.5.8.tar.gz libpipeline-1.5.8

    ./configure --prefix=/usr

    make

    make install
)
```

### Make-4.4.1

```bash
(
    set -e
    unpack_final_source make-4.4.1.tar.gz make-4.4.1

    ./configure --prefix=/usr

    make

    chown -R tester .
    run_final_test su tester -c "PATH=$PATH make check"

    make install
)
```

### Patch-2.8

```bash
(
    set -e
    unpack_final_source patch-2.8.tar.xz patch-2.8

    ./configure --prefix=/usr

    make

    run_final_test make check

    make install
)
```

### Tar-1.35

```bash
(
    set -e
    unpack_final_source tar-1.35.tar.xz tar-1.35

    patch -Np1 -i /sources/tar-1.35-acl_fix-1.patch

    FORCE_UNSAFE_CONFIGURE=1  \
    ./configure --prefix=/usr

    make

    run_final_test make check

    make install
    make -C doc install-html docdir=/usr/share/doc/tar-1.35
)
```

### Pax (Schily Tools 2024-03-21)

Build the Schily Tools archiver and install it as `/usr/bin/pax`. The
archiver selects the `pax` command-line interface when invoked by that name.

```bash
(
    set -e
    unpack_final_source schily-2024-03-21.tar.bz2 schily-2024-03-21

    build_options=(GMAKE_NOWARN=true INS_BASE=/usr 'CC=gcc -std=gnu17')
    for directory in inc libdeflt libschily libfind librmt star; do
        make -C "$directory" "${build_options[@]}"
    done

    stage=$PWD/pax-stage
    make -C star install "${build_options[@]}" DESTDIR="$stage" SYMLINKS=
    install -Dm755 "$stage/usr/bin/star" "$stage/test/pax"

    (
        cd "$stage/test"
        printf 'Rastakware\n' > sample
        ./pax -w -x pax -f sample.pax sample
        test "$(./pax -f sample.pax)" = sample
        mkdir -p extracted
        (cd extracted && ../pax -r -f ../sample.pax)
        cmp sample extracted/sample
    )

    install -Dm755 "$stage/test/pax" /usr/bin/pax
    install -Dm644 "$stage/usr/share/man/man1/spax.1" /usr/share/man/man1/pax.1
    install -Dm644 CDDL.Schily.txt /usr/share/doc/pax-2024-03-21/CDDL.Schily.txt
)
```

### Texinfo-7.3

```bash
(
    set -e
    unpack_final_source texinfo-7.3.tar.xz texinfo-7.3

    ./configure --prefix=/usr

    make

    run_final_test make check

    make install

    for info in /usr/share/info/*.info; do
        install-info "$info" /usr/share/info/dir 2>/dev/null
    done
)
```

### Vim-9.2.1025

```bash
(
    set -e
    unpack_final_source vim-9.2.1025.tar.gz vim-9.2.1025

    echo '#define SYS_VIMRC_FILE "/etc/vimrc"' >> src/feature.h

    ./configure --prefix=/usr

    make

    chown -R tester .
    sed '/test_plugin_glvs/d' -i src/testdir/Make_all.mak

    run_final_test bash -c 'su tester -c "TERM=xterm-256color LANG=en_US.UTF-8 make -j1 test" > vim-test.log 2>&1 || { tail -n 40 vim-test.log; exit 1; }'

    make install

    ln -sv vim /usr/bin/vi
    for L in  /usr/share/man/{,*/}man1/vim.1; do
        ln -sv vim.1 $(dirname $L)/vi.1
    done

    ln -sv ../vim/vim92/doc /usr/share/doc/vim-9.2.1025

    cat > /etc/vimrc << "EOF"
" Begin /etc/vimrc

" Ensure defaults are set before customizing settings, not after
source $VIMRUNTIME/defaults.vim
let skip_defaults_vim=1

set nocompatible
set backspace=2
set mouse=
syntax on
if (&term == "xterm") || (&term == "putty")
  set background=dark
endif

" End /etc/vimrc
EOF
)
```

### MarkupSafe-3.0.3

```bash
(
    set -e
    unpack_final_source markupsafe-3.0.3.tar.gz markupsafe-3.0.3

    pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD

    pip3 install --no-index --find-links dist Markupsafe
)
```

### Jinja2-3.1.6

```bash
(
    set -e
    unpack_final_source jinja2-3.1.6.tar.gz jinja2-3.1.6

    pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD

    pip3 install --no-index --find-links dist Jinja2
)
```

### Systemd-261.2

The tests use a private mount namespace so their mounts stay out of the build chroot.

```bash
(
    set -e
    unpack_final_source systemd-261.2.tar.gz systemd-261.2

    sed -e 's/GROUP="render"/GROUP="video"/' \
        -e 's/GROUP="sgx", //'               \
        -i rules.d/50-udev-default.rules.in

    mkdir -p build
    cd       build

    meson setup ..                \
          --prefix=/usr           \
          --buildtype=release     \
          -D default-dnssec=no    \
          -D firstboot=false      \
          -D install-tests=false  \
          -D ldconfig=false       \
          -D sysusers=false       \
          -D rpmmacrosdir=no      \
          -D homed=disabled       \
          -D man=disabled         \
          -D mode=release         \
          -D pamconfdir=no        \
          -D dev-kvm-mode=0660    \
          -D nobody-group=nogroup \
          -D sysupdate=disabled   \
          -D ukify=disabled       \
          -D docdir=/usr/share/doc/systemd-261.2

    ninja

    echo 'NAME="Rastakware GNU/Linux"' > /etc/os-release
    run_final_test unshare --mount --propagation private ninja test

    ninja install

    tar -xf /sources/systemd-man-pages-261.2.tar.xz \
        --no-same-owner --strip-components=1     \
        -C /usr/share/man

    systemd-machine-id-setup

    systemctl preset-all
)
```

### D-Bus-1.16.2

```bash
(
    set -e
    unpack_final_source dbus-1.16.2.tar.xz dbus-1.16.2

    mkdir build
    cd    build

    meson setup --prefix=/usr --buildtype=release --wrap-mode=nofallback ..

    ninja

    run_final_test ninja test

    ninja install

    ln -sfv /etc/machine-id /var/lib/dbus
)
```

### Man-DB-2.13.1

```bash
(
    set -e
    unpack_final_source man-db-2.13.1.tar.xz man-db-2.13.1

    ./configure --prefix=/usr                         \
                --docdir=/usr/share/doc/man-db-2.13.1 \
                --sysconfdir=/etc                     \
                --disable-setuid                      \
                --enable-cache-owner=bin              \
                --with-browser=/usr/bin/lynx          \
                --with-vgrind=/usr/bin/vgrind         \
                --with-grap=/usr/bin/grap

    make

    run_final_test make check

    make install
)
```

### Procps-ng-4.0.7

```bash
(
    set -e
    unpack_final_source procps-ng-4.0.7.tar.xz procps-ng-4.0.7

    ./configure --prefix=/usr                           \
                --docdir=/usr/share/doc/procps-ng-4.0.7 \
                --disable-static                        \
                --disable-kill                          \
                --enable-watch8bit                      \
                --with-systemd

    make

    chown -R tester .
    run_final_test su tester -c "PATH=$PATH make check"

    make install
)
```

### Util-linux-2.42.2

Run the Util-linux tests separately in a disposable VM with the kernel's SCSI debug feature. This block builds and installs the package.

```bash
(
    set -e
    unpack_final_source util-linux-2.42.2.tar.xz util-linux-2.42.2

    ./configure --bindir=/usr/bin     \
                --libdir=/usr/lib     \
                --runstatedir=/run    \
                --sbindir=/usr/sbin   \
                --disable-chfn-chsh   \
                --disable-login       \
                --disable-nologin     \
                --disable-su          \
                --disable-setpriv     \
                --disable-runuser     \
                --disable-pylibmount  \
                --disable-liblastlog2 \
                --disable-static      \
                --without-python      \
                ADJTIME_PATH=/var/lib/hwclock/adjtime \
                --docdir=/usr/share/doc/util-linux-2.42.2

    make

    make install
)
```

### E2fsprogs-1.47.4

```bash
(
    set -e
    unpack_final_source e2fsprogs-1.47.4.tar.gz e2fsprogs-1.47.4

    mkdir -v build
    cd       build

    ../configure --prefix=/usr       \
                 --sysconfdir=/etc   \
                 --enable-elf-shlibs \
                 --disable-libblkid  \
                 --disable-libuuid   \
                 --disable-uuidd     \
                 --disable-fsck

    make

    run_final_test make check

    make install

    rm -fv /usr/lib/{libcom_err,libe2p,libext2fs,libss}.a

    gunzip -v /usr/share/info/libext2fs.info.gz
    install-info --dir-file=/usr/share/info/dir /usr/share/info/libext2fs.info

    sed 's/metadata_csum_seed,//' -i /etc/mke2fs.conf
)
```

### Check and clean the final base

```bash
(
    set -e
    test "$EUID" -eq 0
    test -r /sources/md5sums
    test -x /usr/lib/systemd/systemd
    test -x /usr/bin/g++
    gcc -dumpmachine
    g++ -dumpmachine
    getconf GNU_LIBC_VERSION
    /usr/lib/systemd/systemd --version

    probe=$(mktemp -d /tmp/rastakware-final.XXXXXXXX)
    printf 'int main(void) { return 0; }\n' > "$probe/main.c"
    gcc "$probe/main.c" -o "$probe/check-c"
    g++ -x c++ "$probe/main.c" -o "$probe/check-cxx"
    "$probe/check-c"
    "$probe/check-cxx"

    rm -rf /tmp/{*,.*}
    find /usr/lib /usr/libexec -name '*.la' -delete
    find /usr -depth -name 'x86_64-rastakware-linux-gnu*' -exec rm -rf -- {} +
    userdel -r tester
    printf 'Final Rastakware base system ready.\n'
)
```


The resulting userspace is ready for [system configuration](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter09/introduction.html),
the kernel build, and the first VM boot. These build commands are adapted
from [Linux From Scratch 13.1 systemd, chapter 8](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter08/chapter08.html).
See [LFS command license](#lfs-command-license).

### Build the QEMU kernel

Run this in the original Rastakware chroot after **Check and clean the final
base** and before copying the system to the virtual disk. If you have left
the chroot, copy the [Enter the chroot](#enter-the-chroot) block into the Linux
host terminal first, then return here when you see the `(rastakware chroot)` prompt.
The archive is already under `/sources`. This step builds Linux 7.1.8 for the
x86-64 QEMU guest with UEFI, VirtIO and an ext4 root filesystem. The copy to
the disk image will include the installed kernel and modules.

```bash
(
    set -e
    test "$EUID" -eq 0
    test -x /usr/lib/systemd/systemd
    test -r /sources/md5sums

    work=$(mktemp -d /sources/.temporary-build.XXXXXXXX)
    printf 'Building the kernel in %s\n' "$work"
    tar --no-same-owner -xf /sources/linux-7.1.8.tar.xz -C "$work"
    cd "$work/linux-7.1.8"

    make ARCH=x86_64 mrproper
    make ARCH=x86_64 defconfig

    built_in=(
        MODULES BLOCK PCI PCI_MSI IOMMU_SUPPORT IRQ_REMAP X86_X2APIC
        EFI EFI_STUB EFI_PARTITION EFIVAR_FS
        VIRTIO VIRTIO_PCI VIRTIO_BLK VIRTIO_NET EXT4_FS VFAT_FS
        NET INET IPV6 NETDEVICES NLS NLS_CODEPAGE_437 NLS_ISO8859_1
        CGROUPS MEMCG CGROUP_SCHED PSI DEVTMPFS DEVTMPFS_MOUNT DMIID
        INOTIFY_USER TMPFS TMPFS_POSIX_ACL RELOCATABLE RANDOMIZE_BASE
        STACKPROTECTOR STACKPROTECTOR_STRONG
        TTY VT VT_CONSOLE SERIAL_8250 SERIAL_8250_CONSOLE
        SYSFB_SIMPLEFB DRM DRM_SIMPLEDRM DRM_FBDEV_EMULATION FRAMEBUFFER_CONSOLE
    )
    for symbol in "${built_in[@]}"; do
        scripts/config --enable "$symbol"
    done
    for symbol in WERROR IKHEADERS PSI_DEFAULT_DISABLED RT_GROUP_SCHED \
                  UEVENT_HELPER FW_LOADER_USER_HELPER LEGACY_TIOCSTI DEBUG_INFO_BTF \
                  LOCALVERSION_AUTO; do
        scripts/config --disable "$symbol"
    done
    scripts/config --set-str LOCALVERSION '-rastakware'
    make ARCH=x86_64 olddefconfig
    export LOCALVERSION=

    for symbol in "${built_in[@]}"; do
        if ! grep -qx "CONFIG_${symbol}=y" .config; then
            printf 'Kernel configuration did not enable %s.\n' "$symbol" >&2
            exit 1
        fi
    done

    make ARCH=x86_64 include/config/kernel.release
    release=$(cat include/config/kernel.release)
    test "$release" = 7.1.8-rastakware
    make ARCH=x86_64 bzImage modules
    make ARCH=x86_64 modules_install
    install -D -m 0644 arch/x86/boot/bzImage "/boot/vmlinuz-$release"
    install -m 0644 System.map "/boot/System.map-$release"
    install -m 0644 .config "/boot/config-$release"
    printf 'Rastakware kernel installed: /boot/vmlinuz-%s\n' "$release"
)
```

After `Rastakware kernel installed:` appears, run this at the
`(rastakware chroot)` prompt to return to the Linux host shell.

```bash
exit
```

Continue with [Prepare the virtual disk](#prepare-the-virtual-disk).

[Linux 7.1.8 build reference](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter10/kernel.html)

### Final filesystem layout

Rastakware keeps systemd and the LFS merged `/usr` layout in the final image.
The layout follows the [FHS 3.0 hierarchy](documentation/fhs-3.0.html) with a
documented deviation from §3.9. The `/lib` symlink makes all of `/usr/lib`
visible under `/lib`, which the FHS reserves for essential libraries and
kernel modules. [Systemd 261 requires merged `/usr`](https://raw.githubusercontent.com/systemd/systemd/v261/README).

`final-system.sh` fills in the required local hierarchy and checks the
merged `/usr` links, essential paths, and other selected FHS requirements.
A successful check reports the accepted §3.9 deviation.

## Booting the system in a VM

The initial test target is an x86-64 QEMU VM with 64-bit UEFI firmware
(OVMF), Secure Boot disabled, and a VirtIO disk and network adapter. Start
with a working base system from chapter 8.

<a name="prepare-the-virtual-disk"></a>

1. **Prepare the virtual disk.** Create an empty QCOW2 image on the QEMU host.

   If `qemu-img` is missing on your Ubuntu host, install it after leaving the
   Rastakware chroot. This command also works on Ubuntu under WSL.

   ```bash
   sudo apt update && sudo apt install -y qemu-utils
   ```

   Create the image in your home directory so it stays outside the Rastakware
   system tree. Run this once for a fresh image.

   ```bash
   cd "$HOME" && qemu-img create -f qcow2 rastakware-dev.qcow2 16G
   ```

   If QEMU and the build run on the same Linux host, attach the image to a
   free NBD device. The example uses `/dev/nbd0`. Use the same device name
   when partitioning and detaching the image.

   ```bash
   sudo modprobe nbd &&
   sudo qemu-nbd --connect=/dev/nbd0 "$HOME/rastakware-dev.qcow2" &&
   timeout 10s bash -c 'until [[ $(</sys/class/block/nbd0/size) -gt 0 ]]; do sleep 0.1; done' &&
   lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS /dev/nbd0
   ```

   In the Ubuntu host terminal, install the tools to partition, format,
   and copy the system to the image.

   ```bash
   sudo apt install -y fdisk dosfstools e2fsprogs rsync
   ```

   Run this once on the fresh image. It checks that `/dev/nbd0` is attached
   to `~/rastakware-dev.qcow2` and is a blank 16 GiB disk before writing the
   GPT, formatting a 512 MiB EFI System Partition, and formatting the rest
   as ext4. [LFS partitioning guide](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter02/creatingpartition.html)

   ```bash
   (
       set -e
       disk=/dev/nbd0
       image="$HOME/rastakware-dev.qcow2"
       signatures=$(sudo wipefs --noheadings --output TYPE "$disk")
       if ! sudo pgrep -a -x qemu-nbd | cut -d ' ' -f 2- | grep -Fxq "qemu-nbd --connect=$disk $image" ||
          [[ $(lsblk -bnro SIZE,TYPE "$disk") != '17179869184 disk' ]] ||
          [[ -n $signatures ]]; then
           printf 'Expected a blank 16 GiB %s attached to %s.\n' "$disk" "$image" >&2
           exit 1
       fi

       sudo sfdisk "$disk" <<'EOF'
   label: gpt
   size=512MiB, type=U
   type=L
   EOF
       timeout 10s bash -c 'until [[ -b ${1}p1 && -b ${1}p2 ]]; do sleep 0.1; done' bash "$disk"
       sudo mkfs.vfat -F 32 -n RASTAKWARE "${disk}p1"
       sudo mkfs.ext4 -L rastakware-root "${disk}p2"
       lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS "$disk"
   )
   ```

   Mount both partitions, unmount the original chroot's virtual filesystems,
   and copy the completed system. `IMAGE_ROOT` is used again in the following
   steps.

   ```bash
   export IMAGE_ROOT="$HOME/rastakware-image-root"
   (
       set -e
       cd "$HOME/rastakware.org"
       build_root=$(realpath -e -- "${LFS:-$HOME/rastakware}")
       test ! "$build_root" -ef /
       test -f "$build_root/boot/vmlinuz-7.1.8-rastakware"
       mkdir -p -- "$IMAGE_ROOT"
       mountpoint -q "$IMAGE_ROOT" || sudo mount /dev/nbd0p2 "$IMAGE_ROOT"
       test "$(findmnt -rn -o SOURCE --mountpoint "$IMAGE_ROOT")" = /dev/nbd0p2
       sudo mkdir -p -- "$IMAGE_ROOT/boot/efi"
       mountpoint -q "$IMAGE_ROOT/boot/efi" || sudo mount /dev/nbd0p1 "$IMAGE_ROOT/boot/efi"
       test "$(findmnt -rn -o SOURCE --mountpoint "$IMAGE_ROOT/boot/efi")" = /dev/nbd0p1

       for directory in dev/shm dev/pts sys proc run dev; do
           if [[ ! -L $build_root/$directory ]] && mountpoint -q "$build_root/$directory"; then
               sudo umount -- "$build_root/$directory"
           fi
       done

       sudo bash ./final-system.sh stage "$build_root" "$IMAGE_ROOT"
   )
   ```

   `stage` uses `rsync` to preserve ownership and metadata. It excludes the
   cross-toolchain, source archives, build work directories, and contents of
   the virtual filesystems.

   On a separate Linux build VM, attach the QCOW2 as a secondary disk and
   identify it with `lsblk`. Use that disk's device names for the same GPT,
   EFI, and ext4 layout, then run `final-system.sh stage` on the build VM with
   the completed build root and the mounted guest root.

2. **Configure the guest.** Paste this block into the Ubuntu host terminal
   to enter the mounted image. It passes the partition identifiers needed
   by `fstab` and GRUB into the chroot.

   ```bash
   export IMAGE_ROOT="$HOME/rastakware-image-root"
   (
       set -e
       root_partition=$(findmnt -rn -o SOURCE --mountpoint "$IMAGE_ROOT")
       esp_partition=$(findmnt -rn -o SOURCE --mountpoint "$IMAGE_ROOT/boot/efi")
       test -f "$IMAGE_ROOT/boot/vmlinuz-7.1.8-rastakware"
       root_uuid=$(sudo blkid -s UUID -o value "$root_partition")
       esp_uuid=$(sudo blkid -s UUID -o value "$esp_partition")
       root_partuuid=$(sudo blkid -s PARTUUID -o value "$root_partition")

       mountpoint -q "$IMAGE_ROOT/dev" || sudo mount --bind /dev "$IMAGE_ROOT/dev"
       mountpoint -q "$IMAGE_ROOT/dev/pts" || sudo mount -t devpts -o gid=5,mode=0620 devpts "$IMAGE_ROOT/dev/pts"
       mountpoint -q "$IMAGE_ROOT/proc" || sudo mount -t proc proc "$IMAGE_ROOT/proc"
       mountpoint -q "$IMAGE_ROOT/sys" || sudo mount -t sysfs sysfs "$IMAGE_ROOT/sys"
       mountpoint -q "$IMAGE_ROOT/run" || sudo mount -t tmpfs tmpfs "$IMAGE_ROOT/run"

       sudo chroot "$IMAGE_ROOT" /usr/bin/env -i \
           PATH=/usr/bin:/usr/sbin HOME=/root TERM="${TERM:-dumb}" \
           PS1='(rastakware image) \u:\w\$ ' \
           ROOT_UUID="$root_uuid" ESP_UUID="$esp_uuid" ROOT_PARTUUID="$root_partuuid" \
           /bin/bash --login
   )
   ```

   At the `(rastakware image)` prompt, configure the hostname, locale, console
   keyboard, disk mounts, and DHCP. Enter `fr` for a French AZERTY keyboard,
   or press Enter for US QWERTY. The last command asks you to choose the
   console password for the `rastakware` account.

   ```bash
   (
       set -e
       : "${ROOT_UUID:?Enter the image chroot first}" "${ESP_UUID:?Enter the image chroot first}"
       printf '%s\n' rastakware > /etc/hostname
       printf '%s\n' LANG=C.UTF-8 > /etc/locale.conf
       read -r -p 'Console keymap [us] (fr for French AZERTY): ' keymap
       printf 'KEYMAP=%s\n' "${keymap:-us}" > /etc/vconsole.conf
       ln -sfT /usr/share/zoneinfo/UTC /etc/localtime
       cat > /etc/hosts <<'EOF'
   127.0.0.1 localhost
   127.0.1.1 rastakware
   ::1       localhost
   EOF
       cat > /etc/fstab <<EOF
   UUID=$ROOT_UUID /         ext4 defaults   0 1
   UUID=$ESP_UUID  /boot/efi vfat umask=0077 0 0
   EOF
       mkdir -p /etc/systemd/network
       cat > /etc/systemd/network/20-wired.network <<'EOF'
   [Match]
   Type=ether

   [Network]
   DHCP=ipv4
   EOF
       ln -sfT ../run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
       systemctl --root=/ enable systemd-networkd.service systemd-resolved.service
       id rastakware >/dev/null 2>&1 || useradd -m -s /bin/bash rastakware
       passwd rastakware
   )
   ```

3. **Install the bootloader.** Stay at the `(rastakware image)` prompt.
   GRUB installs to the standard UEFI fallback path on the EFI partition.

   ```bash
   (
       set -e
       : "${ROOT_PARTUUID:?Enter the image chroot first}" "${ROOT_UUID:?Enter the image chroot first}"
       mountpoint -q /boot/efi
       grub-install --target=x86_64-efi --efi-directory=/boot/efi --removable --no-nvram
       cat > /boot/grub/grub.cfg <<EOF
   set timeout=3
   menuentry 'Rastakware GNU/Linux' {
       search --no-floppy --fs-uuid --set=root $ROOT_UUID
       linux /boot/vmlinuz-7.1.8-rastakware root=PARTUUID=$ROOT_PARTUUID ro
   }
   EOF
       grub-script-check /boot/grub/grub.cfg
       test -f /boot/efi/EFI/BOOT/BOOTX64.EFI
   )
   ```

4. **Boot and test.** After GRUB reports a successful installation, leave
   the image chroot at the `(rastakware image)` prompt.

   ```bash
   exit
   ```

   Back in the Ubuntu host terminal, check the image and unmount its
   filesystems before detaching `/dev/nbd0`.

   ```bash
   (
       set -e
       cd "$HOME/rastakware.org"
       : "${IMAGE_ROOT:?Set IMAGE_ROOT to the mounted guest root}"
       test "$(findmnt -rn -o SOURCE --mountpoint "$IMAGE_ROOT")" = /dev/nbd0p2
       test "$(findmnt -rn -o SOURCE --mountpoint "$IMAGE_ROOT/boot/efi")" = /dev/nbd0p1
       test -f "$IMAGE_ROOT/boot/efi/EFI/BOOT/BOOTX64.EFI"

       for directory in dev/pts sys proc run dev; do
           if mountpoint -q "$IMAGE_ROOT/$directory"; then
               sudo umount -- "$IMAGE_ROOT/$directory"
           fi
       done
       sudo bash ./final-system.sh check "$IMAGE_ROOT"
       sudo umount -- "$IMAGE_ROOT/boot/efi" "$IMAGE_ROOT"
       sudo qemu-nbd --disconnect /dev/nbd0
   )
   ```

   Install QEMU and the UEFI firmware on the Ubuntu host.

   ```bash
   sudo apt install -y qemu-system-x86 qemu-system-gui ovmf
   ```

   Launch QEMU from the Ubuntu desktop or a WSL terminal with WSLg. The VM
   uses a private copy of the OVMF variable template. [QEMU invocation reference](https://www.qemu.org/docs/master/system/invocation.html)

   ```bash
   (
       set -e
       ovmf_code=${OVMF_CODE:-/usr/share/OVMF/OVMF_CODE_4M.fd}
       ovmf_template=${OVMF_VARS:-/usr/share/OVMF/OVMF_VARS_4M.fd}
       vm_vars="$HOME/rastakware-vars.fd"
       test -r "$ovmf_code"
       if [[ ! -e $vm_vars ]]; then
           cp -- "$ovmf_template" "$vm_vars"
       fi
       qemu-system-x86_64 -machine q35 -m 4096 -smp 2 -display gtk \
           -drive "if=pflash,format=raw,readonly=on,file=$ovmf_code" \
           -drive "if=pflash,format=raw,file=$vm_vars" \
           -drive "file=$HOME/rastakware-dev.qcow2,if=virtio,format=qcow2" \
           -nic user,model=virtio-net-pci
   )
   ```

   At the VM's `rastakware login:` prompt, type `rastakware` as the username
   and enter the password you chose in **Configure the guest**.

   The milestone is complete when the VM boots from its virtual disk,
   systemd reaches the console, login works, DHCP and DNS work, and
   shutdown and reboot succeed. In the guest, check the root mount,
   failed units, network address, and DNS lookup.

   ```bash
   findmnt /
   systemctl --failed
   /usr/sbin/ip -brief address
   getent ahostsv4 linuxfromscratch.org
   ```

   Keep the VM open. In a second terminal on the Ubuntu host, serve just
   `final-system.sh` on localhost. QEMU's user-mode network lets the guest
   reach the host at `10.0.2.2`.

   ```bash
   (
       set -e
       share=$(mktemp -d)
       trap 'rm -f -- "$share/final-system.sh"; rmdir -- "$share"' EXIT
       cp -- "$HOME/rastakware.org/final-system.sh" "$share/"
       python3 -m http.server 8765 --bind 127.0.0.1 --directory "$share"
   )
   ```

   Switch back to the QEMU console. Fetch the script, then run the checks
   inside Rastakware. Use the root password when `su` prompts for it.

   ```bash
   python3 -c 'from urllib.request import urlretrieve; urlretrieve("http://10.0.2.2:8765/final-system.sh", "/tmp/final-system.sh")' && (
       set -o pipefail
       su -c 'bash /tmp/final-system.sh check-running' | tee "$HOME/rastakware-check-running.log"
   )
   su -c 'journalctl -b --no-pager' > "$HOME/rastakware-boot.log"
   ```

   When the transfer finishes, stop the server with Ctrl+C in the Ubuntu
   terminal. Keep the two guest logs and the QEMU settings with the test results.

   If an image prepared before the `/run/lock` fix reports
   `missing /var/lock or its link to /run/lock`, run `su` inside the guest and
   enter the root password. The following commands restore ownership of the
   guest's `/` directory and create `/run/lock` now and at each boot.

   ```bash
   chown root:root /
   mkdir -p /etc/tmpfiles.d
   printf '%s\n' 'd /run/lock 0755 root root -' > /etc/tmpfiles.d/rastakware-lock.conf
   systemd-tmpfiles --create rastakware-lock.conf
   bash /tmp/final-system.sh check-running
   exit
   ```

   Reboot from the guest. `su` asks for the root password set during the
   Shadow installation. Log in again as `rastakware` after the restart.

   ```bash
   su -c 'systemctl reboot'
   ```

   After logging in again as `rastakware`, check that `/var/lock` points to
   `/run/lock` and that `/run/lock` exists as a directory after the reboot.

   ```bash
   ls -ld /var/lock /run/lock
   ```

   Once the check passes, shut down the guest.

   ```bash
   su -c 'systemctl poweroff'
   ```

## Publishing a preview

1. **Prepare a clean release image.** Power off the development VM and leave
   `/dev/nbd0` free. Run this from the Ubuntu host to build a standalone QCOW2
   from the completed system at `~/rastakware`.
   It copies the system into fresh filesystems, clears the machine ID, and
   installs a first-boot prompt so each user can choose their passwords.

   ```bash
   sudo apt install -y qemu-utils fdisk dosfstools e2fsprogs rsync &&
   mkdir -p "$HOME/rastakware-release" &&
   cd "$HOME/rastakware.org" &&
   sudo unshare --mount --propagation private bash ./prepare-preview.sh \
       "$HOME/rastakware" \
       "$HOME/rastakware-release/rastakware-0.1.0-alpha.1-x86_64.qcow2"
   ```

2. **Verify the artifact.** Generate and check the SHA-256 checksum.

   ```bash
   (
       set -e
       cd "$HOME/rastakware-release"
       image=rastakware-0.1.0-alpha.1-x86_64.qcow2
       qemu-img check -f qcow2 "$image"
       sha256sum "$image" > "$image.sha256" &&
       sha256sum --check "$image.sha256"
   )
   ```

   In the Ubuntu terminal, paste this block after the checksum reports `OK`.
   On the first run, it creates a test disk and a fresh UEFI variable file.
   QEMU writes to the test disk. Keep the original QCOW2 and its checksum for
   the release.

   ```bash
   (
       set -e
       cd "$HOME/rastakware-release"
       image=rastakware-0.1.0-alpha.1-x86_64.qcow2
       test_image=rastakware-0.1.0-alpha.1-vm.qcow2
       test_vars=rastakware-0.1.0-alpha.1-vars.fd
       if [[ ! -e $test_image ]]; then
           cp --reflink=auto -- "$image" "$test_image"
       fi
       if [[ ! -e $test_vars ]]; then
           cp -- /usr/share/OVMF/OVMF_VARS_4M.fd "$test_vars"
       fi
       qemu-system-x86_64 -machine q35 -m 4096 -smp 2 -display gtk \
           -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
           -drive "if=pflash,format=raw,file=$test_vars" \
           -drive "file=$test_image,if=virtio,format=qcow2" \
           -nic user,model=virtio-net-pci
   )
   ```

   In the QEMU window, wait for `Rastakware first boot`. Type `fr` for
   French AZERTY or press Enter for US QWERTY. At each password prompt,
   choose and confirm a password, first for `root`, then for `rastakware`.
   At `rastakware login:`, enter `rastakware` and the password you just set
   for that account.

   At the guest's shell prompt, run these checks.

   ```bash
   findmnt /
   systemctl --failed
   /usr/sbin/ip -brief address
   getent ahostsv4 linuxfromscratch.org
   ```

   Expect an ext4 root, zero failed units, an IPv4 address on the VirtIO
   interface, and an IPv4 DNS result. Reboot from the guest with the root
   password you chose during setup.

   ```bash
   su -c 'systemctl reboot'
   ```

   Sign in again as `rastakware` when the login prompt returns. The password
   setup runs only on the first boot. Verify the lock directory, then shut
   down the test VM.

   ```bash
   ls -ld /var/lock /run/lock &&
   su -c 'systemctl poweroff'
   ```

3. **Publish a GitHub pre-release.**

   1. **Tag the build.** Create and push `v0.1.0-alpha.1` on the commit
      that contains the build recipes used for this image.
   2. **Create the draft on GitHub.** In **Releases**, choose
      **Draft a new release**, select the tag, and use
      [RELEASE_NOTES.md](RELEASE_NOTES.md) as the description. Check
      **This is a pre-release** and click **Save draft**. The notes cover
      download verification, QEMU and firmware settings, first login, test
      results, limitations, and the [FHS deviation](#final-filesystem-layout).
   3. **Attach the downloads.** In the draft, upload the original image
      `rastakware-0.1.0-alpha.1-x86_64.qcow2` from `~/rastakware-release`
      and its `.sha256` file. Add the build manifest, which records the
      source versions, patches, kernel configuration, and build recipes.
      Review the bundled packages' redistribution terms and provide the
      corresponding source materials and required license notices with
      the release.
   4. **Publish the draft.** Check that the release links to the intended
      tag, the notes match the tested image, and all downloads are attached.
      Click **Publish release** when these checks pass.

   [GitHub release instructions](https://docs.github.com/en/repositories/releasing-projects-on-github/managing-releases-in-a-repository)

4. **Maintain the preview.** Track LFS errata and security advisories.
   Record fixes in the build manifest, rebuild and retest, and publish
   the updated image and checksum under a new tag.

## Documentation

| Reference | Local copy | Official publication |
| --- | --- | --- |
| Filesystem Hierarchy Standard 3.0 (November 20, 2026) | [Standalone HTML](documentation/fhs-3.0.html) | [freedesktop.org](https://specifications.freedesktop.org/fhs/latest-single/) |
| Linux From Scratch 13.1 (systemd, September 1, 2026) | [Official PDF](documentation/LFS-SYSD-BOOK-13.1.pdf) | [Linux From Scratch](https://www.linuxfromscratch.org/lfs/view/stable-systemd/) |

### LFS command license

Copyright © 1999-2026 Gerard Beekmans

Permission is hereby granted, free of charge, to any person obtaining a copy of
this software and associated documentation files (the "Software"), to deal in
the Software without restriction, including without limitation the rights to
use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of
the Software, and to permit persons to whom the Software is furnished to do so,
subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

## Packages and patches

The source lists follow the published LFS 13.1 (systemd) release. Each CSV row
contains a name, a version and an upstream source URL, separated by semicolons.
The version in a patch row is the target package version.

- [toolchain.csv](toolchain.csv) lists sources for the cross-toolchain and temporary tools.
- [system.csv](system.csv) lists the remaining base system sources and supplemental archives.
- [patches.csv](patches.csv) lists the patches required by the book and upstream
  patch series for the listed GNU sources.

`fetch-sources.py` verifies LFS files against the LFS 13.1 systemd checksum
manifest and checks the `pax` source archive against a pinned SHA-256 digest
when staging the full system. Additional upstream patch series are listed
below for manual use.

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

## After the first preview

The first preview delivers a minimal x86-64 system that boots to a console
in QEMU. The next phase adds a way to install and update software, a public
repository for packages, an installation path for physical x86-64 machines,
and a desktop for everyday use.

## FHS 3.0 conformance

The [FHS 3.0 checklist](documentation/fhs-3.0-checklist.md) reports
conformance among verified points and tracks audit progress separately.
Rastakware [merges `/lib` into `/usr/lib`](#final-filesystem-layout), exposing
nonessential libraries under `/lib`. This conflicts with §3.9 of the
[Filesystem Hierarchy Standard](documentation/fhs-3.0.html).

## POSIX.1-2024 conformance

[POSIX.1-2024 standard](https://standards.ieee.org/ieee/1003.1/7700/)

The [POSIX.1-2024 checklist](documentation/posix-1-2024-checklist.md)
contains all 1,121 audit entries, including 155 utility specifications,
the shell language, C interfaces, and headers.

### Official certification

The Open Group currently offers formal POSIX Base certification for
IEEE 1003.1-2016. The process has four steps.

1. Define the product release and the hardware and software configuration
   covered by the application.
2. Run the authorized test suites for system interfaces, shell, and utilities
   on that configuration. Retain the complete test journals and document the
   resolution of any results that require review.
3. Submit the journals, the Conformance Statements, and the POSIX Conformance
   Document with the signed Certification Agreement and application fee.
4. The Open Group audits the submission and, on approval, lists the product
   in its public register unless the applicant requests confidentiality.

[Certification guide](https://posix.opengroup.org/certification_guide.html) ·
[Certification fees](https://posix.opengroup.org/docs/posix-fee-schedule.pdf) ·
[POSIX certification register](https://posix.opengroup.org/register.html)

The Open Group also maintains a separate UNIX certification register.
Apple's product records include macOS releases under UNIX 03.
[UNIX certification register](https://www.opengroup.org/openbrand/register/) ·
[Apple's UNIX registration records](https://www.opengroup.org/openbrand/register/apple.htm)

Rastakware can apply for the free 12-month open-source test suite licenses
and prepare a private test report before paying for certification. Keep the
exact build, configuration, suite versions, and complete journals with the
report. The licenses require prior written consent to publish results from
these suites. If sponsorship covers the application fee, check that the
tested release and suite versions are still eligible for submission.
[Authorized test suites and licenses](https://posix.opengroup.org/testsuites.html)

## Package management and system updates

Choose a package format and a tool to install, upgrade, and remove packages.
Candidate tools include APT with dpkg, DNF with RPM, Pacman, and APK. Compare
how much work each option takes to build Rastakware packages, generate and
sign repository metadata, and run the package manager on the base system.
The first practical test is to build two versions of a small package, publish
them to a test repository, and verify installation, upgrade, and removal
from within Rastakware.

Study how other platforms package and distribute software. Windows uses
installers such as MSI and MSIX and provides an application catalog through
WinGet. On macOS, publishers can distribute applications through the Mac App
Store or provide `.pkg` installers and `.dmg` disk images directly. Docker
distributes versioned container images through registries such as Docker Hub.
Compare how these systems build and publish artifacts, list available versions,
and deliver updates to users.

TODO

## Package repository and website

Use GitHub Releases as the initial download page. Publish the bootable ISO,
its SHA-256 checksum, and instructions for making a bootable USB drive and
installing Rastakware. A project website can be added later.

Publish the Rastakware packages, repository metadata, and the signing public
key. The package manager uses the repository URL to find versions and check
the signatures. Static HTTPS hosting is enough to serve these files. A future
website can share the same domain as the package repository.

TODO

## System installation on x86-64

Build an x86-64 UEFI ISO that can be written to a USB drive. Start with an
offline ISO that contains the Rastakware base system. In QEMU, boot from
the ISO, install onto an empty disk, remove the ISO, and reboot from the
installed disk. Repeat the procedure on a physical x86-64 PC before
announcing support for physical hardware.

Provide a text installer first, then a graphical installer. Both should
use English by default, let the user choose a keyboard layout and time zone,
select and partition the target disk, and set a password for the root account.

Study a network installer as a later option. The smaller ISO must include
its own Linux kernel, Ethernet drivers and any required firmware, and an
installation environment that can configure the network with DHCP. The
installer can then download a versioned system archive or packages over
HTTPS and verify the downloads before installing them. Wi-Fi can be added
with the relevant drivers, firmware, and a way to enter network credentials.
[Debian network installation](https://www.debian.org/distrib/netinst.en.html)

A cross-compiler could produce binaries for another architecture, which
would require its own boot and hardware tests.

TODO

## Desktop environment

Choose a desktop environment and its display system. Xorg implements X11,
and a Wayland session uses a compositor to display and manage windows.
Xwayland lets X11 applications run in a Wayland session.
[Wayland and Xwayland documentation](https://wayland.freedesktop.org/docs/book/Xwayland.html)

Test each candidate on the Rastakware base system in QEMU.

- **Xfce with Xorg (X11)** offers a lightweight, conventional desktop.
  [Xfce documentation](https://www.xfce.org/about/tour420)
- **KDE Plasma with Wayland** offers a full desktop with customizable
  panels, settings, and applications.
  [KDE Plasma](https://kde.org/plasma-desktop/)
- **GNOME with Wayland** offers a full desktop organized around its
  application overview and workspaces. GNOME Shell uses Mutter to display
  and manage windows. [Mutter documentation](https://gnome.pages.gitlab.gnome.org/mutter/)
- **LXQt** offers a lightweight Qt desktop with X11 and Wayland session
  options. [LXQt documentation](https://lxqt-project.org/about/)

BLFS 13.1 documents how to build all four desktop environments.
[BLFS 13.1 release notes](https://linuxfromscratch.org/blfs/news.html)

Start with existing components, ideally a complete desktop environment.
Give Rastakware its own identity through the welcome experience, settings,
shortcuts, and default applications. If a component limits the experience we
want to build, we can work on that component individually.

Ubuntu Desktop provides an example of this approach. It uses GNOME on
Wayland with Mutter and gives the desktop its own look and workflow with the
Ubuntu Dock, the Yaru theme, and its application defaults.
[GNOME on Ubuntu](https://help.ubuntu.com/stable/ubuntu-help/gnome-on-ubuntu.html.en)

TODO
