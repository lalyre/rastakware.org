#!/usr/bin/env bash
set -euo pipefail

usage() {
    printf 'Usage: %s stage BUILD_ROOT IMAGE_ROOT\n' "${0##*/}"
    printf '       %s stage-preview BUILD_ROOT IMAGE_ROOT\n' "${0##*/}"
    printf '       %s {prepare|check} IMAGE_ROOT\n' "${0##*/}"
    printf '       %s check-running\n' "${0##*/}"
    printf 'Run stage, prepare and check from the Linux build host.\n'
    printf 'Run check-running inside the booted guest.\n'
}

fail() {
    printf '%s\n' "$*" >&2
    exit 1
}

mode=${1:-}
case $mode in
    -h|--help) usage; exit 0 ;;
    stage|stage-preview|prepare|check)
        if [[ $mode == stage* ]]; then
            [[ $# == 3 && -n $2 && -n $3 ]] || { usage >&2; exit 2; }
            build_root=$(realpath -e -- "$2")
            image_root=$3
        else
            [[ $# == 2 && -n $2 ]] || { usage >&2; exit 2; }
            image_root=$2
        fi
        (( EUID == 0 )) || fail 'Run this command as root on the Linux build host.'
        root=$(realpath -e -- "$image_root")
        [[ -d $root && ! $root -ef / ]] || fail 'Use the mounted guest root, distinct from the host root.'
        exec {image_lock}<"$root"
        flock -n "$image_lock" || fail "Another operation is using $root."
        if [[ $mode == stage* || $mode == prepare ]]; then
            for directory in dev proc sys run tmp var/tmp; do
                if mountpoint -q -- "$root/$directory"; then
                    fail "Unmount $root/$directory before preparing the image."
                fi
            done
        fi
        if [[ $mode == stage* ]]; then
            [[ -d $build_root && ! $build_root -ef / && ! $build_root -ef $root &&
                $build_root != "$root/"* && $root != "$build_root/"* ]] ||
                fail 'Use separate build and image roots.'
            [[ -f $build_root/usr/bin/bash ]] || fail 'Complete the LFS base system before staging the image.'
            mountpoint -q -- "$root" || fail "Mount the guest root partition at $root first."
            preview_filters=()
            if [[ $mode == stage-preview ]]; then
                preview_filters=(
                    --exclude='/root/*' --exclude='/home/*' --exclude='/var/log/*'
                    --exclude='/etc/shadow*' --exclude='/etc/gshadow*'
                    --exclude='/etc/passwd-' --exclude='/etc/group-'
                    --exclude='/etc/machine-id' --exclude='/var/lib/dbus/machine-id'
                    --exclude='/var/lib/systemd/random-seed' --exclude='/var/lib/systemd/credential.secret'
                    --exclude='/tmp/*' --exclude='/var/tmp/*' --exclude='/var/mail/*' --exclude='/var/spool/mail/*'
                )
            fi
            rsync -aHAXx --numeric-ids "${preview_filters[@]}" \
                --exclude='/tools' --exclude='/sources' --exclude='/.toolchain-build.*' \
                --exclude='/lost+found' --exclude='/boot/efi' \
                --exclude='/dev/*' --exclude='/proc/*' --exclude='/sys/*' --exclude='/run/*' \
                -- "$build_root/" "$root/"
            mode=prepare
        fi
        run=(chroot "$root" /bin/bash)
        ;;
    check-running)
        [[ $# == 1 ]] || { usage >&2; exit 2; }
        run=(/bin/bash)
        ;;
    *) usage >&2; exit 2 ;;
esac

# Resolve absolute symlinks inside the guest, including on an offline image.
env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C "${run[@]}" --noprofile --norc -seu -- "$mode" <<'GUEST'
set -o pipefail

mode=$1
errors=0

problem() {
    printf 'FHS: %s\n' "$*" >&2
    errors=$((errors + 1))
}

# FHS 3.0 §§3.2, 3.7, 4.2, 4.9, 4.11, 5.2 and 5.8.
required_dirs=(
    /bin /boot /dev /etc /lib /media /mnt /opt /run /sbin /srv /tmp /usr /var
    /proc /sys /etc/opt
    /usr/{bin,include,lib,local,sbin,share} /usr/share/{man,misc}
    /usr/local/{bin,etc,games,include,lib,sbin,share,src} /usr/local/share/{man,misc}
    /var/{cache,lib,local,log,opt,spool,tmp} /var/lib/misc
)

[[ ! -d /usr/share/color ]] || required_dirs+=(/usr/local/share/color)
[[ ! -d /lib64 && ! -d /usr/lib64 ]] || required_dirs+=(/usr/local/lib64)

ensure_link() {
    local link=$1 target=$2
    if [[ ! -e $link && ! -L $link ]]; then
        ln -sT -- "$target" "$link"
    fi
}

if [[ $mode == prepare ]]; then
    # Staging preserves the build tree's ownership, including its top directory.
    chown root:root /
    # LFS already supplies the base hierarchy. Add the final image's local paths.
    for directory in "${required_dirs[@]}"; do
        if [[ $directory == /usr/local/* && ! -e $directory && ! -L $directory ]]; then
            install -d -m 0755 -- "$directory"
        fi
    done
    ensure_link /usr/local/man share/man
    ensure_link /var/run ../run
    ensure_link /var/lock ../run/lock
    if [[ ! -e /etc/tmpfiles.d/rastakware-lock.conf && ! -L /etc/tmpfiles.d/rastakware-lock.conf ]]; then
        install -d -m 0755 /etc/tmpfiles.d
        printf '%s\n' 'd /run/lock 0755 root root -' > /etc/tmpfiles.d/rastakware-lock.conf
    fi
    if [[ -x /usr/bin/cpp ]]; then
        ensure_link /lib/cpp /usr/bin/cpp
    fi
    if [[ -x /usr/bin/shutdown ]]; then
        ensure_link /sbin/shutdown /usr/bin/shutdown
    fi
    for directory in /tmp /var/tmp; do
        if [[ -d $directory && ! -L $directory ]]; then
            chmod 1777 -- "$directory"
        fi
    done
fi

[[ $(stat -c '%u:%g' /) == 0:0 ]] || problem 'the image root must be owned by root:root'

for directory in "${required_dirs[@]}" /usr/local/man /var/run; do
    [[ -d $directory ]] || problem "missing directory $directory"
done
for directory in bin sbin lib; do
    [[ -L /$directory && /$directory -ef /usr/$directory ]] ||
        problem "/$directory must be a symlink to /usr/$directory for the merged /usr layout"
done
[[ -L /var/run && /var/run -ef /run ]] || problem '/var/run must be a symlink to /run in the Rastakware image'

# The booted guest creates /run/lock. Its compatibility link may dangle offline.
if [[ ! -d /var/lock ]]; then
    lock_target=$(readlink -- /var/lock || true)
    if [[ $mode == check-running || ( $lock_target != /run/lock && $lock_target != ../run/lock ) ]]; then
        problem 'missing /var/lock or its link to /run/lock'
    fi
fi

for directory in /tmp /var/tmp; do
    if [[ -d $directory && $(stat -Lc '%a' -- "$directory") != 1777 ]]; then
        problem "$directory must have mode 1777"
    fi
done

# Essential commands from FHS §§3.4 and 3.16, including external test and [.
for command in cat chgrp chmod chown cp date dd df dmesg echo false hostname kill ln login ls \
               mkdir mknod more mount mv ps pwd rm rmdir sed sh stty su sync true umount uname '[' test; do
    [[ -f /bin/$command && -x /bin/$command ]] || problem "missing executable /bin/$command"
done
[[ -f /sbin/shutdown && -x /sbin/shutdown ]] || problem 'missing executable /sbin/shutdown'
if [[ -x /usr/bin/cpp ]]; then
    [[ /lib/cpp -ef /usr/bin/cpp ]] || problem '/lib/cpp must refer to the installed C preprocessor'
fi
[[ -f /lib64/ld-linux-x86-64.so.2 && -x /lib64/ld-linux-x86-64.so.2 ]] ||
    problem 'missing x86-64 dynamic loader in /lib64'

shopt -s dotglob nullglob
for directory in /bin /sbin /usr/bin /usr/sbin; do
    for entry in "$directory"/*; do
        [[ ! -d $entry ]] || problem "unexpected directory $entry"
    done
done
for entry in /*; do
    case $entry in
        /bin|/boot|/dev|/etc|/home|/lib|/lib64|/media|/mnt|/opt|/proc|/root|/run|/sbin|/srv|/sys|/tmp|/usr|/var) ;;
        /lost+found) [[ -d $entry && ! -L $entry ]] || problem "unexpected root entry $entry" ;;
        *) problem "unexpected root entry $entry" ;;
    esac
done

if [[ $mode != prepare ]]; then
    for file in /etc/fstab /etc/passwd /etc/group; do
        [[ -s $file ]] || problem "missing or empty $file"
    done
fi

if [[ $mode == check-running ]]; then
    for device in /dev/{null,zero,tty}; do
        [[ -c $device ]] || problem "missing character device $device"
    done
    for mount in proc:proc sys:sysfs run:tmpfs; do
        directory=/${mount%%:*}
        type=${mount#*:}
        [[ $(findmnt -rn -o FSTYPE --mountpoint "$directory") == "$type" ]] ||
            problem "$directory must be mounted as $type"
    done
fi

(( errors == 0 )) || exit 1
printf 'Final image filesystem layout checks passed (%s).\n' "$mode"
printf 'Accepted FHS 3.0 §3.9 deviation: merged /lib exposes all of /usr/lib.\n'
GUEST
