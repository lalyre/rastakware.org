#!/usr/bin/env bash
set -euo pipefail

if (( EUID != 0 )) || [[ $# != 2 ]]; then
    printf 'Usage: sudo bash %s BUILD_ROOT OUTPUT.qcow2\n' "${0##*/}" >&2
    exit 2
fi

repo=$(dirname -- "$(realpath -e -- "$0")")
build_root=$(realpath -e -- "$1")
output_dir=$(realpath -e -- "$(dirname -- "$2")")
output="$output_dir/$(basename -- "$2")"
release=7.1.8-rastakware
if [[ $build_root -ef / || ! -f $build_root/boot/vmlinuz-$release ||
      ! -x $build_root/usr/sbin/grub-install || -e $output || -L $output ]]; then
    printf 'Use the completed Rastakware build root and a new output file.\n' >&2
    exit 1
fi

if [[ ! -r $repo/final-system.sh ]] ||
   ! bash "$repo/final-system.sh" --help | grep -Fq ' stage-preview '; then
    printf 'Use prepare-preview.sh with final-system.sh from the same updated checkout.\n' >&2
    exit 1
fi

for tool in qemu-img qemu-nbd sfdisk mkfs.vfat mkfs.ext4 rsync; do
    command -v "$tool" >/dev/null
done

modprobe nbd
exec 9>/run/lock/rastakware-preview
flock -n 9
disk=/dev/nbd0
if [[ $(blockdev --getsize64 "$disk") != 0 ]]; then
    printf '%s is in use. Detach the development image first.\n' "$disk" >&2
    exit 1
fi

work=$(mktemp -d -- "$output_dir/.rastakware-preview.XXXXXXXX")
guest="$work/root"
connected=false
cleanup() {
    if mountpoint -q "$guest"; then
        umount --recursive -- "$guest" || return
    fi
    if "$connected"; then
        qemu-nbd --disconnect "$disk" || return
    fi
    rm -f -- "$work/disk.qcow2" "$work/export.qcow2"
    rmdir -- "$guest" "$work"
}
trap cleanup EXIT

mkdir -- "$guest"
qemu-img create -f qcow2 "$work/disk.qcow2" 16G
qemu-nbd --connect="$disk" "$work/disk.qcow2"
connected=true
timeout 10s bash -c 'until [[ $(< /sys/class/block/nbd0/size) -gt 0 ]]; do sleep 0.1; done'
sfdisk "$disk" <<'PARTITIONS'
label: gpt
size=512MiB, type=U
type=L
PARTITIONS
timeout 10s bash -c 'until [[ -b /dev/nbd0p1 && -b /dev/nbd0p2 ]]; do sleep 0.1; done'
mkfs.vfat -F 32 -n RASTAKWARE "${disk}p1"
mkfs.ext4 -L rastakware-root "${disk}p2"
mount "${disk}p2" "$guest"
mkdir -p -- "$guest/boot/efi"
mount "${disk}p1" "$guest/boot/efi"
bash "$repo/final-system.sh" stage-preview "$build_root" "$guest"
for database in shadow gshadow; do
    if [[ -f $build_root/etc/$database ]]; then
        install -m 0600 /dev/null "$guest/etc/$database"
        awk -F: 'BEGIN { OFS=FS } { $2="!"; print }' "$build_root/etc/$database" >"$guest/etc/$database"
    fi
done

root_uuid=$(blkid -s UUID -o value "${disk}p2")
root_partuuid=$(blkid -s PARTUUID -o value "${disk}p2")
esp_uuid=$(blkid -s UUID -o value "${disk}p1")
mount --bind /dev "$guest/dev"
mount -t proc proc "$guest/proc"
mount -t sysfs sysfs "$guest/sys"

chroot "$guest" /usr/bin/env -i PATH=/usr/bin:/usr/sbin HOME=/root \
    /bin/bash -seu -- "$root_uuid" "$root_partuuid" "$esp_uuid" "$release" <<'GUEST'
for account in tester rastakware; do
    if id "$account" >/dev/null 2>&1; then
        userdel -r "$account"
    fi
done
awk -F: '$2 !~ /^[!*]/ { print "Account still has a credential: " $1 > "/dev/stderr"; failed=1 } END { exit failed }' /etc/shadow
rm -f -- /etc/shadow- /etc/gshadow-
install -m 0444 /dev/null /etc/machine-id

printf '%s\n' rastakware >/etc/hostname
printf '%s\n' LANG=C.UTF-8 >/etc/locale.conf
printf '%s\n' KEYMAP=us >/etc/vconsole.conf
ln -sfT /usr/share/zoneinfo/UTC /etc/localtime
printf '127.0.0.1 localhost\n127.0.1.1 rastakware\n::1 localhost\n' >/etc/hosts
printf 'UUID=%s / ext4 defaults 0 1\nUUID=%s /boot/efi vfat umask=0077 0 0\n' "$1" "$3" >/etc/fstab
install -d /etc/systemd/network /usr/libexec/rastakware
printf '[Match]\nType=ether\n\n[Network]\nDHCP=ipv4\n' >/etc/systemd/network/20-wired.network
ln -sfT ../run/systemd/resolve/stub-resolv.conf /etc/resolv.conf

cat >/usr/libexec/rastakware/first-login <<'SETUP'
#!/usr/bin/bash
set -eu

printf '\nRastakware first boot\n\n'
read -r -p 'Console keyboard [us, fr] (default us): ' keymap
case ${keymap:-us} in
    us|fr) keymap=${keymap:-us} ;;
    *) printf 'Choose us or fr.\n' >&2; exit 1 ;;
esac
loadkeys "$keymap"
printf 'KEYMAP=%s\n' "$keymap" >/etc/vconsole.conf

if ! id rastakware >/dev/null 2>&1; then
    useradd -m -s /bin/bash rastakware
fi
for account in root rastakware; do
    printf '\nChoose a password for %s.\n' "$account"
    until passwd "$account"; do
        printf 'Try again.\n'
    done
done
install -d -m 0755 /var/lib/rastakware
touch /var/lib/rastakware/console-ready
SETUP
chmod 0755 /usr/libexec/rastakware/first-login

cat >/etc/systemd/system/rastakware-first-login.service <<'UNIT'
[Unit]
Description=Set up the Rastakware console accounts
Before=getty@tty1.service
ConditionPathExists=!/var/lib/rastakware/console-ready

[Service]
Type=oneshot
ExecStart=/usr/libexec/rastakware/first-login
StandardInput=tty-force
StandardOutput=tty
StandardError=tty
TTYPath=/dev/tty1
Restart=on-failure
RestartSec=1s

[Install]
WantedBy=multi-user.target
UNIT
systemctl --root=/ enable systemd-networkd.service systemd-resolved.service rastakware-first-login.service

grub-install --target=x86_64-efi --efi-directory=/boot/efi --removable --no-nvram
cat >/boot/grub/grub.cfg <<GRUB
set timeout=3
menuentry 'Rastakware GNU/Linux' {
    search --no-floppy --fs-uuid --set=root $1
    linux /boot/vmlinuz-$4 root=PARTUUID=$2 ro
}
GRUB
grub-script-check /boot/grub/grub.cfg
test -f /boot/efi/EFI/BOOT/BOOTX64.EFI
GUEST

umount --recursive -- "$guest"
qemu-nbd --disconnect "$disk"
connected=false
qemu-img convert -c -O qcow2 "$work/disk.qcow2" "$work/export.qcow2"
qemu-img check -f qcow2 "$work/export.qcow2"
chown -- "${SUDO_UID:-0}:${SUDO_GID:-0}" "$work/export.qcow2"
ln -- "$work/export.qcow2" "$output"
printf 'Prepared image: %s\n' "$output"
