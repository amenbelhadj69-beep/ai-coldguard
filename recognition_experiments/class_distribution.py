
from pathlib import Path
from collections import Counter
import yaml
import csv

ROOT = Path("additional_datasets/unified_detection")

with open(ROOT / "data.yaml", encoding="utf-8") as f:
    config = yaml.safe_load(f)

names = config["names"]
splits = ["train", "valid", "test"]

results = {}

for split in splits:
    counts = Counter()
    labels_dir = ROOT / split / "labels"

    for label_file in labels_dir.glob("*.txt"):
        for line in label_file.read_text(encoding="utf-8").splitlines():
            if not line.strip():
                continue

            class_id = int(line.split()[0])
            counts[class_id] += 1

    results[split] = counts

print("=" * 75)
print("CLASS DISTRIBUTION")
print("=" * 75)

print(
    f"{'ID':<5}{'CLASS':<20}"
    f"{'TRAIN':>10}{'VALID':>10}{'TEST':>10}{'TOTAL':>12}"
)

all_counts = Counter()

for class_id, name in enumerate(names):
    train = results["train"][class_id]
    valid = results["valid"][class_id]
    test = results["test"][class_id]
    total = train + valid + test

    all_counts[class_id] = total

    print(
        f"{class_id:<5}{name:<20}"
        f"{train:>10}{valid:>10}{test:>10}{total:>12}"
    )

print("\n========== SUMMARY ==========")
print("Classes:", len(names))
print("Classes with zero training annotations:",
      sum(results["train"][i] == 0 for i in range(len(names))))

print("\n========== LEAST REPRESENTED CLASSES ==========")
for class_id, count in sorted(all_counts.items(), key=lambda x: x[1])[:15]:
    print(f"{names[class_id]}: {count}")

print("\n========== MOST REPRESENTED CLASSES ==========")
for class_id, count in all_counts.most_common(15):
    print(f"{names[class_id]}: {count}")

# Save CSV report
with open(ROOT / "class_distribution.csv", "w", newline="", encoding="utf-8") as f:
    writer = csv.writer(f)
    writer.writerow(["Class ID", "Class", "Train", "Valid", "Test", "Total"])

    for class_id, name in enumerate(names):
        writer.writerow([
            class_id,
            name,
            results["train"][class_id],
            results["valid"][class_id],
            results["test"][class_id],
            all_counts[class_id]
        ])

print("\nCSV report saved: class_distribution.csv")
