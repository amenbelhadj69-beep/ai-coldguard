
from pathlib import Path
from collections import defaultdict
import hashlib
import yaml

ROOT = Path("additional_datasets/unified_detection_clean")
SPLITS = ["train", "valid", "test"]

data = yaml.safe_load((ROOT / "data.yaml").read_text(encoding="utf-8"))
names = data["names"]
num_classes = len(names)

hash_splits = defaultdict(set)
total_images = 0
total_boxes = 0
errors = []

def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()

for split in SPLITS:
    image_dir = ROOT / split / "images"
    label_dir = ROOT / split / "labels"

    images = [p for p in image_dir.iterdir() if p.is_file()]
    labels = list(label_dir.glob("*.txt"))

    image_stems = {p.stem for p in images}
    label_stems = {p.stem for p in labels}

    missing = image_stems - label_stems
    extra = label_stems - image_stems

    if missing:
        errors.append(f"{split}: {len(missing)} missing labels")
    if extra:
        errors.append(f"{split}: {len(extra)} extra labels")

    split_boxes = 0

    for image in images:
        digest = sha256(image)
        hash_splits[digest].add(split)

        label = label_dir / f"{image.stem}.txt"
        if not label.exists():
            continue

        for line_no, line in enumerate(
            label.read_text(encoding="utf-8").splitlines(), 1
        ):
            if not line.strip():
                continue

            values = line.split()

            try:
                if len(values) != 5:
                    raise ValueError("Expected 5 values")

                class_id = int(values[0])
                x, y, w, h = map(float, values[1:])

                if not 0 <= class_id < num_classes:
                    raise ValueError(f"Invalid class ID: {class_id}")

                if not all(0 <= v <= 1 for v in [x, y, w, h]):
                    raise ValueError("Coordinate outside [0,1]")

                if w <= 0 or h <= 0:
                    raise ValueError("Invalid box dimensions")

                split_boxes += 1

            except Exception as e:
                errors.append(
                    f"{split}/{label.name}, line {line_no}: {e}"
                )

    total_images += len(images)
    total_boxes += split_boxes

    print(
        f"{split.upper()}: {len(images)} images | "
        f"{len(labels)} labels | {split_boxes} boxes"
    )

cross_split_duplicates = [
    digest for digest, splits in hash_splits.items()
    if len(splits) > 1
]

print("\nFINAL VALIDATION")
print("------------------------------")
print("Classes:", num_classes)
print("Total images:", total_images)
print("Total boxes:", total_boxes)
print("Cross-split duplicate groups:", len(cross_split_duplicates))
print("Errors:", len(errors))

for error in errors[:30]:
    print("ERROR:", error)

if not errors and not cross_split_duplicates:
    print("\nSUCCESS: Dataset passed all integrity checks.")
else:
    print("\nREVIEW REQUIRED: Do not start training yet.")
