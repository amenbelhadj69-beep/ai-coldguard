
from pathlib import Path
from collections import Counter
import yaml

ROOT = Path("additional_datasets/unified_detection")

with open(ROOT / "data.yaml", encoding="utf-8") as f:
    config = yaml.safe_load(f)

names = config["names"]
splits = ["train", "valid", "test"]

coverage = {}

for split in splits:
    counts = Counter()
    labels_dir = ROOT / split / "labels"

    for label_file in labels_dir.glob("*.txt"):
        present_classes = set()

        for line in label_file.read_text(encoding="utf-8").splitlines():
            if not line.strip():
                continue

            class_id = int(line.split()[0])
            present_classes.add(class_id)

        for class_id in present_classes:
            counts[class_id] += 1

    coverage[split] = counts

print("=" * 85)
print("UNIQUE IMAGE COVERAGE BY CLASS")
print("=" * 85)

print(
    f"{'CLASS':<20}"
    f"{'TRAIN IMAGES':>15}"
    f"{'VALID IMAGES':>15}"
    f"{'TEST IMAGES':>15}"
    f"{'TOTAL':>12}"
)

totals = {}

for class_id, name in enumerate(names):
    train = coverage["train"][class_id]
    valid = coverage["valid"][class_id]
    test = coverage["test"][class_id]

    total = train + valid + test
    totals[class_id] = total

    print(
        f"{name:<20}"
        f"{train:>15}"
        f"{valid:>15}"
        f"{test:>15}"
        f"{total:>12}"
    )

print("\n========== LOWEST IMAGE COVERAGE ==========")

for class_id in sorted(totals, key=totals.get)[:15]:
    print(
        f"{names[class_id]}: "
        f"{totals[class_id]} unique images "
        f"(train={coverage['train'][class_id]}, "
        f"valid={coverage['valid'][class_id]}, "
        f"test={coverage['test'][class_id]})"
    )

print("\n========== CLASSES WITHOUT TEST IMAGES ==========")

for class_id, name in enumerate(names):
    if coverage["test"][class_id] == 0:
        print(name)
