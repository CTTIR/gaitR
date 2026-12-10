"""Extract only C3D members from a dataset archive into a separate data directory.

Usage: python validation/unpack_c3d.py ARCHIVE.zip DESTINATION_DIRECTORY
The source archive is never modified. Existing members are verified by CRC/size.
"""
import argparse
import csv
from pathlib import Path, PurePosixPath
import shutil
import zipfile
import zlib


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("archive", type=Path)
    p.add_argument("destination", type=Path)
    args = p.parse_args()
    root = args.destination.resolve()
    root.mkdir(parents=True, exist_ok=True)
    rows = []
    with zipfile.ZipFile(args.archive) as z:
        members = [x for x in z.infolist() if x.filename.lower().endswith(".c3d")]
        for entry in members:
            name = PurePosixPath(entry.filename)
            if name.is_absolute() or ".." in name.parts:
                raise ValueError(f"Unsafe archive member: {entry.filename}")
            target = root.joinpath(*name.parts)
            if not target.resolve().is_relative_to(root):
                raise ValueError(f"Destination escapes selected directory: {entry.filename}")
            target.parent.mkdir(parents=True, exist_ok=True)
            if target.exists():
                crc = 0
                with target.open("rb") as handle:
                    while chunk := handle.read(1024 * 1024):
                        crc = zlib.crc32(chunk, crc)
                if target.stat().st_size != entry.file_size or crc != entry.CRC:
                    raise ValueError(f"Existing member differs: {target}")
            else:
                temporary = target.with_suffix(target.suffix + ".partial")
                with z.open(entry) as src, temporary.open("wb") as dst:
                    shutil.copyfileobj(src, dst, 1024 * 1024)
                temporary.rename(target)
            rows.append(dict(member=entry.filename, bytes=entry.file_size, zip_crc32=f"{entry.CRC:08x}"))
    with (root / "archive-members.csv").open("w") as handle:
        writer = csv.DictWriter(handle, fieldnames=["member", "bytes", "zip_crc32"])
        writer.writeheader()
        writer.writerows(rows)
    print(f"Verified {len(rows)} C3D files in {root}")


if __name__ == "__main__":
    main()
