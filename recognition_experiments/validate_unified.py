
from pathlib import Path
import yaml

ROOT = Path("additional_datasets/unified_detection")

with open(ROOT / "data.yaml", encoding="utf-8") as f:
    config = yaml.safe_load(f)

NC = config["nc"]
names = config["names"]

print("NUMBER OF CLASSES:", NC)
print("NUMBER OF CLASS NAMES:", len(names))

assert NC == 63
assert len(names) == 63

total_images = 0
total_boxes = 0
total_invalid = 0

for split in ["train", "valid", "test"]:
    image_dir = ROOT / split / "images"
    label_dir = ROOT / split / "labels"

    images = {
        p.stem for p in image_dir.iterdir() if p.is_file()
    }
    labels = {
        p.stem for p in label_dir.glob("*.txt")
    }

    missing = images - labels
    extra = labels - images

    boxes = 0
    invalid = 0

    for file in label_dir.glob("*.txt"):
        for line in file.read_text(encoding="utf-8").splitlines():
            if not line.strip():
                continue

            try:
                values = line.split()

                if len(values) != 5:
                    raise ValueError("Wrong format")

                class_id = int(values[0])
                x, y, w, h = map(float, values[1:])

                if not 0 <= class_id < NC:
                    raise ValueError("Invalid class ID")

                if not all(0 <= v <= 1 for v in (x, y, w, h)):
                    raise ValueError("Invalid coordinates")

                if w <= 0 or h <= 0:
                    raise ValueError("Invalid dimensions")

                boxes += 1

            except (ValueError, IndexError):
                invalid += 1

    total_images += len(images)
    total_boxes += boxes
    total_invalid += invalid

    print(f"\n--- {split.upper()} ---")
    print("Images:", len(images))
    print("Labels:", len(labels))
    print("Missing labels:", len(missing))
    print("Extra labels:", len(extra))
    print("Valid boxes:", boxes)
    print("Invalid annotations:", invalid)

print("\n========== FINAL SUMMARY ==========")
print("Total images:", total_images)
print("Total boxes:", total_boxes)
print("Total invalid annotations:", total_invalid)
