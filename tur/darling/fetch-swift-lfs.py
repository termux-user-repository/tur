#!/usr/bin/env python3
"""Fetch real Git LFS objects for darling submodules using the Git LFS Batch API."""

import configparser
import hashlib
import json
import os
import subprocess
import sys
import urllib.request

LFS_HEADER = b"version https://git-lfs.github.com/spec/v1"


def lfs_batch_urls(repo_dir: str) -> list[str]:
    urls: list[str] = []
    lfsconfig = os.path.join(repo_dir, ".lfsconfig")
    if os.path.isfile(lfsconfig):
        cfg = configparser.ConfigParser()
        cfg.read(lfsconfig, encoding="utf-8")
        lfs_url = cfg.get("lfs", "url", fallback="").strip().rstrip("/")
        if lfs_url:
            urls.append(f"{lfs_url}/objects/batch")
    try:
        origin = subprocess.check_output(
            ["git", "-C", repo_dir, "remote", "get-url", "origin"],
            text=True,
            stderr=subprocess.DEVNULL,
        ).strip().rstrip("/")
        if origin:
            if not origin.endswith(".git"):
                origin += ".git"
            urls.append(f"{origin}/info/lfs/objects/batch")
    except subprocess.CalledProcessError:
        pass
    return urls


def find_pointers(root_dir: str) -> list[tuple[str, str, int]]:
    pointers = []
    for dirpath, dirnames, filenames in os.walk(root_dir):
        dirnames[:] = sorted(d for d in dirnames if d != ".git")
        for name in sorted(filenames):
            path = os.path.join(dirpath, name)
            if os.path.islink(path) or not os.path.isfile(path):
                continue
            if os.path.getsize(path) > 1024:
                continue
            with open(path, "rb") as f:
                raw = f.read()
            if not raw.startswith(LFS_HEADER):
                continue
            oid = None
            size = None
            for line in raw.decode("utf-8", errors="replace").splitlines():
                if line.startswith("oid sha256:"):
                    oid = line.split(":", 1)[1].strip()
                elif line.startswith("size "):
                    size = int(line.split(" ", 1)[1].strip())
            if oid and size is not None:
                pointers.append((path, oid, size))
    return pointers


def fetch_batch(batch_url: str, pointers: list[tuple[str, str, int]]) -> dict:
    req = urllib.request.Request(
        batch_url,
        data=json.dumps({
            "operation": "download",
            "transfers": ["basic"],
            "objects": [{"oid": oid, "size": size} for _, oid, size in pointers],
        }).encode("utf-8"),
        headers={
            "Accept": "application/vnd.git-lfs+json",
            "Content-Type": "application/vnd.git-lfs+json",
            "User-Agent": "git-lfs/3.0",
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    return {obj["oid"]: obj for obj in data["objects"]}


def main(repo_dir: str, batch_url: str | None = None) -> None:
    pointers = find_pointers(repo_dir)
    if not pointers:
        return

    candidate_urls = [batch_url] if batch_url else lfs_batch_urls(repo_dir)
    if not candidate_urls:
        sys.exit(f"No Git LFS batch URL found for {repo_dir}")

    last_err = None
    by_oid = None
    used_url = None
    for url in candidate_urls:
        try:
            res = fetch_batch(url, pointers)
            if all(
                oid in res and "error" not in res[oid] and "actions" in res[oid]
                for _, oid, _ in pointers
            ):
                by_oid = res
                used_url = url
                break
            last_err = f"{url} returned incomplete/error objects"
        except Exception as e:
            last_err = f"{url}: {e}"

    if by_oid is None:
        sys.exit(f"Failed to resolve Git LFS objects for {repo_dir}: {last_err}")

    print(f"Fetching {len(pointers)} Git LFS objects for {repo_dir} ({used_url})...")
    for path, oid, expected_size in pointers:
        dl = by_oid[oid]["actions"]["download"]
        dl_req = urllib.request.Request(dl["href"], headers=dl.get("header", {}))
        tmp_path = path + ".lfs-tmp"
        h = hashlib.sha256()
        total = 0
        with urllib.request.urlopen(dl_req, timeout=180) as r, open(tmp_path, "wb") as out:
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
    print(f"Downloaded and verified {len(pointers)} Git LFS objects in {repo_dir}.")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        main("src/external/swift")
    else:
        main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else None)
