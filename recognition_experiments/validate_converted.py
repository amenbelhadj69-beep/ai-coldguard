
from pathlib import Path

ROOT = Path(
    "additional_datasets/fruit_vegetable/detection_converted"
)

NC = 30
splits = ["train", "valid", "test"]

for split in splits:
    images = ROOT / split / "images"
    labels = ROOT / split / "labels"

    image_files = {
        p.stem for p in images.iterdir() if p.is_file()
    }
    label_files = {
        p.stem for p in labels.glob("*.txt")
    }

    missing_labels = image_files - label_files
    extra_labels = label_files - image_files

    invalid_lines = 0
    total_boxes = 0

    for file in labels.glob("*.txt"):
        for line in file.read_text(encoding="utf-8").splitlines():
            values = line.split()

            try:
                if len(values) != 5:
                    raise ValueError()

                class_id = int(values[0])
                x, y, w, h = map(float, values[1:])

                if not 0 <= class_id < NC:
                    raise ValueError()

                if not all(0 <= v <= 1 for v in (x, y, w, h)):
                    raise ValueError()

                if w <= 0 or h <= 0:
                    raise ValueError()

                total_boxes += 1

            except ValueError:
                invalid_lines += 1

    print(f"\n--- {split.upper()} ---")
    print("Images:", len(image_files))
    print("Labels:", len(label_files))
    print("Missing labels:", len(missing_labels))
    print("Extra labels:", len(extra_labels))
    print("Valid boxes:", total_boxes)
    print("Invalid lines:", invalid_lines)
