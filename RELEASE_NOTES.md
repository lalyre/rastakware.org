# Rastakware GNU/Linux 0.1.0-alpha.1

**First public preview (`v0.1.0-alpha.1`).**

This preview provides a minimal x86-64 GNU/Linux system that boots to a text
console in QEMU using UEFI. It includes Linux `7.1.8-rastakware`, glibc `2.44`,
GCC `16.2.0`, systemd `261.2`, and GRUB `2.14`. The build follows Linux From
Scratch 13.1 (systemd).

## Release files

- `rastakware-0.1.0-alpha.1-x86_64.qcow2` is the bootable virtual disk.
- `rastakware-0.1.0-alpha.1-x86_64.qcow2.sha256` verifies the download.
- `rastakware-0.1.0-alpha.1-build-manifest.json` records the source versions,
  patches, kernel configuration, and build recipes.
- `rastakware-0.1.0-alpha.1-sources.tar` contains the upstream source archives,
  patches, kernel configuration, and tagged build recipes.
- `rastakware-0.1.0-alpha.1-licenses.tar.gz` contains upstream license files,
  copyright notices, and attribution. Full upstream archives are available
  alongside it in the source bundle.

## Boot the image

On Ubuntu, install QEMU and the OVMF firmware. The commands below use the
graphical QEMU window on an Ubuntu desktop or Ubuntu under WSLg.

```bash
sudo apt update && sudo apt install -y qemu-system-x86 qemu-system-gui ovmf
```

In the directory containing the downloaded files, verify the checksum and
start QEMU. The VM uses a working copy of the disk and its own UEFI variables.

```bash
(
    set -e
    image=rastakware-0.1.0-alpha.1-x86_64.qcow2
    vm_image=rastakware-0.1.0-alpha.1-vm.qcow2
    vm_vars=rastakware-0.1.0-alpha.1-vars.fd

    sha256sum --check "$image.sha256"
    if [[ ! -e $vm_image ]]; then
        cp --reflink=auto -- "$image" "$vm_image"
    fi
    if [[ ! -e $vm_vars ]]; then
        cp -- /usr/share/OVMF/OVMF_VARS_4M.fd "$vm_vars"
    fi

    qemu-system-x86_64 -machine q35 -m 4096 -smp 2 -display gtk \
        -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
        -drive "if=pflash,format=raw,file=$vm_vars" \
        -drive "file=$vm_image,if=virtio,format=qcow2" \
        -nic user,model=virtio-net-pci
)
```

At the `Rastakware first boot` prompt, select `us` for US QWERTY or `fr` for
French AZERTY. Choose passwords for `root` and `rastakware` when prompted.
At `rastakware login:`, sign in as `rastakware` with the password you just set.

## Test results

The release image passed the QCOW2 integrity and SHA-256 checks. A copy of
that image booted in QEMU on Ubuntu under WSL, prompted for new passwords,
and accepted a console login as `rastakware`. The VM mounted its ext4 root,
obtained an IPv4 address over DHCP, resolved DNS, and reported zero failed
systemd units. After a reboot, login worked again and `/var/lock` resolved
to the directory created at `/run/lock`.

## Known limitations

- This alpha targets x86-64 QEMU with UEFI, VirtIO storage and networking, and
  Secure Boot disabled. Tests so far cover this VM configuration.
- The preview provides a text console. A desktop, installer, and package
  manager are planned for later milestones.
- The merged `/usr` layout exposes all of `/usr/lib` through `/lib`. This is
  the documented deviation from FHS 3.0 §3.9.

See the [tagged README](https://github.com/lalyre/rastakware.org/blob/v0.1.0-alpha.1/README.md)
for the build instructions and project roadmap.
