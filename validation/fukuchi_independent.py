"""Independent type-4 force audit using ezc3d, with deterministic sample exports.

Usage: python validation/fukuchi_independent.py DATA_DIRECTORY OUTPUT_DIRECTORY
Requires numpy and ezc3d (tested with ezc3d 1.7.2). Inputs are read only.
"""
import argparse
import csv
import hashlib
import json
from pathlib import Path

import ezc3d
import numpy as np


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("data", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    metadata_path = args.data / "c3d_with_events" / "WBDSinfo.csv"
    with metadata_path.open() as handle:
        metadata = {row["FileName"]: row for row in csv.DictReader(handle)}
    references = {p.name: p for p in (args.data / "ascii").rglob("*grf.txt")}
    rows, samples = [], []
    for path in sorted((args.data / "c3d_with_events").glob("*walkT*.c3d")):
        recording = ezc3d.c3d(str(path), extract_forceplat_data=True)
        platforms = recording["data"]["platform"]
        ref_path = references[path.stem + "grf.txt"]
        with ref_path.open() as handle:
            header = handle.readline().strip().split("\t")
        reference = np.loadtxt(ref_path, skiprows=1, delimiter="\t")
        fields = {name: reference[:, i] for i, name in enumerate(header)}
        meta = metadata[path.name]
        total_force = sum(p["force"][1] for p in platforms)
        total_ref = sum(fields[f"Fy{i + 1}"] for i in range(len(platforms)))
        mass = float(meta["Mass"])
        for i, p in enumerate(platforms, start=1):
            force = p["force"].T
            cop = p["center_of_pressure"].T
            rf = np.column_stack([fields[f"F{axis}{i}"] for axis in "xyz"])
            n = min(len(force), len(rf))
            loaded = (np.abs(rf[:n, 1]) > 200) & np.isfinite(cop[:n]).all(axis=1)
            delta = np.linalg.norm(force[:n][loaded] - rf[:n][loaded], axis=1)
            ratio = np.median(rf[:n, 1][loaded] / force[:n, 1][loaded])
            rows.append(dict(file=path.name, subject=meta["Subject"], plate=i,
                samples=int(loaded.sum()), force_reference_median_N=float(np.median(delta)),
                force_reference_p95_N=float(np.quantile(delta, .95)), reference_scale=float(ratio),
                mass_kg=mass, handrail=meta["TreadHands"],
                ezc3d_mean_bodyweight=float(np.mean(total_force) / (mass * 9.80665)),
                reference_mean_bodyweight=float(np.mean(total_ref) / (mass * 9.80665)),
                force_unit=p["unit_force"], position_unit=p["unit_position"],
                source_sha256=hashlib.sha256(path.read_bytes()).hexdigest()))
            # Include loaded and unloaded frames, preserving missing CoP in R.
            indices = np.unique(np.linspace(0, n - 1, 101).astype(int))
            for k in indices:
                sample = dict(file=path.name, plate=i, sample=int(k + 1))
                sample.update({f"force_{axis}": float(force[k, j]) for j, axis in enumerate("xyz")})
                sample.update({f"cop_{axis}": float(cop[k, j]) for j, axis in enumerate("xyz")})
                samples.append(sample)
    for name, records in [("fukuchi_ezc3d.csv", rows), ("fukuchi_ezc3d_samples.csv", samples)]:
        with (args.output / name).open("w") as handle:
            writer = csv.DictWriter(handle, fieldnames=records[0].keys())
            writer.writeheader()
            writer.writerows(records)
    manifest = dict(ezc3d=ezc3d.__version__, numpy=np.__version__, trials=len(rows) // 2,
        selection="All available *walkT*.c3d files; 101 uniformly spaced samples per plate for R comparison",
        offset="No baseline subtraction", gravity_m_s2=9.80665,
        recipe_sha256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest())
    (args.output / "fukuchi_ezc3d_manifest.json").write_text(json.dumps(manifest, indent=2))
    print(json.dumps(manifest, indent=2))


if __name__ == "__main__":
    main()
