
from pathlib import Path
from collections import defaultdict
import hashlib
import csv
import shutil

ROOT = Path("additional_datasets/unified_detection")
OUTPUT = Path("additional_datasets/unified_detection_clean")
SPLITS = ["train", "valid", "test"]

# Keep evaluation data when an identical image appears in multiple splits.
SPLIT_PRIORITY = {"test": 3, "valid": 2, "train": 1}


def sha256(path):
    digest = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def read_labels(path):
    boxes = []
    if not path.exists():
        return boxes

    for line in path.read_text(encoding="utf-8").splitlines():
        if not line.strip():
            continue
        values = line.split()
        boxes.append((int(values[0]), *map(float, values[1:])))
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


def has_class_conflict(files):
    """Flag different classes assigned to highly overlapping boxes."""
    all_boxes = []

    for item in files:
        for box in item["boxes"]:
            all_boxes.append(box)

    for i, a in enumerate(all_boxes):
        for b in all_boxes[i + 1:]:
            if a[0] != b[0] and iou(a, b) >= 0.80:
                return True

    return False


def main():
    if not ROOT.exists():
        raise FileNotFoundError(f"Dataset not found: {ROOT}")

    if OUTPUT.exists():
        raise FileExistsError(
            f"{OUTPUT} already exists. Rename or remove it manually "
            "before running this script."
        )

    groups = defaultdict(list)

    print("Scanning images and grouping identical files...")

    for split in SPLITS:
        image_dir = ROOT / split / "images"
        label_dir = ROOT / split / "labels"

        for image in image_dir.iterdir():
            if not image.is_file():
                continue

            label = label_dir / f"{image.stem}.txt"

            groups[sha256(image)].append({
                "split": split,
                "image": image,
                "label": label,
                "boxes": read_labels(label)
            })

    # Prepare the report and output folders.
    for split in SPLITS:
        (OUTPUT / split / "images").mkdir(parents=True)
        (OUTPUT / split / "labels").mkdir(parents=True)

    report = []
    kept = 0
    duplicate_copies = 0
    conflict_groups = 0

    print(f"Unique image groups: {len(groups)}")
    print("Preparing cleaned dataset...")

    for digest, files in groups.items():

        # Highest priority split wins: test > valid > train.
        target_split = max(
            files,
            key=lambda x: SPLIT_PRIORITY[x["split"]]
        )["split"]

        # Select the label with the most boxes.
        # Ties are resolved deterministically by filename.
        candidates = sorted(
            files,
            key=lambda x: (-len(x["boxes"]), x["image"].name)
        )

        selected = candidates[0]
        conflict = has_class_conflict(files)

        if conflict:
            conflict_groups += 1

        # Conflicting groups are not copied automatically.
        if conflict:
            report.append({
                "hash": digest,
                "copies": len(files),
                "original_splits": ",".join(sorted(
                    set(x["split"] for x in files)
                )),
                "target_split": target_split,
                "selected_image": selected["image"].name,
                "selected_boxes": len(selected["boxes"]),
                "status": "REVIEW_REQUIRED"
            })
            continue

        destination_image = OUTPUT / target_split / "images" / selected["image"].name
        destination_label = OUTPUT / target_split / "labels" / f"{selected['image'].stem}.txt"

        shutil.copy2(selected["image"], destination_image)

        if selected["label"].exists():
            shutil.copy2(selected["label"], destination_label)
        else:
            destination_label.write_text("", encoding="utf-8")

        kept += 1
        duplicate_copies += len(files) - 1

        report.append({
            "hash": digest,
            "copies": len(files),
            "original_splits": ",".join(sorted(
                set(x["split"] for x in files)
            )),
            "target_split": target_split,
            "selected_image": selected["image"].name,
            "selected_boxes": len(selected["boxes"]),
            "status": "COPIED"
        })

    # Copy dataset configuration and class mapping.
    for filename in ["data.yaml", "class_mapping.txt"]:
        source = ROOT / filename
        if source.exists():
            shutil.copy2(source, OUTPUT / filename)

    report_path = OUTPUT / "cleanup_report.csv"

    with open(report_path, "w", newline="", encoding="utf-8-sig") as f:
        writer = csv.DictWriter(f, fieldnames=[
            "hash", "copies", "original_splits", "target_split",
            "selected_image", "selected_boxes", "status"
        ])
        writer.writeheader()
        writer.writerows(report)

    print("\nCLEANUP SUMMARY")
    print("------------------------------")
    print(f"Original image files: {sum(len(v) for v in groups.values())}")
    print(f"Unique image groups: {len(groups)}")
    print(f"Copied groups: {kept}")
    print(f"Duplicate copies avoided: {duplicate_copies}")
    print(f"Groups requiring manual review: {conflict_groups}")
    print(f"Clean dataset: {OUTPUT}")
    print(f"Report: {report_path}")
    print("\nOriginal dataset was not modified.")
    print("Do not train yet: review the report first.")


if __name__ == "__main__":
    main()
