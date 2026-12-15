
from pathlib import Path
from collections import Counter

root = Path(
    "additional_datasets/fruit_vegetable/extracted/"
    "AgricultureDataset/train/labels_segmentation_backup"
)

stats = Counter()
examples = {}

for file in root.glob("*.txt"):
    for line in file.read_text().splitlines():
        values = line.split()

        if not values:
            continue

        try:
            class_id = int(values[0])
            coords = [float(v) for v in values[1:]]
        except ValueError:
            stats["non_numeric"] += 1
            continue

        if len(coords) == 4:
            stats["detection_boxes"] += 1
        elif len(coords) >= 6 and len(coords) % 2 == 0:
            stats["even_polygons"] += 1
        elif len(coords) >= 6:
            stats["odd_polygons"] += 1
        else:
            stats["too_few_coordinates"] += 1

        if any(v < 0 or v > 1 for v in coords):
            stats["coordinates_outside_0_1"] += 1

        if len(coords) not in examples:
            examples[len(coords)] = (file.name, values[:8])

print("ANNOTATION STRUCTURE")
for name, count in stats.items():
    print(f"{name}: {count}")

print("\nEXAMPLES OF COORDINATE COUNTS")
for count, example in sorted(examples.items())[:15]:
    print(f"{count} coordinates: {example}")
