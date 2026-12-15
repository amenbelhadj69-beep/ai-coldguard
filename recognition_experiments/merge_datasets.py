
from pathlib import Path
from collections import Counter
import shutil
import yaml

FISH_ROOT = Path("FISH_dataset")
FRUIT_ROOT = Path(
    "additional_datasets/fruit_vegetable/detection_converted"
)
OUTPUT = Path("additional_datasets/unified_detection")

SPLITS = ["train", "valid", "test"]

# Load class names
def load_names(yaml_path):
    with open(yaml_path, encoding="utf-8") as f:
        data = yaml.safe_load(f)

    names = data["names"]
    if isinstance(names, dict):
        return {int(k): str(v) for k, v in names.items()}

    return {i: str(name) for i, name in enumerate(names)}


def normalize(name):
    return "".join(c.lower() for c in name if c.isalnum())


fish_names = load_names(FISH_ROOT / "data_local.yaml")
fruit_names = load_names(FRUIT_ROOT / "data.yaml")

# Start with all FISH classes, preserving their order
unified_names = [fish_names[i] for i in sorted(fish_names)]

fish_lookup = {
    normalize(name): class_id
    for class_id, name in fish_names.items()
}

# Explicit aliases
aliases = {
    normalize("Aubegine"): fish_lookup[normalize("Eggplant")],
    normalize("Courgette"): fish_lookup[normalize("Zucchini")],
}

fruit_mapping = {}
excluded_fruit_ids = set()

# Map fruit classes to unified IDs
for fruit_id, fruit_name in fruit_names.items():

    # Temporarily exclude the ambiguous Pepper class
    if normalize(fruit_name) == normalize("Pepper"):
        excluded_fruit_ids.add(fruit_id)
        continue

    key = normalize(fruit_name)

    if key in aliases:
        fruit_mapping[fruit_id] = aliases[key]

    elif key in fish_lookup:
        fruit_mapping[fruit_id] = fish_lookup[key]

    else:
        new_id = len(unified_names)
        unified_names.append(fruit_name)
        fruit_mapping[fruit_id] = new_id

# Check expected number of classes
if len(unified_names) != 63:
    raise ValueError(
        f"Expected 63 classes, got {len(unified_names)}. "
        "Check class mapping before continuing."
    )

if OUTPUT.exists():
    raise FileExistsError(
        f"{OUTPUT} already exists. Inspect it before running again."
    )

OUTPUT.mkdir(parents=True)

class_counts = {
    split: Counter() for split in SPLITS
}

def process_source(source_root, split, prefix, mapping,
                   excluded_ids=None):
    excluded_ids = excluded_ids or set()

    image_dir = source_root / split / "images"
    label_dir = source_root / split / "labels"

    output_images = OUTPUT / split / "images"
    output_labels = OUTPUT / split / "labels"

    output_images.mkdir(parents=True, exist_ok=True)
    output_labels.mkdir(parents=True, exist_ok=True)

    images = [
        p for p in image_dir.iterdir()
        if p.is_file()
    ]

    copied = 0
    boxes = 0
    skipped = 0

    for image_path in images:
        new_stem = f"{prefix}_{image_path.stem}"

        shutil.copy2(
            image_path,
            output_images / f"{new_stem}{image_path.suffix}"
        )

        source_label = label_dir / f"{image_path.stem}.txt"
        output_label = output_labels / f"{new_stem}.txt"

        converted_lines = []

        if source_label.exists():
            for line in source_label.read_text(
                encoding="utf-8"
            ).splitlines():

                if not line.strip():
                    continue

                values = line.split()

                if len(values) != 5:
                    raise ValueError(
                        f"Invalid YOLO box: {source_label}: {line}"
                    )

                old_id = int(values[0])

                if old_id in excluded_ids:
                    skipped += 1
                    continue

                if old_id not in mapping:
                    raise ValueError(
                        f"Unmapped class ID {old_id} in {source_label}"
                    )

                new_id = mapping[old_id]
                coords = [float(v) for v in values[1:]]

                if not all(0 <= v <= 1 for v in coords):
                    raise ValueError(
                        f"Invalid coordinates in {source_label}: {line}"
                    )

                if coords[2] <= 0 or coords[3] <= 0:
                    raise ValueError(
                        f"Invalid box dimensions in {source_label}: {line}"
                    )

                converted_lines.append(
                    f"{new_id} " + " ".join(f"{v:.6f}" for v in coords)
                )

                class_counts[split][new_id] += 1
                boxes += 1

        output_label.write_text(
            "\n".join(converted_lines),
            encoding="utf-8"
        )

        copied += 1

    return copied, boxes, skipped


# Identity mapping for FISH
fish_mapping = {
    class_id: class_id for class_id in fish_names
}

for split in SPLITS:
    fish_result = process_source(
        FISH_ROOT, split, "fish", fish_mapping
    )

    fruit_result = process_source(
        FRUIT_ROOT, split, "fruit", fruit_mapping,
        excluded_fruit_ids
    )

    print(f"\n--- {split.upper()} ---")
    print(
        f"FISH: images={fish_result[0]}, "
        f"boxes={fish_result[1]}"
    )
    print(
        f"FRUIT: images={fruit_result[0]}, "
        f"boxes={fruit_result[1]}, "
        f"excluded Pepper boxes={fruit_result[2]}"
    )
    print(
        f"TOTAL: images={fish_result[0] + fruit_result[0]}, "
        f"boxes={fish_result[1] + fruit_result[1]}"
    )

# Write unified YAML
yaml_data = {
    "path": str(OUTPUT.resolve()).replace("\\", "/"),
    "train": "train/images",
    "val": "valid/images",
    "test": "test/images",
    "nc": len(unified_names),
    "names": unified_names,
}

with open(OUTPUT / "data.yaml", "w", encoding="utf-8") as f:
    yaml.safe_dump(
        yaml_data,
        f,
        sort_keys=False,
        allow_unicode=True
    )

# Save class mapping report
with open(OUTPUT / "class_mapping.txt", "w", encoding="utf-8") as f:
    f.write("UNIFIED CLASS MAPPING\n\n")

    for class_id, name in enumerate(unified_names):
        f.write(f"{class_id}: {name}\n")

    f.write("\nFRUIT DATASET REMAPPING\n")
    for old_id, new_id in sorted(fruit_mapping.items()):
        f.write(
            f"Fruit class {old_id} ({fruit_names[old_id]}) "
            f"-> Unified class {new_id} ({unified_names[new_id]})\n"
        )

    f.write(
        f"\nExcluded Fruit class IDs: {sorted(excluded_fruit_ids)}\n"
    )

print("\n" + "=" * 55)
print("UNIFIED DATASET CREATED")
print("=" * 55)
print("Classes:", len(unified_names))
print("Names:", unified_names)
print("Output:", OUTPUT.resolve())
print("Mapping report:", OUTPUT / "class_mapping.txt")
