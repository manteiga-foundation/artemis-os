#!/usr/bin/env python3
"""Fetch the three official live image parts, or join local copies with --offline."""
import argparse
import hashlib
import os
import sys
import tempfile
import urllib.request
from pathlib import Path

IMAGE = 'artemis-os-g3-live-aarch64.iso'
BASE = 'https://github.com/manteiga-foundation/artemis-os/releases/download/generation-3/'
SHA256 = '6df9db919bf58d263469a2ba1689b81f9fde2ab60d35b1cad22f17add32ef7db'
PARTS = ('a', 'b', 'c')


def parts(offline):
    for suffix in PARTS:
        name = f'{IMAGE}.part-{suffix}'
        print('Reading' if offline else 'Downloading', name, flush=True)
        yield open(name, 'rb') if offline else urllib.request.urlopen(BASE + name, timeout=120)


def assemble(output, streams, expected):
    if output.exists() or output.is_symlink():
        raise FileExistsError(f'{output} already exists; choose an empty directory')
    digest = hashlib.sha256()
    with tempfile.TemporaryDirectory(dir=output.parent) as work:
        partial = Path(work) / 'image.tmp'
        with partial.open('wb') as dest:
            for stream in streams:
                with stream:
                    while block := stream.read(1024 * 1024):
                        digest.update(block)
                        dest.write(block)
        if digest.hexdigest() != expected:
            raise ValueError('SHA-256 mismatch. Check every part before retrying.')
        # Same filesystem, no partially visible file and no overwrite on a race.
        os.link(partial, output)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--offline', action='store_true', help='read the parts from this directory')
    args = parser.parse_args()
    try:
        assemble(Path(IMAGE), parts(args.offline), SHA256)
    except (OSError, ValueError) as error:
        sys.exit(str(error))
    print('Verified:', Path(IMAGE).resolve(), SHA256)
