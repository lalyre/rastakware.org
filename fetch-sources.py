#!/usr/bin/env python3
"""Fetch and verify the LFS 13.1 and Rastakware supplemental sources."""

import argparse
import csv
import hashlib
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from urllib.parse import urlsplit


REPO = Path(__file__).resolve().parent
CHECKSUM_URL = "https://www.linuxfromscratch.org/lfs/downloads/13.1-systemd/md5sums"
BOOTSTRAP_PACKAGES = ("binutils", "gcc", "linux", "glibc", "gmp", "mpfr", "mpc")
SUPPLEMENTAL_SHA256 = {
    "schily-2024-03-21.tar.bz2": "76db022e450c1791a00e69780b55d18a2e3fc39b5ff870996433f87312032024",
}


def read_inventory(filename):
    with (REPO / filename).open(encoding="utf-8", newline="") as manifest:
        return {name: (version, url) for name, version, url in csv.reader(manifest, delimiter=";")}


def filename_from_url(url):
    return urlsplit(url).path.rsplit("/", 1)[-1]


def download(url, destination):
    subprocess.run(["curl", "--fail", "--silent", "--show-error", "--location",
                    "--output", str(destination), "--", url], check=True)


def checksum_matches(path, expected, algorithm):
    if not path.is_file():
        return False
    digest = hashlib.new(algorithm)
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest() == expected


def fetch_verified(url, destination, expected, cache, algorithm):
    if checksum_matches(destination, expected, algorithm):
        return

    with tempfile.NamedTemporaryFile(dir=destination.parent, delete=False) as pending:
        temporary = Path(pending.name)
    try:
        cached_file = cache / destination.name if cache is not None else None
        if cached_file is not None and checksum_matches(cached_file, expected, algorithm):
            shutil.copyfile(cached_file, temporary)
        else:
            download(url, temporary)
        if not checksum_matches(temporary, expected, algorithm):
            raise ValueError("checksum mismatch for {}".format(destination.name))
        temporary.replace(destination)
    finally:
        if temporary.exists():
            temporary.unlink()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stage", choices=("bootstrap", "system"))
    parser.add_argument("destination", type=Path)
    parser.add_argument("cache", type=Path, nargs="?", help="reuse verified files from this directory")
    args = parser.parse_args()

    toolchain = read_inventory("toolchain.csv")
    patches = read_inventory("patches.csv")
    if args.stage == "bootstrap":
        glibc_version, _ = toolchain["glibc"]
        selected = [toolchain[name] for name in BOOTSTRAP_PACKAGES]
        selected += [patches["glibc-fhs-1"], patches["glibc-{}-upstream_fixes-1".format(glibc_version)]]
    else:
        system = read_inventory("system.csv")
        selected = list(toolchain.values()) + list(system.values()) + list(patches.values())
    urls = {filename_from_url(url): url for _, url in selected}

    args.destination.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=args.destination) as work:
        manifest = Path(work) / "md5sums"
        download(CHECKSUM_URL, manifest)
        checksums = {name.lstrip("*"): md5 for md5, name in
                     (line.split() for line in manifest.read_text(encoding="utf-8").splitlines() if line.strip())}
        if args.stage == "bootstrap":
            missing = urls.keys() - checksums.keys()
            filenames = urls
        else:
            missing = checksums.keys() - urls.keys()
            filenames = checksums
        if args.stage == "system":
            missing |= SUPPLEMENTAL_SHA256.keys() - urls.keys()
        if not checksums or missing:
            raise ValueError("CSV inventory and LFS checksums disagree: {}".format(
                ", ".join(sorted(missing)) or "empty LFS manifest"))

        for name in filenames:
            url, expected = urls[name], checksums[name]
            fetch_verified(url, args.destination / name, expected, args.cache, "md5")
            print("{}: OK".format(name), flush=True)
        if args.stage == "system":
            for name, expected in SUPPLEMENTAL_SHA256.items():
                fetch_verified(urls[name], args.destination / name, expected, args.cache, "sha256")
                print("{}: OK".format(name), flush=True)
        manifest.replace(args.destination / "md5sums")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, subprocess.CalledProcessError) as error:
        sys.exit("fetch-sources: {}".format(error))
