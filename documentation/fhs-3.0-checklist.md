# FHS 3.0 checklist

## Audit dashboard

| Rastakware x86-64 preview | Result |
| --- | ---: |
| [Conforming](#verified-results) | 92 |
| [Nonconforming](#verified-results) | 1 |
| [Pending review](#pending-review) | 460 |
| [Not applicable](#not-applicable) | 13 |
| **Conformance among verified points** | **92/93 (98.9%)** |
| **Audit progress excluding known exclusions** | **93/553 (16.8%)** |

The conformance rate covers only the verified subset. Most results concern
path existence. The remaining records include conditional rules, recommendations
and explanatory text. Audit progress is provisional until those records have
been classified and the applicable requirements counted.

## Verified results

The [project status](../README.md#project-status) reports successful filesystem
checks in QEMU. The results below use the corresponding assertions in
[final-system.sh](../final-system.sh) and the [release tests](../RELEASE_NOTES.md#test-results).
For directories the verdict covers existence, for commands executability,
and for configuration files nonempty content. Descriptions identify the
intended role of each path. The checks do not establish command behavior
or configuration correctness.

### [3.2 Requirements](fhs-3.0.html#rootRequirements)

- ✅ `/bin` — Essential command binaries
- ✅ `/boot` — Static files of the boot loader
- ✅ `/dev` — Device files
- ✅ `/etc` — Host-specific system configuration
- ✅ `/lib` — Essential shared libraries and kernel modules
- ✅ `/media` — Mount point for removable media
- ✅ `/mnt` — Mount point for mounting a filesystem temporarily
- ✅ `/opt` — Add-on application software packages
- ✅ `/run` — Data relevant to running processes
- ✅ `/sbin` — Essential system binaries
- ✅ `/srv` — Data for services provided by this system
- ✅ `/tmp` — Temporary files
- ✅ `/usr` — Secondary hierarchy
- ✅ `/var` — Variable data

### [3.4.2 Requirements](fhs-3.0.html#binRequirements)

- ✅ There must be no subdirectories in /bin.
- ✅ `/bin/cat` — Utility to concatenate files to standard output
- ✅ `/bin/chgrp` — Utility to change file group ownership
- ✅ `/bin/chmod` — Utility to change file access permissions
- ✅ `/bin/chown` — Utility to change file owner and group
- ✅ `/bin/cp` — Utility to copy files and directories
- ✅ `/bin/date` — Utility to print or set the system data and time
- ✅ `/bin/dd` — Utility to convert and copy a file
- ✅ `/bin/df` — Utility to report filesystem disk space usage
- ✅ `/bin/dmesg` — Utility to print or control the kernel message buffer
- ✅ `/bin/echo` — Utility to display a line of text
- ✅ `/bin/false` — Utility to do nothing, unsuccessfully
- ✅ `/bin/hostname` — Utility to show or set the system's host name
- ✅ `/bin/kill` — Utility to send signals to processes
- ✅ `/bin/ln` — Utility to make links between files
- ✅ `/bin/login` — Utility to begin a session on the system
- ✅ `/bin/ls` — Utility to list directory contents
- ✅ `/bin/mkdir` — Utility to make directories
- ✅ `/bin/mknod` — Utility to make block or character special files
- ✅ `/bin/more` — Utility to page through text
- ✅ `/bin/mount` — Utility to mount a filesystem
- ✅ `/bin/mv` — Utility to move/rename files
- ✅ `/bin/ps` — Utility to report process status
- ✅ `/bin/pwd` — Utility to print name of current working directory
- ✅ `/bin/rm` — Utility to remove files or directories
- ✅ `/bin/rmdir` — Utility to remove empty directories
- ✅ `/bin/sed` — The &#96;sed' stream editor
- ✅ `/bin/sh` — POSIX compatible command shell
- ✅ `/bin/stty` — Utility to change and print terminal line settings
- ✅ `/bin/su` — Utility to change user ID
- ✅ `/bin/sync` — Utility to flush filesystem buffers
- ✅ `/bin/true` — Utility to do nothing, successfully
- ✅ `/bin/umount` — Utility to unmount file systems
- ✅ `/bin/uname` — Utility to print system information
- ✅ `/bin/[` exists as an external executable.
- ✅ `/bin/test` exists as an external executable.
- ✅ The [ and test commands must be placed together in either /bin or /usr/bin.

### [3.7.2 Requirements](fhs-3.0.html#requirements3)

- ✅ `/etc/opt` — Configuration for /opt

### [3.7.3 Specific Options](fhs-3.0.html#specificOptions5)

- ✅ `/etc/fstab` — Static information about filesystems (optional)
- ✅ `/etc/group` — User group file (optional)
- ✅ `/etc/passwd` — The password file (optional)

### [3.9.1 Purpose](fhs-3.0.html#purpose11)

- ❌ §3.9 limits /lib to essential libraries and kernel modules. The [merged layout](../RELEASE_NOTES.md#known-limitations) exposes all of `/usr/lib`.

### [3.16.2 Requirements](fhs-3.0.html#requirements8)

- ✅ There must be no subdirectories in /sbin.
- ✅ `/sbin/shutdown` — Command to bring the system down.

### [4.2 Requirements](fhs-3.0.html#usrRequirements)

- ✅ `/usr/bin` — Most user commands
- ✅ `/usr/lib` — Libraries
- ✅ `/usr/local` — Local hierarchy (empty after main installation)
- ✅ `/usr/sbin` — Non-vital system binaries
- ✅ `/usr/share` — Architecture-independent data

### [4.3 Specific Options](fhs-3.0.html#usrSpecificOptions)

- ✅ `/usr/include` — Header files included by C programs

### [4.4.2 Requirements](fhs-3.0.html#requirements9a)

- ✅ There must be no subdirectories in /usr/bin.

### [4.9.2 Requirements](fhs-3.0.html#requirements10)

- ✅ `/usr/local/bin` — Local binaries
- ✅ `/usr/local/etc` — Host-specific system configuration for local binaries
- ✅ `/usr/local/games` — Local game binaries
- ✅ `/usr/local/include` — Local C header files
- ✅ `/usr/local/lib` — Local libraries
- ✅ `/usr/local/man` — Local online manuals
- ✅ `/usr/local/sbin` — Local system binaries
- ✅ `/usr/local/share` — Local architecture-independent hierarchy
- ✅ `/usr/local/src` — Local source code

### [4.9.3 Specific Options](fhs-3.0.html#specificOptions14)

- ✅ `/usr/local/lib64` exists alongside `/lib64`.

### [4.10.2 Requirements](fhs-3.0.html#requirements10a)

- ✅ There must be no subdirectories in /usr/sbin.

### [4.11.2 Requirements](fhs-3.0.html#requirements11)

- ✅ `/usr/share/man` — Online manuals
- ✅ `/usr/share/misc` — Miscellaneous architecture-independent data

### [5.2 Requirements](fhs-3.0.html#varRequirements)

- ✅ `/var/cache` — Application cache data
- ✅ `/var/lib` — Variable state information
- ✅ `/var/local` — Variable data for /usr/local
- ✅ `/var/lock` — Lock files
- ✅ `/var/log` — Log files and directories
- ✅ `/var/opt` — Variable data for /opt
- ✅ `/var/run` — Data relevant to running processes
- ✅ `/var/spool` — Application spool data
- ✅ `/var/tmp` — Temporary files preserved between system reboots

### [5.8.2 Requirements](fhs-3.0.html#requirements13)

- ✅ `/var/lib/misc` — Miscellaneous state data

### [6.1.3 /dev : Devices and special files](fhs-3.0.html#devAnnex)

- ✅ /dev/null exists as a character device.
- ✅ /dev/zero exists as a character device.
- ✅ /dev/tty exists as a character device.

### [6.1.5 /proc : Kernel and process information virtual filesystem](fhs-3.0.html#procAnnex)

- ✅ proc is mounted at /proc.

### [6.1.7 /sys : Kernel and system information virtual filesystem](fhs-3.0.html#sysAnnex)

- ✅ sysfs is mounted at /sys.

## Pending review

Check each item against the linked [FHS 3.0](fhs-3.0.html) section.
For conditional items, establish whether the relevant subsystem is installed.
Move confirmed results to the binary checklist and document exclusions below.
Keep explanatory text with its rule when consolidating the register.

### [2 The Filesystem](fhs-3.0.html#filesystem)

- It is possible to define two independent distinctions among files: shareable vs. unshareable and variable vs. static.
- In general, files that differ in either of these respects should be located in different directories.
- This makes it easy to store files with different usage characteristics on different filesystems.
- Shareable files can be stored on one host and used on several others.
- Typically, however, not all files in the filesystem hierarchy are shareable and so each system has local storage containing at least its unshareable files.
- It is convenient if all the files a system requires that are stored on a foreign host can be made available by mounting one or a few directories from the foreign host.
- Static and variable files should be segregated because static files, unlike variable files, can be stored on read-only media and do not need to be backed up on the same schedule as variable files.

### [3.1 Purpose](fhs-3.0.html#rootPurpose)

- The contents of the root filesystem must be adequate to boot, restore, recover, and/or repair the system.
- To boot a system, enough software and data must be present on the root partition to mount other filesystems.
- This includes utilities, configuration, boot loader information, and other essential start-up data. /usr, /opt, and /var are designed such that they may be located on other partitions or filesystems.
- To enable recovery and/or repair of a system, those utilities needed by an experienced maintainer to diagnose and reconstruct a damaged system must be present on the root filesystem.
- To restore a system, those utilities needed to restore from system backups (on floppy, tape, etc.) must be present on the root filesystem.
- The minimum requirements for the root filesystem should be as small as reasonably possible, but no smaller.
- While many users may not want the extra complexity of a partitioned system, the option to keep the root small should be preserved for several reasons:
- These considerations must be balanced against the need for a minimally useful operating environment, for the sake of the boot process as well as in failure recovery situations.
- Applications must never create or require special files or subdirectories in the root directory.
- Other locations in the FHS hierarchy provide more than enough flexibility for any package.
- Distributions should not create new directories in the root hierarchy without extremely careful consideration of the consequences including for application portability.

### [3.3 Specific Options](fhs-3.0.html#rootSpecificOptions)

- **If applicable** `/home` — User home directories (optional)
- **If applicable** `/lib<qual>` — Alternate format essential shared libraries (optional)
- **If applicable** `/root` — Home directory for the root user (optional)

### [3.4.1 Purpose](fhs-3.0.html#binPurpose)

- /bin contains commands that may be used by both the system administrator and by users, but which are required when no other filesystems are mounted (e.g. in single user mode).
- It may also contain commands which are used indirectly by scripts.

### [3.4.2 Requirements](fhs-3.0.html#binRequirements)

- If /bin/sh is not the POSIX compatible shell command itself, it must be a hard or symbolic link to the real shell command.

### [3.4.3 Specific Options](fhs-3.0.html#specificOptions2)

- **If applicable** `/bin/csh` — The C shell (optional)
- **If applicable** `/bin/ed` — The &#96;ed' editor (optional)
- **If applicable** `/bin/tar` — The tar archiving utility (optional)
- **If applicable** `/bin/cpio` — The cpio archiving utility (optional)
- **If applicable** `/bin/gzip` — The GNU compression utility (optional)
- **If applicable** `/bin/gunzip` — The GNU uncompression utility (optional)
- **If applicable** `/bin/zcat` — The GNU uncompression utility (optional)
- **If applicable** `/bin/netstat` — The network statistics utility (optional)
- **If applicable** `/bin/ping` — The ICMP network test utility (optional)
- /bin/csh may be a symbolic link to /bin/tcsh or /usr/bin/tcsh.
- The tar, gzip and cpio commands have been added to make restoration of a system possible (provided that / is intact).
- Conversely, if no restoration from the root partition is ever expected, then these binaries might be omitted (e.g., a ROM chip root, mounting /usr through NFS).
- If restoration of a system is planned through the network, then ftp or tftp (along with everything necessary to get an ftp connection) must be available on the root partition.

### [3.5.1 Purpose](fhs-3.0.html#bootPurpose)

- This directory contains everything required for the boot process except configuration files not needed at boot time and the map installer.
- Thus /boot stores data that is used before the kernel begins executing user-mode programs.
- This may include saved master boot sectors and sector map files.
- Programs necessary to arrange for the boot loader to be able to boot a file must be placed in /sbin.
- Configuration files for boot loaders that are not required at boot time must be placed in /etc.

### [3.5.2 Specific Options](fhs-3.0.html#specificOptions3)

- The operating system kernel must be located in either / or /boot.
- Certain architectures may have other requirements for /boot related to limitations or expectations specific to that architecture.
- These requirements are not enumerated here; distributions are allowed to add requirements as needed to enable system startup on these architectures.

### [3.6.1 Purpose](fhs-3.0.html#devPurpose)

- The /dev directory is the location of special or device files.

### [3.6.2 Specific Options](fhs-3.0.html#specificOptions4)

- If it is possible that devices in /dev will need to be manually created, /dev must contain a command named MAKEDEV, which can create devices as needed.
- It may also contain a MAKEDEV.local for any local devices.
- If required, MAKEDEV must have provisions for creating any device that may be found on the system, not just those that a particular distribution installs.

### [3.7.1 Purpose](fhs-3.0.html#etcPurpose)

- The /etc hierarchy contains configuration files.
- A "configuration file" is a local file used to control the operation of a program; it must be static and cannot be an executable binary.
- It is recommended that files be stored in subdirectories of /etc rather than directly in /etc.

### [3.7.2 Requirements](fhs-3.0.html#requirements3)

- No binaries may be located under /etc.

### [3.7.3 Specific Options](fhs-3.0.html#specificOptions5)

- **If applicable** `/etc/X11` — Configuration for the X Window system (optional)
- **If applicable** `/etc/sgml` — Configuration for SGML (optional)
- **If applicable** `/etc/xml` — Configuration for XML (optional)
- **If applicable** `/etc/csh.login` — Systemwide initialization file for C shell logins (optional)
- **If applicable** `/etc/exports` — NFS filesystem access control list (optional)
- **If applicable** `/etc/ftpusers` — FTP daemon user access control list (optional)
- **If applicable** `/etc/gateways` — File which lists gateways for routed (optional)
- **If applicable** `/etc/gettydefs` — Speed and terminal settings used by getty (optional)
- **If applicable** `/etc/host.conf` — Resolver configuration file (optional)
- **If applicable** `/etc/hosts` — Static information about host names (optional)
- **If applicable** `/etc/hosts.allow` — Host access file for TCP wrappers (optional)
- **If applicable** `/etc/hosts.deny` — Host access file for TCP wrappers (optional)
- **If applicable** `/etc/hosts.equiv` — List of trusted hosts for rlogin, rsh, rcp (optional)
- **If applicable** `/etc/hosts.lpd` — List of trusted hosts for lpd (optional)
- **If applicable** `/etc/inetd.conf` — Configuration file for inetd (optional)
- **If applicable** `/etc/inittab` — Configuration file for init (optional)
- **If applicable** `/etc/issue` — Pre-login message and identification file (optional)
- **If applicable** `/etc/ld.so.conf` — List of extra directories to search for shared libraries (optional)
- **If applicable** `/etc/motd` — Post-login message of the day file (optional)
- **If applicable** `/etc/mtab` — Dynamic information about filesystems (optional)
- **If applicable** `/etc/mtools.conf` — Configuration file for mtools (optional)
- **If applicable** `/etc/networks` — Static information about network names (optional)
- **If applicable** `/etc/printcap` — The lpd printer capability database (optional)
- **If applicable** `/etc/profile` — Systemwide initialization file for sh shell logins (optional)
- **If applicable** `/etc/protocols` — IP protocol listing (optional)
- **If applicable** `/etc/resolv.conf` — Resolver configuration file (optional)
- **If applicable** `/etc/rpc` — RPC protocol listing (optional)
- **If applicable** `/etc/securetty` — TTY access control for root login (optional)
- **If applicable** `/etc/services` — Port names for network services (optional)
- **If applicable** `/etc/shells` — Pathnames of valid login shells (optional)
- **If applicable** `/etc/syslog.conf` — Configuration file for syslogd (optional)
- mtab does not fit the static nature of /etc: it is excepted for historical reasons.

### [3.7.4.1 Purpose](fhs-3.0.html#purpose7)

- Host-specific configuration files for add-on application software packages must be installed within the directory /etc/opt/&lt;subdir&gt;, where &lt;subdir&gt; is the name of the subtree in /opt where the static data from that package is stored.

### [3.7.4.2 Requirements](fhs-3.0.html#requirements4)

- No structure is imposed on the internal arrangement of /etc/opt/&lt;subdir&gt;.
- If a configuration file must reside in a different location in order for the package or system to function properly, it may be placed in a location other than /etc/opt/&lt;subdir&gt;.

### [3.7.5.1 Purpose](fhs-3.0.html#purpose8)

- /etc/X11 is the location for all X11 host-specific configuration.
- This directory is necessary to allow local control if /usr is mounted read only.

### [3.7.5.2 Specific Options](fhs-3.0.html#specificOptions6)

- **If applicable** `/etc/X11/xorg.conf` — The configuration file for X.org versions 7 and later (optional)
- **If applicable** `/etc/X11/Xmodmap` — Global X11 keyboard modification file (optional)
- Subdirectories of /etc/X11 may include those for xdm and for any other programs (some window managers, for example) that need them.

### [3.7.6.1 Purpose](fhs-3.0.html#purpose9)

- Generic configuration files defining high-level parameters of the SGML systems are installed here.
- Files with names \*.conf indicate generic configuration files.
- File with names \*.cat are the DTD-specific centralized catalogs, containing references to all other catalogs needed to use the given DTD.
- The super catalog file catalog references all the centralized catalogs.

### [3.7.7.1 Purpose](fhs-3.0.html#id-1.5.8.8.2)

- Generic configuration files defining high-level parameters of the XML systems are installed here.
- Files with names \*.conf indicate generic configuration files.
- The super catalog file catalog references all the centralized catalogs.

### [3.8.1 Purpose](fhs-3.0.html#purpose10)

- /home is a fairly standard concept, but it is clearly a site-specific filesystem.
- The setup will differ from host to host.
- Therefore, no program should assume any specific location for a home directory, rather it should query for it.

### [3.8.2 Requirements](fhs-3.0.html#requirements4a)

- User specific configuration files for applications are stored in the user's home directory in a file that starts with the '.' character (a "dot file").
- If an application needs to create more than one dot file then they should be placed in a subdirectory with a name starting with a '.' character, (a "dot directory").
- In this case the configuration files should not start with the '.' character.

### [3.9.2 Requirements](fhs-3.0.html#requirements5)

- At least one of each of the following filename patterns are required (they may be files, or symbolic links):
- `/lib/libc.so.*` — The dynamically-linked C library (optional)
- `/lib/ld*` — The execution time linker/loader (optional)
- **If applicable** If a C preprocessor is installed, /lib/cpp must be a reference to it, for historical reasons.

### [3.9.3 Specific Options](fhs-3.0.html#specificOptions7)

- **If applicable** `/lib/modules` — Loadable kernel modules (optional)

### [3.10.1 Purpose](fhs-3.0.html#purpose12)

- There may be one or more variants of the /lib directory on systems which support more than one binary format requiring separate libraries.

### [3.10.2 Requirements](fhs-3.0.html#requirements6)

- If one or more of these directories exist, the requirements for their contents are the same as the normal /lib directory, except that /lib&lt;qual&gt;/cpp is not required.

### [3.11.1 Purpose](fhs-3.0.html#purposeMediaMountPoint)

- This directory contains subdirectories which are used as mount points for removable media such as floppy disks, cdroms and zip disks.

### [3.11.2 Specific Options](fhs-3.0.html#specificOptionsMediaMount)

- **If applicable** `/media/floppy` — Floppy drive (optional)
- **If applicable** `/media/cdrom` — CD-ROM drive (optional)
- **If applicable** `/media/cdrecorder` — CD writer (optional)
- **If applicable** `/media/zip` — Zip drive (optional)
- On systems where more than one device exists for mounting a certain type of media, mount directories can be created by appending a digit to the name of those available above starting with '0', but the unqualified name must also exist.

### [3.12.1 Purpose](fhs-3.0.html#purpose13)

- This directory is provided so that the system administrator may temporarily mount a filesystem as needed.
- The content of this directory is a local issue and should not affect the manner in which any program is run.
- This directory must not be used by installation programs: a suitable temporary directory not in use by the system must be used instead.

### [3.13.1 Purpose](fhs-3.0.html#purpose14)

- /opt is reserved for the installation of add-on application software packages.
- A package to be installed in /opt must locate its static files in a separate /opt/&lt;package&gt; or /opt/&lt;provider&gt; directory tree, where &lt;package&gt; is a name that describes the software package and &lt;provider&gt; is the provider's LANANA registered name.

### [3.13.2 Requirements](fhs-3.0.html#requirements7)

- `/opt/<package>` — Static package objects
- `/opt/<provider>` — LANANA registered provider name
- The directories /opt/bin, /opt/doc, /opt/include, /opt/info, /opt/lib, and /opt/man are reserved for local system administrator use.
- Packages may provide "front-end" files intended to be placed in (by linking or copying) these reserved directories by the local system administrator, but must function normally in the absence of these reserved directories.
- Programs to be invoked by users must be located in the directory /opt/&lt;package&gt;/bin or under the /opt/&lt;provider&gt; hierarchy.
- If the package includes UNIX manual pages, they must be located in /opt/&lt;package&gt;/share/man or under the /opt/&lt;provider&gt; hierarchy, and the same substructure as /usr/share/man must be used.
- Package files that are variable (change in normal operation) must be installed in /var/opt.
- See the section on /var/opt for more information.
- Host-specific configuration files must be installed in /etc/opt.
- See the section on /etc for more information.
- No other package files may exist outside the /opt, /var/opt, and /etc/opt hierarchies except for those package files that must reside in specific locations within the filesystem tree in order to function properly.
- For example, device lock files must be placed in /var/lock and devices must be located in /dev.
- Distributions may install and otherwise manage software in /opt under an appropriately registered subdirectory.
- Generally, all data required to support a package on a system must be present within /opt/&lt;package&gt;, including files intended to be copied into /etc/opt/&lt;package&gt; and /var/opt/&lt;package&gt; as well as reserved directories in /opt.

### [3.14.1 Purpose](fhs-3.0.html#purpose15)

- The root account's home directory may be determined by developer or local preference, but this is the recommended default location.

### [3.15.1 Purpose](fhs-3.0.html#runPurpose)

- This directory contains system information data describing the system since it was booted.
- Files under this directory must be cleared (removed or truncated as appropriate) at the beginning of the boot process.
- The purposes of this directory were once served by /var/run.
- In general, programs may continue to use /var/run to fulfill the requirements set out for /run for the purposes of backwards compatibility.
- Programs which have migrated to use /run should cease their usage of /var/run, except as noted in the section on /var/run.
- Programs may have a subdirectory of /run; this is encouraged for programs that use more than one run-time file.
- Users may also have a subdirectory of /run, although care must be taken to appropriately limit access rights to prevent unauthorized use of /run itself and other subdirectories.

### [3.15.2 Requirements](fhs-3.0.html#runRequirements)

- Process identifier (PID) files, which were originally placed in /etc, must be placed in /run.
- The naming convention for PID files is &lt;program-name&gt;.pid.
- For example, the crond PID file is named /run/crond.pid.
- The internal format of PID files remains unchanged.
- The file must consist of the process identifier in ASCII-encoded decimal, followed by a newline character.
- For example, if crond was process number 25, /run/crond.pid would contain three characters: two, five, and newline.
- Programs that read PID files should be somewhat flexible in what they accept; i.e., they should ignore extra whitespace, leading zeroes, absence of the trailing newline, or additional lines in the PID file.
- Programs that create PID files should use the simple specification located in the above paragraph.
- System programs that maintain transient UNIX-domain sockets must place them in this directory or an appropriate subdirectory as outlined above.

### [3.16.1 Purpose](fhs-3.0.html#purpose16)

- Utilities used for system administration (and other root-only commands) are stored in /sbin, /usr/sbin, and /usr/local/sbin. /sbin contains binaries essential for booting, restoring, recovering, and/or repairing the system in addition to the binaries in /bin.
- Programs executed after /usr is known to be mounted (when there are no problems) are generally placed into /usr/sbin.
- Locally-installed system administration programs should be placed into /usr/local/sbin.

### [3.16.3 Specific Options](fhs-3.0.html#specificOptions8)

- **If applicable** `/sbin/fastboot` — Reboot the system without checking the disks (optional)
- **If applicable** `/sbin/fasthalt` — Stop the system without checking the disks (optional)
- **If applicable** `/sbin/fdisk` — Partition table manipulator (optional)
- **If applicable** `/sbin/fsck` — File system check and repair utility (optional)
- **If applicable** `/sbin/fsck.*` — File system check and repair utility for a specific filesystem (optional)
- **If applicable** `/sbin/getty` — The getty program (optional)
- **If applicable** `/sbin/halt` — Command to stop the system (optional)
- **If applicable** `/sbin/ifconfig` — Configure a network interface (optional)
- **If applicable** `/sbin/init` — Initial process (optional)
- **If applicable** `/sbin/mkfs` — Command to build a filesystem (optional)
- **If applicable** `/sbin/mkfs.*` — Command to build a specific filesystem (optional)
- **If applicable** `/sbin/mkswap` — Command to set up a swap area (optional)
- **If applicable** `/sbin/reboot` — Command to reboot the system (optional)
- **If applicable** `/sbin/route` — IP routing table utility (optional)
- **If applicable** `/sbin/swapon` — Enable paging and swapping (optional)
- **If applicable** `/sbin/swapoff` — Disable paging and swapping (optional)
- **If applicable** `/sbin/update` — Daemon to periodically flush filesystem buffers (optional)

### [3.17.1 Purpose](fhs-3.0.html#purpose16a)

- /srv contains site-specific data which is served by this system.
- The methodology used to name subdirectories of /srv is unspecified as there is currently no consensus on how this should be done.
- One method for structuring data under /srv is by protocol, eg. ftp, rsync, www, and cvs.
- On large systems it can be useful to structure /srv by administrative context, such as /srv/physics/www, /srv/compsci/cvs, etc.
- This setup will differ from host to host.
- Therefore, no program should rely on a specific subdirectory structure of /srv existing or data necessarily being stored in /srv.
- However /srv should always exist on FHS compliant systems and should be used as the default location for such data.
- Distributions must take care not to remove locally placed files in these directories without administrator permission.

### [3.18.1 Purpose](fhs-3.0.html#purpose17)

- The /tmp directory must be made available for programs that require temporary files.
- Programs must not assume that any files or directories in /tmp are preserved between invocations of the program.
- Although data stored in /tmp may be deleted in a site-specific manner, it is recommended that files and directories located in /tmp be deleted whenever the system is booted.

### [4.1 Purpose](fhs-3.0.html#purpose18)

- /usr is the second major section of the filesystem. /usr is shareable, read-only data.
- That means that /usr should be shareable between various FHS-compliant hosts and must not be written to.
- Any information that is host-specific or varies with time is stored elsewhere.
- Large software packages must not use a direct subdirectory under the /usr hierarchy.

### [4.3 Specific Options](fhs-3.0.html#usrSpecificOptions)

- **If applicable** `/usr/games` — Games and educational binaries (optional)
- **If applicable** `/usr/libexec` — Binaries run by other programs (optional)
- **If applicable** `/usr/lib<qual>` — Alternate Format Libraries (optional)
- **If applicable** `/usr/src` — Source code (optional)
- /usr/spool -&gt; /var/spool
- /usr/tmp -&gt; /var/tmp
- /usr/spool/locks -&gt; /var/lock
- Once a system no longer requires any one of the above symbolic links, the link may be removed, if desired.

### [4.4.1 Purpose](fhs-3.0.html#purpose20)

- This is the primary directory of executable commands on the system.

### [4.4.3 Specific Options](fhs-3.0.html#specificOptions11)

- **If applicable** `/usr/bin/perl` — The Practical Extraction and Report Language (optional)
- **If applicable** `/usr/bin/python` — The Python interpreted language (optional)
- **If applicable** `/usr/bin/tclsh` — Simple shell containing Tcl interpreter (optional)
- **If applicable** `/usr/bin/wish` — Simple Tcl/Tk windowing shell (optional)
- **If applicable** `/usr/bin/expect` — Program for interactive dialog (optional)
- In many executable scripts, the interpreter to be invoked to execute the script is specified using #!path_to_interpreter on the first line of a script.
- To make such scripts portable among different systems, it is advantageous to standardize the interpreter locations.
- The shell interpreter is already fixed in /bin by this specification, but interpreters for Perl, Python, Tcl and expect may be installed in various places.
- The locations specified here may be implemented as symbolic links to the physical location of the interpreters.

### [4.5.1 Purpose](fhs-3.0.html#purpose21)

- This is where all of the system's general-use include files for the C programming language should be placed.

### [4.5.2 Specific Options](fhs-3.0.html#specificOptions12)

- **If applicable** `/usr/include/bsd` — BSD compatibility include files (optional)

### [4.6.1 Purpose](fhs-3.0.html#purpose22)

- /usr/lib includes object files and libraries.
- On some systems, it may also include internal binaries that are not intended to be executed directly by users or shell scripts.
- Applications may use a single subdirectory under /usr/lib.
- If an application uses a subdirectory, all architecture-dependent data exclusively used by the application must be placed within that subdirectory.

### [4.6.2 Specific Options](fhs-3.0.html#specificOptions13)

- For historical reasons, /usr/lib/sendmail must be a symbolic link which resolves to the sendmail-compatible command provided by the system's mail transfer agent, if the latter exists.

### [4.7.1 Purpose](fhs-3.0.html#usrlibexecPurpose)

- /usr/libexec includes internal binaries that are not intended to be executed directly by users or shell scripts.
- Applications may use a single subdirectory under /usr/libexec.
- Applications which use /usr/libexec in this way must not also use /usr/lib to store internal binaries, though they may use /usr/lib for the other purposes documented here.

### [4.8.1 Purpose](fhs-3.0.html#purpose23)

- /usr/lib&lt;qual&gt; performs the same role as /usr/lib for an alternate binary format, except that the symbolic links /usr/lib&lt;qual&gt;/sendmail and /usr/lib&lt;qual&gt;/X11 are not required.

### [4.9.1 Purpose](fhs-3.0.html#purpose24)

- The /usr/local hierarchy is for use by the system administrator when installing software locally.
- It needs to be safe from being overwritten when the system software is updated.
- It may be used for programs and data that are shareable amongst a group of hosts, but not found in /usr.
- Locally installed software must be placed within /usr/local rather than /usr unless it is being installed to replace or upgrade software in /usr.

### [4.9.2 Requirements](fhs-3.0.html#requirements10)

- No other directories, except those listed below, may be in /usr/local after first installing a FHS-compliant system.

### [4.9.3 Specific Options](fhs-3.0.html#specificOptions14)

- /usr/local/etc may be a symbolic link to /etc/local.
- Note that /usr/etc is still not allowed: programs in /usr should place configuration files in /etc.
- **If applicable** Check /usr/local/share/color when /usr/share/color exists.

### [4.9.4 /usr/local/share : Local architecture-independent hierarchy](fhs-3.0.html#usrLocalShare)

- The requirements for the contents of this directory are the same as for /usr/share.

### [4.10.1 Purpose](fhs-3.0.html#purpose25)

- This directory contains any non-essential binaries used exclusively by the system administrator.
- System administration programs that are required for system repair, system recovery, mounting /usr, or other essential functions must be placed in /sbin instead.

### [4.11.1 Purpose](fhs-3.0.html#purpose26)

- The /usr/share hierarchy is for all read-only architecture independent data files.
- This hierarchy is intended to be shareable among all architecture platforms of a given OS; thus, for example, a site with i386, Alpha, and PPC platforms might maintain a single /usr/share directory that is centrally-mounted.
- Note, however, that /usr/share is generally not intended to be shared by different OSes or by different releases of the same OS.
- Any program or package which contains or requires data that doesn't need to be modified should store that data in /usr/share (or /usr/local/share, if installed locally).
- It is recommended that a subdirectory be used in /usr/share for this purpose.
- Applications using a single file may use /usr/share/misc.
- Game data stored in /usr/share/games must be purely static data.
- Any modifiable files, such as score files, game play logs, and so forth, should be placed in /var/games.

### [4.11.3 Specific Options](fhs-3.0.html#specificOptions15)

- **If applicable** `/usr/share/color` — Color management information (optional)
- **If applicable** `/usr/share/dict` — Word lists (optional)
- **If applicable** `/usr/share/doc` — Miscellaneous documentation (optional)
- **If applicable** `/usr/share/games` — Static data files for /usr/games (optional)
- **If applicable** `/usr/share/info` — Primary directory for GNU Info system (optional)
- **If applicable** `/usr/share/locale` — Locale information (optional)
- **If applicable** `/usr/share/nls` — Message catalogs for Native language support (optional)
- **If applicable** `/usr/share/ppd` — Printer definitions (optional)
- **If applicable** `/usr/share/sgml` — SGML data (optional)
- **If applicable** `/usr/share/terminfo` — Directories for terminfo database (optional)
- **If applicable** `/usr/share/tmac` — troff macros not distributed with groff (optional)
- **If applicable** `/usr/share/xml` — XML data (optional)
- **If applicable** `/usr/share/zoneinfo` — Timezone information and configuration (optional)
- It is recommended that application-specific, architecture-independent directories be placed here.
- Such directories include groff, perl, ghostscript, texmf, and kbd (Linux) or syscons (BSD).
- They may, however, be placed in /usr/lib for backwards compatibility, at the distributor's discretion.
- Similarly, a /usr/lib/games hierarchy may be used in addition to the /usr/share/games hierarchy if the distributor wishes to place some game data there.

### [4.11.4.1 Purpose](fhs-3.0.html#colorManagementPurpose)

- This directory is the home for ICC color management files installed by the system.

### [4.11.4.2 Specific Options](fhs-3.0.html#colorManagementSpecificOptions)

- **If applicable** `/usr/share/color/icc` — ICC color profiles (optional)
- The top-level directory /usr/share/color must not contain any files; all files should be in subdirectories of /usr/share/color.

### [4.11.5.1 Purpose](fhs-3.0.html#purpose27)

- This directory is the home for word lists on the system; Traditionally this directory contains only the English words file, which is used by look(1) and various spelling programs. words may use either American or British spelling.

### [4.11.5.2 Specific Options](fhs-3.0.html#specificOptions16)

- **If applicable** `/usr/share/dict/words` — List of English words (optional)
- Sites that require both American and British spelling may link words to ­/usr/share/dict/american-english or ­/usr/share/dict/british-english.
- Word lists for other languages may be added using the English name for that language, e.g., /usr/share/dict/french, /usr/share/dict/danish, etc.
- These should, if possible, use a character set based on Unicode, with the UTF-8 character set being the preferred option.
- Other word lists must be included here, if present.

### [4.11.6.1 Purpose](fhs-3.0.html#purpose28)

- This section details the organization for manual pages throughout the system, including /usr/share/man.
- Also refer to the section on /var/cache/man.
- The primary &lt;mandir&gt; of the system is /usr/share/man. /usr/share/man contains manual information for commands and data under the / and /usr filesystems.
- Manual pages are stored in &lt;mandir&gt;/&lt;locale&gt;/man&lt;section&gt;/&lt;arch&gt;.
- An explanation of &lt;mandir&gt;, &lt;locale&gt;, &lt;section&gt;, and &lt;arch&gt; is given below.

### [4.11.6.2 Specific Options](fhs-3.0.html#specificOptions17)

- **If applicable** `/usr/share/man/<locale>/man1` — User programs (optional)
- **If applicable** `/usr/share/man/<locale>/man2` — System calls (optional)
- **If applicable** `/usr/share/man/<locale>/man3` — Library calls (optional)
- **If applicable** `/usr/share/man/<locale>/man4` — Special files (optional)
- **If applicable** `/usr/share/man/<locale>/man5` — File formats (optional)
- **If applicable** `/usr/share/man/<locale>/man6` — Games (optional)
- **If applicable** `/usr/share/man/<locale>/man7` — Miscellaneous (optional)
- **If applicable** `/usr/share/man/<locale>/man8` — System administration (optional)
- The component &lt;section&gt; describes the manual section.
- Provisions must be made in the structure of /usr/share/man to support manual pages which are written in different (or multiple) languages.
- These provisions must take into account the storage and reference of these manual pages.
- Relevant factors include language (including geographical-based differences), and character code set.
- This naming of language subdirectories of /usr/share/man is based on Appendix E of the POSIX 1003.1 standard which describes the locale identification string — the most well-accepted method to describe a cultural environment.
- &lt;language&gt;[_&lt;territory&gt;][.&lt;character-set&gt;][,&lt;version&gt;]
- The &lt;language&gt; field must be taken from ISO 639 (a code for the representation of names of languages).
- It must be two characters wide and specified with lowercase letters only.
- The &lt;territory&gt; field must be the two-letter code of ISO 3166 (a specification of representations of countries), if possible. (Most people are familiar with the two-letter codes used for the country codes in email addresses.) It must be two characters wide and specified with uppercase letters only.
- The &lt;character-set&gt; field must represent the standard describing the character set.
- If the ­&lt;character-set&gt; field is just a numeric specification, the number represents the number of the international standard describing the character set.
- It is recommended that this be a numeric representation if possible (ISO standards, especially), not include additional punctuation symbols, and that any letters be in lowercase.
- A parameter specifying a &lt;version&gt; of the profile may be placed after the ­&lt;character-set&gt; field, delimited by a comma.
- This may be used to discriminate between different cultural needs; for instance, dictionary order versus a more systems-oriented collating order.
- This standard recommends not using the &lt;version&gt; field, unless it is necessary.
- Systems which use a unique language and code set for all manual pages may omit the &lt;locale&gt; substring and store all manual pages in &lt;mandir&gt;.
- For example, systems which only have English manual pages coded with ASCII, may store manual pages (the man&lt;section&gt; directories) directly in /usr/share/man. (That is the traditional circumstance and arrangement, in fact.)
- Countries for which there is a well-accepted standard character code set may omit the ­&lt;character-set&gt; field, but it is strongly recommended that it be included, especially for countries with several competing standards.
- Similarly, provision must be made for manual pages which are architecture-dependent, such as documentation on device-drivers or low-level system administration commands.
- These must be placed under an &lt;arch&gt; directory in the appropriate man&lt;section&gt; directory; for example, a man page for the i386 ctrlaltdel(8) command might be placed in /usr/share/man/&lt;locale&gt;/man8/i386/ctrlaltdel.8.
- Manual pages for commands and data under /usr/local are stored in /usr/local/man or /usr/local/share/man.
- All manual page hierarchies in the system must have the same structure as /usr/share/man, as this structure is expected by commands which consume manual page content.
- The cat page sections (cat&lt;section&gt;) containing formatted manual page entries are also found within subdirectories of &lt;mandir&gt;/&lt;locale&gt;, but are not required nor may they be distributed in lieu of nroff source manual pages.
- The numbered sections "1" through "8" are traditionally defined.
- In general, the file name for manual pages located within a particular section end with .&lt;section&gt;.
- In addition, some large sets of application-specific manual pages have an additional suffix appended to the manual page filename.
- For example, the MH mail handling system manual pages must have mh appended to all MH manuals.
- All X Window System manual pages must have an x appended to the filename.

### [4.11.7 /usr/share/misc : Miscellaneous architecture-independent data](fhs-3.0.html#usrShareMisc)

- This directory contains miscellaneous architecture-independent files which don't require a separate subdirectory under /usr/share.

### [4.11.7.1 Specific Options](fhs-3.0.html#specificOptions18)

- **If applicable** `/usr/share/misc/ascii` — ASCII character set table (optional)
- **If applicable** `/usr/share/misc/termcap` — Terminal capability database (optional)
- **If applicable** `/usr/share/misc/termcap.db` — Terminal capability database (optional)
- Other (application-specific) files may appear here, but a distributor may place them in /usr/lib at their discretion.

### [4.11.8.1 Purpose](fhs-3.0.html#usrshareppdPurpose)

- /usr/share/ppd contains PostScript Printer Definition (PPD) files, which are used as descriptions of printer drivers by many print systems.
- PPD files may be placed in this directory, or in a subdirectory.

### [4.11.9.1 Purpose](fhs-3.0.html#purpose29)

- /usr/share/sgml contains architecture-independent files used by SGML applications, such as ordinary catalogs (not the centralized ones, see /etc/sgml), DTDs, entities, or style sheets.

### [4.11.9.2 Specific Options](fhs-3.0.html#specificOptions19)

- **If applicable** `/usr/share/sgml/docbook` — docbook DTD (optional)
- **If applicable** `/usr/share/sgml/tei` — tei DTD (optional)
- **If applicable** `/usr/share/sgml/html` — html DTD (optional)
- **If applicable** `/usr/share/sgml/mathml` — mathml DTD (optional)
- Other files that are not specific to a given DTD may reside in their own subdirectory.

### [4.11.10.1 Purpose](fhs-3.0.html#id-1.6.12.11.2)

- /usr/share/xml contains architecture-independent files used by XML applications, such as ordinary catalogs (not the centralized ones, see /etc/sgml), DTDs, entities, or style sheets.

### [4.11.10.2 Specific Options](fhs-3.0.html#id-1.6.12.11.3)

- **If applicable** `/usr/share/xml/docbook` — docbook XML DTD (optional)
- **If applicable** `/usr/share/xml/xhtml` — XHTML DTD (optional)
- **If applicable** `/usr/share/xml/mathml` — MathML DTD (optional)

### [4.12.1 Purpose](fhs-3.0.html#purpose30)

- Source code may be placed in this subdirectory, only for reference purposes.

### [5.1 Purpose](fhs-3.0.html#purpose31)

- /var contains variable data files.
- This includes spool directories and files, administrative and logging data, and transient and temporary files.
- Some portions of /var are not shareable between different systems.
- For instance, /var/log, /var/lock, and /var/run.
- Other portions may be shared, notably /var/mail, /var/cache/man, /var/cache/fonts, and /var/spool/news.
- /var is specified here in order to make it possible to mount /usr read-only.
- Everything that once went into /usr that is written to during system operation (as opposed to installation and software maintenance) must be in /var.
- If /var cannot be made a separate partition, it is often preferable to move /var out of the root partition and into the /usr partition. (This is sometimes done to reduce the size of the root partition or when space runs low in the root partition.) However, /var must not be linked to /usr because this makes separation of /usr and /var more difficult and is likely to create a naming conflict.
- Instead, link /var to /usr/var.
- Applications must generally not add directories to the top level of /var.
- Such directories should only be added if they have some system-wide implication, and in consultation with the FHS mailing list.

### [5.2 Requirements](fhs-3.0.html#varRequirements)

- Several directories are &#96;reserved' in the sense that they must not be used arbitrarily by some new application, since they would conflict with historical and/or local practice.
- Reserve /var/backups for historical or local use.
- Reserve /var/cron for historical or local use.
- Reserve /var/msgs for historical or local use.
- Reserve /var/preserve for historical or local use.

### [5.3 Specific Options](fhs-3.0.html#varSpecificOptions)

- **If applicable** `/var/account` — Process accounting logs (optional)
- **If applicable** `/var/crash` — System crash dumps (optional)
- **If applicable** `/var/games` — Variable game data (optional)
- **If applicable** `/var/mail` — User mailbox files (optional)
- **If applicable** `/var/yp` — Network Information Service (NIS) database files (optional)

### [5.4.1 Purpose](fhs-3.0.html#purpose32)

- This directory holds the current active process accounting log and the composite process usage data (as used in some UNIX-like systems by lastcomm and sa).

### [5.5.1 Purpose](fhs-3.0.html#purpose33)

- /var/cache is intended for cached data from applications.
- Such data is locally generated as a result of time-consuming I/O or calculation.
- The application must be able to regenerate or restore the data.
- Unlike /var/spool, the cached files can be deleted without data loss.
- The data must remain valid between invocations of the application and rebooting the system.
- Files located under /var/cache may be expired in an application specific manner, by the system administrator, or both.
- The application must always be able to recover from manual deletion of these files (generally because of a disk space shortage).
- No other requirements are made on the data format of the cache directories.

### [5.5.2 Specific Options](fhs-3.0.html#specificOptions21)

- **If applicable** `/var/cache/fonts` — Locally-generated fonts (optional)
- **If applicable** `/var/cache/man` — Locally-formatted manual pages (optional)
- **If applicable** `/var/cache/www` — WWW proxy or cache data (optional)
- **If applicable** `/var/cache/<package>` — Package specific cache data (optional)

### [5.5.3.1 Purpose](fhs-3.0.html#purpose34)

- The directory /var/cache/fonts should be used to store any dynamically-created fonts.
- In particular, all of the fonts which are automatically generated by mktexpk must be located in appropriately-named subdirectories of /var/cache/fonts.

### [5.5.3.2 Specific Options](fhs-3.0.html#specificOptions22)

- Other dynamically created fonts may also be placed in this tree, under appropriately-named subdirectories of /var/cache/fonts.

### [5.5.4.1 Purpose](fhs-3.0.html#purpose35)

- This directory provides a standard location for sites that provide a read-only /usr partition, but wish to allow caching of locally-formatted man pages.
- Sites that mount /usr as writable (e.g., single-user installations) may choose not to use /var/cache/man and may write formatted man pages into the cat&lt;section&gt; directories in /usr/share/man directly.
- We recommend that most sites use one of the following options instead:
- Preformat all manual pages alongside the unformatted versions.
- Allow no caching of formatted man pages, and require formatting to be done each time a man page is brought up.
- Allow local caching of formatted man pages in /var/cache/man.
- The structure of /var/cache/man needs to reflect both the fact of multiple man page hierarchies and the possibility of multiple language support.
- Given an unformatted manual page that normally appears in &lt;path&gt;/man/&lt;locale&gt;/man&lt;section&gt;, the directory to place formatted man pages in is /var/cache/man/&lt;catpath&gt;/&lt;locale&gt;/cat&lt;section&gt;, where &lt;catpath&gt; is derived from &lt;path&gt; by removing any leading usr and/or trailing share pathname components. (Note that the &lt;locale&gt; component may be missing.)
- Man pages written to /var/cache/man may eventually be transferred to the appropriate preformatted directories in the source man hierarchy or expired; likewise formatted man pages in the source man hierarchy may be expired if they are not accessed for a period of time.
- If preformatted manual pages come with a system on read-only media (a CD-ROM, for instance), they must be installed in the source man hierarchy (e.g. /usr/share/man/cat&lt;section&gt;). /var/cache/man is reserved as a writable cache for formatted manual pages.

### [5.6.1 Purpose](fhs-3.0.html#purpose36)

- This directory holds system crash dumps.
- As of the date of this release of the standard, system crash dumps were not supported under Linux but may be supported by other systems which may comply with the FHS.

### [5.7.1 Purpose](fhs-3.0.html#purpose37)

- Any variable data relating to games in /usr should be placed here. /var/games should hold the variable data previously found in /usr; static data, such as help text, level descriptions, and so on, must remain elsewhere, such as /usr/share/games.

### [5.8.1 Purpose](fhs-3.0.html#purpose38)

- This hierarchy holds state information pertaining to an application or the system.
- State information is data that programs modify while they run, and that pertains to one specific host.
- Users must never need to modify files in /var/lib to configure a package's operation, and the specific file hierarchy used to store the data must not be exposed to regular users.
- State information is generally used to preserve the condition of an application (or a group of inter-related applications) between invocations and between different instances of the same application.
- State information should generally remain valid after a reboot, should not be logging output, and should not be spooled data.
- An application (or a group of inter-related applications) must use a subdirectory of /var/lib for its data.
- There is one required subdirectory, /var/lib/misc, which is intended for state files that don't need a subdirectory; the other subdirectories should only be present if the application in question is included in the distribution.
- /var/lib/&lt;name&gt; is the location that must be used for all distribution packaging support.
- Different distributions may use different names, of course.

### [5.8.3 Specific Options](fhs-3.0.html#specificOptions23)

- **If applicable** `/var/lib/<editor>` — Editor backup files and state (optional)
- **If applicable** `/var/lib/<pkgtool>` — Packaging support files (optional)
- **If applicable** `/var/lib/<package>` — State data for packages and subsystems (optional)
- **If applicable** `/var/lib/color` — Color management information (optional)
- **If applicable** `/var/lib/hwclock` — State directory for hwclock (optional)
- **If applicable** `/var/lib/xdm` — X display manager variable data (optional)

### [5.8.4.1 Purpose](fhs-3.0.html#purpose39)

- These directories contain saved files generated by any unexpected termination of an editor (e.g., elvis, jove, nvi).
- Other editors may not require a directory for crash-recovery files, but may require a well-defined place to store other information while the editor is running.
- This information should be stored in a subdirectory under /var/lib (for example, GNU Emacs would place lock files in /var/lib/emacs/lock).
- Future editors may require additional state information beyond crash-recovery files and lock files — this information should also be placed under /var/lib/&lt;editor&gt;.
- Editor-specific lock files are usually quite different from the device or resource lock files that are stored in /var/lock and, hence, are stored under /var/lib.

### [5.8.5.1 Purpose](fhs-3.0.html#varlibcolorPurpose)

- This directory is the home for ICC color management files installed dynamically.
- This directory shall be laid out using the same rules as the /usr/share/color directory.

### [5.8.6.1 Purpose](fhs-3.0.html#purpose40)

- This directory contains the file /var/lib/hwclock/adjtime.

### [5.8.7.1 Purpose](fhs-3.0.html#purpose41)

- This directory contains variable data not placed in a subdirectory in /var/lib.
- An attempt should be made to use relatively unique names in this directory to avoid namespace conflicts.

### [5.9.1 Purpose](fhs-3.0.html#purpose42)

- Lock files should be stored within the /var/lock directory structure.
- Lock files for devices and other resources shared by multiple applications, such as the serial device lock files that were originally found in either /usr/spool/locks or /usr/spool/uucp, must now be stored in /var/lock.
- The naming convention which must be used is "LCK.." followed by the base name of the device.
- For example, to lock /dev/ttyS0 the file "LCK..ttyS0" would be created.
- The format used for the contents of such lock files must be the HDB UUCP lock file format.
- The HDB format is to store the process identifier (PID) as a ten byte ASCII decimal number, with a trailing newline.
- For example, if process 1230 holds a lock file, it would contain the eleven characters: space, space, space, space, space, space, one, two, three, zero, and newline.

### [5.10.1 Purpose](fhs-3.0.html#purpose43)

- This directory contains miscellaneous log files.
- Most logs must be written to this directory or an appropriate subdirectory.

### [5.10.2 Specific Options](fhs-3.0.html#specificOptions24)

- **If applicable** `/var/log/lastlog` — record of last login of each user
- **If applicable** `/var/log/messages` — system messages from syslogd
- **If applicable** `/var/log/wtmp` — record of all logins and logouts

### [5.11.1 Purpose](fhs-3.0.html#purpose44)

- The mail spool must be accessible through /var/mail and the mail spool files must take the form &lt;username&gt;.
- User mailbox files in this location must be stored in the standard UNIX mailbox format.

### [5.12.1 Purpose](fhs-3.0.html#purpose45)

- Variable data of the packages in /opt must be installed in /var/opt/&lt;subdir&gt;, where &lt;subdir&gt; is the name of the subtree in /opt where the static data from an add-on software package is stored, except where superseded by another file in /etc.
- No structure is imposed on the internal arrangement of /var/opt/&lt;subdir&gt;.

### [5.13.2 Requirements](fhs-3.0.html#requirements14)

- In general, the requirements for /run shall also apply to /var/run.
- It is valid to implement /var/run as a symlink to /run.
- The utmp file, which stores information about who is currently using the system, is located in this directory.
- Programs should not access both /var/run and /run directly, except to access /var/run/utmp.

### [5.14.1 Purpose](fhs-3.0.html#purpose47)

- /var/spool contains data which is awaiting some kind of later processing.
- Data in /var/spool represents work to be done in the future (by a program, user, or administrator); often data is deleted after it has been processed.

### [5.14.2 Specific Options](fhs-3.0.html#specificOptions25)

- **If applicable** `/var/spool/lpd` — Printer spool directory (optional)
- **If applicable** `/var/spool/mqueue` — Outgoing mail queue (optional)
- **If applicable** `/var/spool/news` — News spool directory (optional)
- **If applicable** `/var/spool/rwho` — Rwhod files (optional)
- **If applicable** `/var/spool/uucp` — Spool directory for UUCP (optional)

### [5.14.3.1 Purpose](fhs-3.0.html#purpose48)

- The lock file for lpd, lpd.lock, must be placed in /var/spool/lpd.
- It is suggested that the lock file for each printer be placed in the spool directory for that specific printer and named lock.

### [5.14.3.2 Specific Options](fhs-3.0.html#specificOptions26)

- **If applicable** `/var/spool/lpd/printer` — Spools for a specific printer (optional)

### [5.14.4.1 Purpose](fhs-3.0.html#purpose49)

- This directory holds the rwhod information for other systems on the local net.

### [5.15.1 Purpose](fhs-3.0.html#purpose50)

- The /var/tmp directory is made available for programs that require temporary files or directories that are preserved between system reboots.
- Therefore, data stored in /var/tmp is more persistent than data in /tmp.
- Files and directories located in /var/tmp must not be deleted when the system is booted.
- Although data stored in /var/tmp is typically deleted in a site-specific manner, it is recommended that deletions occur at a less frequent interval than /tmp.

### [5.16.1 Purpose](fhs-3.0.html#purpose51)

- Variable data for the Network Information Service (NIS), formerly known as the Sun Yellow Pages (YP), must be placed in this directory.

### [6.1.1 / : Root directory](fhs-3.0.html#rootDirectory)

- On Linux systems, if the kernel is located in /, we recommend using the names vmlinux or vmlinuz, which have been used in recent Linux kernel source packages.

### [6.1.2 /bin : Essential user command binaries (for use by all users)](fhs-3.0.html#binAnnex)

- **If applicable** /bin/setserial

### [6.1.3 /dev : Devices and special files](fhs-3.0.html#devAnnex)

- All data written to this device is discarded.
- A read from this device will return an EOF condition.
- This device is a source of zeroed out data.
- All data written to this device is discarded.
- A read from this device will return as many bytes containing the value zero as was requested.
- This device is a synonym for the controlling terminal of a process.
- Once this device is opened, all reads and writes will behave as if the actual controlling terminal device had been opened.

### [6.1.4 /etc : Host-specific system configuration](fhs-3.0.html#etcAnnex)

- **If applicable** /etc/lilo.conf

### [6.1.6 /sbin : Essential system binaries](fhs-3.0.html#sbinAnnex)

- Linux systems place commands relating to filesystem maintenance and boot loader management into /sbin.
- **If applicable** /sbin/ldconfig
- **If applicable** /sbin/sln
- **If applicable** /sbin/ssync
- Static ln (sln) and static sync (ssync) are useful when things go wrong.
- The primary use of sln (to repair incorrect symlinks in /lib after a poorly orchestrated upgrade) is no longer a major concern now that the ldconfig program (usually located in /usr/sbin) exists and can act as a guiding hand in upgrading the dynamic libraries.
- Static sync is useful in some emergency situations.
- Note that these need not be statically linked versions of the standard ln and sync, but may be.
- The ldconfig binary is optional for /sbin since a site may choose to run ldconfig at boot time, rather than only when upgrading the shared libraries. (It's not clear whether or not it is advantageous to run ldconfig on each boot.) Even so, some people like ldconfig around for the following (all too common) situation:
- **If applicable** /sbin/ctrlaltdel
- **If applicable** /sbin/kbdrate
- So as to cope with the fact that some keyboards come up with such a high repeat rate as to be unusable, kbdrate may be installed in /sbin on some systems.
- Since the default action in the kernel for the Ctrl-Alt-Del key combination is an instant hard reboot, it is generally advisable to disable the behavior before mounting the root filesystem in read-write mode.
- Some init suites are able to disable Ctrl-Alt-Del, but others may require the ctrlaltdel program, which may be installed in /sbin on those systems.

### [6.1.7 /sys : Kernel and system information virtual filesystem](fhs-3.0.html#sysAnnex)

- Check that sysfs is mounted at /sys.

### [6.1.10 /var/spool/cron : cron and at jobs](fhs-3.0.html#varSpoolCronAnnex)

- This directory contains the variable data for the cron and at programs.

## Not applicable

[Rastakware uses glibc](../README.md#project-status). The Linux annex limits
the header links in section 6.1.8 to non-glibc systems and the source tree
guidance in section 6.1.9 to older Linux libc releases. Both groups are
excluded from the two rates.

### [6.1.8 /usr/include : Header files included by C programs](fhs-3.0.html#usrIncludeAnnex)

- These symbolic links are required if a C or C++ compiler is installed and only for systems not based on glibc.
- /usr/include/asm -&gt; /usr/src/linux/include/asm-&lt;arch&gt;
- /usr/include/linux -&gt; /usr/src/linux/include/linux

### [6.1.9 /usr/src : Source code](fhs-3.0.html#usrSrcAnnex)

- For systems based on glibc, there are no specific guidelines for this directory.
- For systems based on Linux libc revisions prior to glibc, the following guidelines and rationale apply:
- The only source code that should be placed in a specific location is the Linux kernel source code.
- It is located in /usr/src/linux.
- If a C or C++ compiler is installed, but the complete Linux kernel source code is not installed, then the include files from the kernel source code must be located in these directories:
- /usr/src/linux/include/asm-&lt;arch&gt;
- /usr/src/linux/include/linux
- &lt;arch&gt; is the name of the system architecture.
- /usr/src/linux may be a symbolic link to a kernel source code tree.
- It is important that the kernel include files be located in /usr/src/linux and not in /usr/include so there are no problems when system administrators upgrade their kernel version for the first time.
