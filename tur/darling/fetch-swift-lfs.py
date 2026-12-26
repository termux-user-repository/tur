#!/usr/bin/env python3
"""Fetch real Git LFS objects for darling-swift using the Git LFS Batch API."""

import hashlib
import json
import os
import sys
import urllib.request

LFS_HEADER = b"version https://git-lfs.github.com/spec/v1"
BATCH_URL = "https://github.com/darlinghq/darling-swift.git/info/lfs/objects/batch"


def main(swift_dir: str) -> None:
    pointers = []
    for name in sorted(os.listdir(swift_dir)):
        if not name.endswith(".dylib"):
            continue
        path = os.path.join(swift_dir, name)
        if os.path.islink(path) or not os.path.isfile(path):
            continue
        if os.path.getsize(path) > 1024:
            continue
        raw = open(path, "rb").read()
        if not raw.startswith(LFS_HEADER):
            continue
        oid = None
        size = None
        for line in raw.decode("utf-8").splitlines():
            if line.startswith("oid sha256:"):
                oid = line.split(":", 1)[1].strip()
            elif line.startswith("size "):
                size = int(line.split(" ", 1)[1].strip())
        if not oid or size is None:
            sys.exit(f"Invalid LFS pointer: {path}")
        pointers.append((path, oid, size))

    if not pointers:
        print("No Git LFS pointers found in", swift_dir)
        return

    print(f"Fetching {len(pointers)} Git LFS objects for darling-swift...")
    req = urllib.request.Request(
        BATCH_URL,
        data=json.dumps({
            "operation": "download",
            "transfers": ["basic"],
            "objects": [{"oid": oid, "size": size} for _, oid, size in pointers],
        }).encode("utf-8"),
        headers={
            "Accept": "application/vnd.git-lfs+json",
            "Content-Type": "application/vnd.git-lfs+json",
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = json.loads(resp.read().decode("utf-8"))

    by_oid = {obj["oid"]: obj for obj in data["objects"]}
    for path, oid, expected_size in pointers:
        obj = by_oid.get(oid)
        if not obj or "error" in obj or "actions" not in obj:
            sys.exit(f"LFS batch error for {path} ({oid}): {obj}")
        dl = obj["actions"]["download"]
        dl_req = urllib.request.Request(dl["href"], headers=dl.get("header", {}))
        tmp_path = path + ".lfs-tmp"
        h = hashlib.sha256()
        total = 0
        with urllib.request.urlopen(dl_req, timeout=120) as r, open(tmp_path, "wb") as out:
            while chunk := r.read(65536):
                out.write(chunk)
                h.update(chunk)
                total += len(chunk)
        if total != expected_size or h.hexdigest() != oid:
            os.remove(tmp_path)
            sys.exit(
                f"LFS verification failed for {path}: "
                f"size {total}/{expected_size}, sha256 {h.hexdigest()}/{oid}"
            )
        os.replace(tmp_path, path)
    print(f"Downloaded and verified {len(pointers)} Git LFS objects.")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "src/external/swift")
