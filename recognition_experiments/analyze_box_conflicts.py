
from pathlib import Path
from collections import defaultdict
import hashlib

ROOT = Path("additional_datasets/unified_detection")
SPLITS = ["train", "valid", "test"]


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def read_boxes(path):
    boxes = []

    for line in path.read_text(encoding="utf-8").splitlines():
        if not line.strip():
            continue

        values = line.split()
        boxes.append((
            int(values[0]),
            *map(float, values[1:])
        ))

    return boxes


def iou(a, b):
    _, x1, y1, w1, h1 = a
    _, x2, y2, w2, h2 = b

    ax1, ay1 = x1 - w1 / 2, y1 - h1 / 2
    ax2, ay2 = x1 + w1 / 2, y1 + h1 / 2

    bx1, by1 = x2 - w2 / 2, y2 - h2 / 2
    bx2, by2 = x2 + w2 / 2, y2 + h2 / 2

    iw = max(0, min(ax2, bx2) - max(ax1, bx1))
    ih = max(0, min(ay2, by2) - max(ay1, by1))

    intersection = iw * ih
    union = w1 * h1 + w2 * h2 - intersection

    return intersection / union if union > 0 else 0


groups = defaultdict(list)

for split in SPLITS:
    image_dir = ROOT / split / "images"
    label_dir = ROOT / split / "labels"

    for image in image_dir.iterdir():
        if not image.is_file():
            continue

        digest = sha256(image)

        groups[digest].append({
            "split": split,
            "image": image.name,
            "boxes": read_boxes(label_dir / f"{image.stem}.txt")
        })


stats = defaultdict(int)
conflict_examples = []

for digest, files in groups.items():
    if len({item["split"] for item in files}) <= 1:
        continue

    reference = files[0]["boxes"]
    matched_ious = []
    unmatched = 0
    class_conflicts = 0

    for other in files[1:]:
        for box in other["boxes"]:
            same_class = [
                ref for ref in reference if ref[0] == box[0]
            ]

            other_classes = [
                ref for ref in reference if ref[0] != box[0]
            ]

            best = max(
                (iou(box, ref) for ref in same_class),
                default=0
            )

            wrong_class_overlap = max(
                (iou(box, ref) for ref in other_classes),
                default=0
            )

            if best >= 0.80:
                matched_ious.append(best)
            elif wrong_class_overlap >= 0.80:
                class_conflicts += 1
            else:
                unmatched += 1

    stats["groups"] += 1
    stats["unmatched_boxes"] += unmatched
    stats["class_conflicts"] += class_conflicts

    if unmatched or class_conflicts:
        conflict_examples.append((digest, files, unmatched, class_conflicts))


print("CROSS-SPLIT GEOMETRY AUDIT")
print("Groups analyzed:", stats["groups"])
print("Unmatched boxes:", stats["unmatched_boxes"])
print("Potential class conflicts:", stats["class_conflicts"])

print("\nEXAMPLES REQUIRING REVIEW")

for digest, files, unmatched, conflicts in conflict_examples[:10]:
    print("\nHash:", digest[:16])
    print("Unmatched:", unmatched)
    print("Class conflicts:", conflicts)

    for item in files:
        print(
            item["split"],
            item["image"],
            "boxes:", len(item["boxes"])
        )
