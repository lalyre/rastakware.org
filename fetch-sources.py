#!/usr/bin/env python3
"""Fetch the Rastakware source inventory and verify it against LFS 13.1."""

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


def read_inventory(filename):
    with (REPO / filename).open(encoding="utf-8", newline="") as manifest:
        return {name: (version, url) for name, version, url in csv.reader(manifest, delimiter=";")}


def filename_from_url(url):
    return urlsplit(url).path.rsplit("/", 1)[-1]


def download(url, destination):
    subprocess.run(["curl", "--fail", "--silent", "--show-error", "--location",
                    "--output", str(destination), "--", url], check=True)


def md5_matches(path, expected):
    if not path.is_file():
        return False
    digest = hashlib.md5()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest() == expected


def fetch_verified(url, destination, expected, cache):
    if md5_matches(destination, expected):
        return

    with tempfile.NamedTemporaryFile(dir=destination.parent, delete=False) as pending:
        temporary = Path(pending.name)
    try:
        cached_file = cache / destination.name if cache is not None else None
        if cached_file is not None and md5_matches(cached_file, expected):
            shutil.copyfile(cached_file, temporary)
        else:
            download(url, temporary)
        if not md5_matches(temporary, expected):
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
        if not checksums or missing:
            raise ValueError("CSV inventory and LFS checksums disagree: {}".format(
                ", ".join(sorted(missing)) or "empty LFS manifest"))

        for name in filenames:
            url, expected = urls[name], checksums[name]
            fetch_verified(url, args.destination / name, expected, args.cache)
            print("{}: OK".format(name), flush=True)
        manifest.replace(args.destination / "md5sums")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, subprocess.CalledProcessError) as error:
        sys.exit("fetch-sources: {}".format(error))
