#!/usr/bin/env bash
set -euo pipefail

readonly target=x86_64-rastakware-linux-gnu
readonly binutils=binutils-2.47 gcc=gcc-16.2.0 linux=linux-7.1.8 glibc=glibc-2.44
readonly gmp=gmp-6.3.0 mpfr=mpfr-4.2.2 mpc=mpc-1.4.1
readonly loader=/lib64/ld-linux-x86-64.so.2

usage() {
    printf 'Usage: %s [SYSROOT [SOURCE_DIR]]\n' "${0##*/}"
    printf 'Defaults: /mnt/rastakware and SYSROOT/sources.\n'
}

die() {
    printf '%s\n' "$*" >&2
    exit 1
}

if [[ ${1:-} == --help || ${1:-} == -h ]]; then
    usage
    exit 0
fi
if (( $# > 2 )); then
    usage >&2
    exit 2
fi

[[ $(uname -sm) == 'Linux x86_64' ]] || die 'This bootstrap requires an x86-64 Linux host.'
(( EUID != 0 )) || die 'Run the bootstrap as an unprivileged user with a writable sysroot.'

sysroot=$(realpath -m -- "${1:-/mnt/rastakware}")
[[ $sysroot != / && $sysroot != *[[:space:]]* ]] ||
    die 'Choose a dedicated sysroot other than /, with no whitespace in its path.'
sources=$(realpath -m -- "${2:-"$sysroot/sources"}")

missing_tools=()
for command in gcc g++ ld make bison gawk m4 makeinfo perl python3 patch tar xz flock; do
    command -v "$command" >/dev/null || missing_tools+=("$command")
done
(( ${#missing_tools[@]} == 0 )) || die "Missing host build tools: ${missing_tools[*]}"

missing_sources=()
for file in "$binutils.tar.xz" "$gcc.tar.xz" "$linux.tar.xz" "$glibc.tar.xz" \
    "$gmp.tar.xz" "$mpfr.tar.xz" "$mpc.tar.xz" \
    glibc-fhs-1.patch "$glibc-upstream_fixes-1.patch"; do
    [[ -f $sources/$file && -r $sources/$file ]] || missing_sources+=("$file")
done
if (( ${#missing_sources[@]} != 0 )); then
    printf 'Missing sources in %s:\n' "$sources" >&2
    printf '  %s\n' "${missing_sources[@]}" >&2
    exit 1
fi

mkdir -p -- "$sysroot"
exec {sysroot_lock}<"$sysroot"
flock -n "$sysroot_lock" || die "Another bootstrap is using $sysroot"

# Keep writes inside the dedicated sysroot, including on retries.
for directory in tools usr usr/bin usr/include usr/lib usr/sbin etc var lib64; do
    [[ ! -L $sysroot/$directory ]] || die "Expected a real directory at $sysroot/$directory"
done

ensure_link() {
    local destination=$1 link=$2
    if [[ -L $link ]] && [[ $(readlink -- "$link") == "$destination" ]]; then
        return
    fi
    [[ ! -e $link && ! -L $link ]] || die "Cannot create link at $link"
    ln -sT -- "$destination" "$link"
}

mkdir -p -- "$sysroot"/{etc,var,tools,lib64} "$sysroot"/usr/{bin,include,lib,sbin}
for directory in bin lib sbin; do
    ensure_link "usr/$directory" "$sysroot/$directory"
done
ensure_link ../lib/ld-linux-x86-64.so.2 "$sysroot$loader"
ensure_link ../lib/ld-linux-x86-64.so.2 "$sysroot/lib64/ld-lsb-x86-64.so.3"

work=$(mktemp -d -- "$sysroot/.toolchain-build.XXXXXXXX")
printf 'Working directory: %s\n' "$work"

export LC_ALL=C CONFIG_SITE=/dev/null
export PATH="$sysroot/tools/bin:$PATH"

printf '\nBuilding %s (pass 1)\n' "$binutils"
tar -xf "$sources/$binutils.tar.xz" -C "$work"
(
    mkdir "$work/$binutils/build"
    cd "$work/$binutils/build"
    ../configure --target="$target" --prefix="$sysroot/tools" --with-sysroot="$sysroot" \
        --disable-nls --enable-gprofng=no --disable-werror --enable-new-dtags \
        --enable-default-hash-style=gnu
    make
    make install
)

printf '\nBuilding %s (pass 1)\n' "$gcc"
tar -xf "$sources/$gcc.tar.xz" -C "$work"
(
    cd "$work/$gcc"
    for dependency in "$gmp" "$mpfr" "$mpc"; do
        tar -xf "$sources/$dependency.tar.xz"
        mv -- "$dependency" "${dependency%%-*}"
    done
    # Match the sysroot's /usr/lib layout for 64-bit libraries.
    sed -i '/m64=/s/lib64/lib/' gcc/config/i386/t-linux64

    mkdir build
    cd build
    ../configure --target="$target" --prefix="$sysroot/tools" --with-sysroot="$sysroot" \
        --with-glibc-version="${glibc#glibc-}" --with-newlib --without-headers \
        --enable-default-pie --enable-default-ssp --disable-fixincludes \
        --disable-nls --disable-shared --disable-multilib --disable-threads \
        --disable-libatomic --disable-libgomp --disable-libquadmath \
        --disable-libssp --disable-libvtv --disable-libstdcxx --enable-languages=c,c++
    make
    make install

    include_dir=$("$target-gcc" -print-file-name=include)
    cat ../gcc/{limitx,glimits,limity}.h > "$include_dir/limits.h"
)

printf '\nInstalling %s API headers\n' "$linux"
tar -xf "$sources/$linux.tar.xz" -C "$work"
(
    cd "$work/$linux"
    make ARCH=x86_64 mrproper
    make ARCH=x86_64 headers
    find usr/include -type f ! -name '*.h' -delete
    cp -R usr/include/. "$sysroot/usr/include/"
)

printf '\nBuilding %s\n' "$glibc"
tar -xf "$sources/$glibc.tar.xz" -C "$work"
(
    cd "$work/$glibc"
    patch -Np1 -i "$sources/glibc-fhs-1.patch"
    patch -Np1 -i "$sources/$glibc-upstream_fixes-1.patch"

    mkdir build
    cd build
    printf 'rootsbindir=/usr/sbin\n' > configparms
    ../configure --prefix=/usr --host="$target" --build="$(../scripts/config.guess)" \
        --disable-nscd --enable-kernel=5.10 libc_cv_slibdir=/usr/lib
    make
    make DESTDIR="$sysroot" install
)
sed -i '/RTLDLIST=/s@/usr@@g' "$sysroot/usr/bin/ldd"

printf 'int main(void) { return 0; }\n' |
    "$target-gcc" -x c - -o "$work/check-c"
"$target-readelf" -l "$work/check-c" | grep -F "Requesting program interpreter: $loader]"
[[ -e $sysroot$loader ]] || die "Missing loader in the sysroot: $loader"

printf '\nBuilding Libstdc++ from %s\n' "$gcc"
(
    cd "$work/$gcc"
    mkdir build-libstdcxx
    cd build-libstdcxx
    ../libstdc++-v3/configure --host="$target" --build="$(../config.guess)" \
        CXX="$target-gcc" --prefix=/usr --disable-multilib --disable-nls \
        --disable-libstdcxx-pch --with-gxx-include-dir="/tools/$target/include/c++/${gcc#gcc-}"
    make
    make DESTDIR="$sysroot" install
)
rm -f -- "$sysroot/usr/lib/"lib{stdc++{,exp,fs},supc++}.la

printf '#include <iostream>\nint main() { std::cout << 42; }\n' |
    "$target-g++" -x c++ - -o "$work/check-cxx"
"$target-readelf" -l "$work/check-cxx" | grep -F "Requesting program interpreter: $loader]"

printf '\nCross-toolchain ready in %s/tools (target %s).\n' "$sysroot" "$target"
