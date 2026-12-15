
from pathlib import Path
from collections import defaultdict
import hashlib

ROOT = Path("additional_datasets/unified_detection")
SPLITS = ["train", "valid", "test"]

groups = defaultdict(list)


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def label_signature(path):
    if not path.exists():
        return None

    lines = [
        line.strip()
        for line in path.read_text(encoding="utf-8").splitlines()
        if line.strip()
    ]

    return tuple(sorted(lines))


for split in SPLITS:
    image_dir = ROOT / split / "images"
    label_dir = ROOT / split / "labels"

    for image in image_dir.iterdir():
        if not image.is_file():
            continue

        digest = sha256(image)
        label = label_dir / f"{image.stem}.txt"

        groups[digest].append({
            "split": split,
            "image": image.name,
            "label": label,
            "signature": label_signature(label)
        })


cross_split_groups = []
same_split_groups = []

for digest, files in groups.items():
    if len(files) < 2:
        continue

    splits = {item["split"] for item in files}

    if len(splits) > 1:
        cross_split_groups.append((digest, files))
    else:
        same_split_groups.append((digest, files))


consistent = 0
conflicting = 0
missing_labels = 0

for digest, files in cross_split_groups:
    signatures = [item["signature"] for item in files]

    if any(sig is None for sig in signatures):
        missing_labels += 1
    elif len(set(signatures)) == 1:
        consistent += 1
    else:
        conflicting += 1


print("=" * 65)
print("DUPLICATE LABEL AUDIT")
print("=" * 65)

print("Cross-split duplicate groups:", len(cross_split_groups))
print("Same-split duplicate groups:", len(same_split_groups))

print("\nCROSS-SPLIT LABEL COMPARISON")
print("Identical annotations:", consistent)
print("Conflicting annotations:", conflicting)
print("Missing label files:", missing_labels)

print("\nEXAMPLES OF CONFLICTING GROUPS")

shown = 0

for digest, files in cross_split_groups:
    signatures = [item["signature"] for item in files]

    if len(set(signatures)) > 1:
        print("\nImage hash:", digest[:16])

        for item in files:
            print("Split:", item["split"])
            print("Image:", item["image"])
            print("Label:", item["label"].name)
            print("Annotations:", item["signature"])

        shown += 1

        if shown == 10:
            break
