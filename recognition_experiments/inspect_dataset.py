
from pathlib import Path
from collections import Counter

root = Path("additional_datasets/fruit_vegetable/extracted/AgricultureDataset")

names = [
    "Apple", "Apricot", "Aubegine", "Banana", "Bean",
    "Carrot", "Cherry", "Courgette", "DragonFruit", "Durian",
    "Fig", "Grape", "Lemon", "Lime", "Lychee", "Mango",
    "Orange", "Peach", "Pear", "Pepper", "Pineapple",
    "Plum", "Pomegranate", "Quince", "Radish", "Rice",
    "Salad", "Strawberry", "Tomato", "Watermelon"
]

counts = Counter()
invalid = []
total = 0

for label_file in (root / "train" / "labels").glob("*.txt"):
    for line in label_file.read_text().splitlines():
        values = line.split()

        if len(values) != 5:
            invalid.append(str(label_file))
            continue

        try:
            class_id = int(values[0])
            x, y, w, h = map(float, values[1:])
        except ValueError:
            invalid.append(str(label_file))
            continue

        total += 1
        counts[class_id] += 1

        valid = (
            0 <= class_id < len(names)
            and 0 <= x <= 1
            and 0 <= y <= 1
            and 0 < w <= 1
            and 0 < h <= 1
            and x - w / 2 >= 0
            and x + w / 2 <= 1
            and y - h / 2 >= 0
            and y + h / 2 <= 1
        )

        if not valid:
            invalid.append(str(label_file))

print("Total bounding boxes:", total)
print("Invalid annotations:", len(invalid))
print("Empty classes:", [names[i] for i in range(30) if counts[i] == 0])

print("\nInstances per class:")
for i, name in enumerate(names):
    print(f"{name}: {counts[i]}")

print("\nFirst 20 files with invalid annotations:")
for file in sorted(set(invalid))[:20]:
    print(file)

print("\nInvalid annotation details:")

shown = 0

for label_file in (root / "train" / "labels").glob("*.txt"):
    for line_number, line in enumerate(label_file.read_text().splitlines(), 1):
        values = line.split()

        try:
            if len(values) != 5:
                raise ValueError("Incorrect number of values")

            class_id = int(values[0])
            x, y, w, h = map(float, values[1:])

            if not (
                0 <= class_id < len(names)
                and 0 <= x <= 1
                and 0 <= y <= 1
                and 0 < w <= 1
                and 0 < h <= 1
                and x - w / 2 >= 0
                and x + w / 2 <= 1
                and y - h / 2 >= 0
                and y + h / 2 <= 1
            ):
                raise ValueError("Invalid coordinates or class ID")

        except (ValueError, IndexError) as e:
            print(f"{label_file.name} | line {line_number} | {e}")
            shown += 1

            if shown >= 15:
                break

    if shown >= 15:
        break
