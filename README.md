# Rastakware GNU/Linux

Rastakware is an experimental GNU/Linux distribution project.

## Project status

The [bootstrap script](toolchain.sh) implements the LFS 13.1 (systemd)
cross-toolchain stage for `x86_64-rastakware-linux-gnu` without multilib. It
builds Binutils 2.47 and GCC 16.2.0, installs the Linux 7.1.8 API headers, and
builds glibc 2.44 and Libstdc++. The cross-toolchain and chapter 6 temporary
tools were built successfully under WSL, and the temporary chroot opened.
Rastakware still needs a complete base system and a bootable image.

## Roadmap

The first release goal is a minimal x86-64 systemd image that boots to a
console in a virtual machine.

| Milestone | Work | Done when |
| --- | --- | --- |
| 1. Validate the cross-toolchain | Prepare a Linux build host, verify the sources, and run the [bootstrap](#building-the-cross-toolchain). | A real build completes and the cross-compilers link C and C++ programs against the target libraries. |
| 2. Build the temporary system | [Cross-compile the base utilities and enter the target `chroot`](#building-the-temporary-system), then finish the temporary tools. | A shell opens in the `chroot` and can compile a test program. |
| 3. Build the final base system | [Build the final base system](#building-the-final-base-system), including its libraries, compiler, shell, core utilities, and systemd. | The final filesystem can be rebuilt from an empty directory with the same source versions and patches. |
| 4. Boot the system in a VM | [Prepare and boot a virtual disk](#booting-the-system-in-a-vm). Check the final filesystem layout, configure the guest, and install the kernel and GRUB. | The filesystem checks pass, the kernel mounts the root filesystem, systemd reaches the console, and login, networking, and reboot work. |
| 5. Publish a preview | [Prepare and publish the preview](#publishing-a-preview) with a bootable image, checksum, startup instructions, and build manifest. | A reader can boot the image or rebuild it using the project documentation. |

The desktop environment, installer, and package manager are planned for after
the first preview.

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

From your Linux home directory, clone the repository. Under WSL, run these
commands in your Ubuntu terminal.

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
   from the bootstrap cache, and verifies the full LFS source set.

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

   Build `tic` for the WSL host first, then build Ncurses for Rastakware.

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
   into your WSL terminal as the same user who built the temporary tools.
   It changes ownership from that user to root, mounts the virtual
   filesystems, and opens a shell in the target. Existing mounts are reused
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

   Type `exit` to leave the chroot. Run this next block at your normal WSL
   prompt. It saves the system and source archives, leaving the compilation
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

Start from the completed chapter 7 system. If you exited to take the backup,
run the [Enter the chroot](#enter-the-chroot) block to remount the virtual
filesystems and reopen the chroot. The
package recipes in this stage run as root **inside the target chroot**.
The verified inputs are available at `/sources`.

1. **Build in chapter order.** Follow [LFS chapter 8](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter08/introduction.html)
   starting with Man-pages and Iana-Etc. The chapter gives the build and
   installation order for the final glibc, GCC, Bash, core utilities,
   systemd, and their dependencies. Use [system.csv](system.csv) as the
   source inventory and [patches.csv](patches.csv) for patch URLs. For each
   build, use the patches specified by its recipe and any applicable LFS
   errata or security advisories.
2. **Record and test each build.** Record the source version, patches,
   configure options, and test results for each package. Run the tests
   called for by the book and resolve unexpected failures before moving
   on. Keep the chapter 7 backup available for retries.
3. **Check the final userspace.** Finish [chapter 8 cleanup](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter08/cleanup.html).
   In its temporary-compiler cleanup command, use the Rastakware prefix
   `x86_64-rastakware-linux-gnu` in place of `x86_64-lfs-linux-gnu`. In the
   chroot, check that the final GCC and G++ can build and run test programs,
   that `getconf GNU_LIBC_VERSION` reports the expected glibc version, and
   that `/usr/lib/systemd/systemd --version` succeeds.

The resulting userspace is ready for [system configuration](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter09/introduction.html),
the kernel build, and the first VM boot.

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

1. **Prepare the virtual disk.** Create an empty QCOW2 image on the QEMU
   host. Attach it as a secondary disk to a Linux build VM, identify it
   with `lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS`, and partition that
   virtual disk with GPT, a FAT32 EFI System Partition (ESP), and an ext4
   root partition. Mount the root partition at a dedicated staging path
   and the ESP at `boot/efi` under that path. Exit the original chroot and
   unmount its virtual filesystems before copying the completed base
   system. Preserve numeric ownership, symlinks, and extended attributes
   on the target partition. [LFS partitioning guide](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter02/creatingpartition.html)

   ```bash
   qemu-img create -f qcow2 rastakware-dev.qcow2 16G
   ```

   From the Linux build host and repository root, set `LFS` to the completed
   build root and `IMAGE_ROOT` to the absolute path where the guest root
   partition is mounted. Copy to the fresh image and prepare the final
   filesystem before entering its chroot.

   ```bash
   sudo bash ./final-system.sh stage \
       "${LFS:?Set LFS to the completed build root}" \
       "${IMAGE_ROOT:?Set IMAGE_ROOT to the mounted guest root}"
   ```

   `stage` uses `rsync` to preserve ownership and metadata. It excludes the
   cross-toolchain, source archives, build work directories, and contents of
   the virtual filesystems. Run `sudo bash ./final-system.sh prepare "$IMAGE_ROOT"`
   to reapply the layout to an already copied guest root.

2. **Configure the guest.** Set `LFS` to the mounted image. Use the LFS
   [mount commands](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter07/kernfs.html)
   and [chroot command](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter07/chroot.html)
   to enter the image.
   Set the hostname, locale, console login, and DHCP/DNS configuration.
   Record the root and ESP filesystem UUIDs with `blkid` and configure
   `/etc/fstab` inside the guest. Create a local test account for the first
   boot. [LFS system configuration](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter09/introduction.html) and [fstab](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter10/fstab.html)
3. **Install the kernel and bootloader.** Build and install the kernel
   and its modules in the guest. For this VM, build in the VirtIO PCI,
   VirtIO block, and ext4 drivers so the kernel can mount the root
   filesystem without an initramfs. Enable the VirtIO network driver
   and keep the kernel `.config` with the build records. Build GRUB
   for 64-bit UEFI and install it to the mounted ESP. Create
   `/boot/grub/grub.cfg` with the installed kernel path and
   `root=PARTUUID=<root-partition-id>`. Use the root partition's
   `PARTUUID` from `blkid` for that kernel argument.
   [LFS kernel build](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter10/kernel.html) · [GRUB UEFI build](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter08/grub.html) · [GRUB configuration](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter10/grub.html)

   Run these commands inside the guest chroot with its ESP mounted.
   The removable install puts GRUB at the firmware's standard fallback
   path, so the image can boot with a fresh UEFI variable store.

   ```bash
   grub-install --target=x86_64-efi --efi-directory=/boot/efi --removable
   grub-script-check /boot/grub/grub.cfg
   ```

4. **Boot and test.** Leave the chroot and unmount its virtual filesystems.
   Run `sudo bash ./final-system.sh check "$IMAGE_ROOT"` from the build
   host while the root partition is still mounted. Then unmount and detach
   the image from the build VM. On the QEMU host, set
   `OVMF_CODE` and `OVMF_VARS` to matching firmware code and variable
   template files supplied by your OVMF package. Use a private copy of
   the variable template for each new VM. [QEMU invocation reference](https://www.qemu.org/docs/master/system/invocation.html)

   ```bash
   (test -e rastakware-vars.fd ||
       cp "${OVMF_VARS:?Set the OVMF template path}" rastakware-vars.fd) &&
   qemu-system-x86_64 -machine q35 -m 4096 -smp 2 \
       -drive "if=pflash,format=raw,readonly=on,file=${OVMF_CODE:?Set the OVMF code path}" \
       -drive if=pflash,format=raw,file=rastakware-vars.fd \
       -drive file=rastakware-dev.qcow2,if=virtio,format=qcow2 \
       -nic user,model=virtio-net-pci
   ```

   The milestone is complete when the VM boots from its virtual disk,
   systemd reaches the console, login works, DHCP and DNS work, and
   shutdown and reboot succeed. In the guest, check the root mount,
   failed units, network address, and DNS lookup.

   ```bash
   findmnt /
   systemctl --failed
   ip -brief address
   getent ahostsv4 linuxfromscratch.org
   ```

   Make a copy of `final-system.sh` available under `/tmp` in the booted guest
   and run `bash /tmp/final-system.sh check-running` to check the live mounts
   and device nodes. Save the check output, boot log, and VM settings.

## Publishing a preview

1. **Prepare a clean release image.** Start from the boot-tested system.
   Remove build leftovers, test accounts, and credentials. Document and
   test how recipients provision their own console login. Clear the
   [systemd machine ID](https://www.freedesktop.org/software/systemd/man/latest/machine-id.html)
   in the generic image so each VM gets its own identity.
2. **Export and verify the artifact.** With the VM powered off and the
   disk detached, export a standalone QCOW2 and generate a SHA-256
   checksum. Verify the checksum and repeat the boot and first-login
   checks on a copy of the exact artifact with fresh UEFI variables.
   [QEMU image utility reference](https://www.qemu.org/docs/master/tools/qemu-img.html)

   ```bash
   image=rastakware-0.1.0-alpha.1-x86_64.qcow2
   qemu-img convert -c -f qcow2 -O qcow2 rastakware-dev.qcow2 "$image" &&
       qemu-img check -f qcow2 "$image" &&
       sha256sum "$image" > "$image.sha256" &&
       sha256sum --check "$image.sha256"
   ```

3. **Publish a GitHub pre-release.** Tag the exact build commit, for
   example `v0.1.0-alpha.1`, and create a draft release. Attach the
   image, checksum, and build manifest. Include firmware and VM settings,
   checksum and first-login instructions, test results, the [FHS §3.9
   deviation](#final-filesystem-layout), and known limitations in the release
   notes. The manifest should identify the
   source versions, patch revisions, kernel configuration, and build
   recipes. Check the redistribution terms for the bundled packages
   and provide the required license notices and source materials.
   Mark the release as a pre-release and publish after the final check.
   [GitHub release instructions](https://docs.github.com/en/repositories/releasing-projects-on-github/managing-releases-in-a-repository)
4. **Maintain the preview.** Track LFS errata and security advisories.
   Record fixes in the build manifest, rebuild and retest, and publish
   the updated image and checksum under a new tag.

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

`fetch-sources.py` takes download URLs from these inventories and selects
the files covered by the LFS 13.1 systemd checksum manifest. Additional
upstream patch series are listed below for manual use.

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

