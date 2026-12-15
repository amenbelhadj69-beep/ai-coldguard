from pathlib import Path
import shutil

ROOT = Path("additional_datasets/fruit_vegetable/extracted/AgricultureDataset")

splits = ["train", "valid", "test"]
backup_name = "labels_segmentation_backup"

def convert_line(line):
    values = line.split()

    if len(values) < 7:
        return None

    try:
        class_id = int(values[0])
        coords = [float(v) for v in values[1:]]
    except ValueError:
        return None

    # Already a standard YOLO detection box
    if len(coords) == 4:
        x, y, w, h = coords
        if not (0 <= x <= 1 and 0 <= y <= 1 and 0 < w <= 1 and 0 < h <= 1):
            return None
        return f"{class_id} {x} {y} {w} {h}"

    # Segmentation polygon: x1 y1 x2 y2 ...
    if len(coords) < 6 or len(coords) % 2 != 0:
        return None

    xs = coords[0::2]
    ys = coords[1::2]

    if not all(0 <= v <= 1 for v in coords):
        return None

    x_min, x_max = min(xs), max(xs)
    y_min, y_max = min(ys), max(ys)

    x_center = (x_min + x_max) / 2
    y_center = (y_min + y_max) / 2
    width = x_max - x_min
    height = y_max - y_min

    if width <= 0 or height <= 0:
        return None

    return (
        f"{class_id} {x_center:.8f} {y_center:.8f} "
        f"{width:.8f} {height:.8f}"
    )

for split in splits:
    labels_dir = ROOT / split / "labels"
    backup_dir = ROOT / split / backup_name

    if not labels_dir.exists():
        print(f"Missing labels directory: {labels_dir}")
        continue

    if not backup_dir.exists():
        shutil.copytree(labels_dir, backup_dir)
        print(f"Original labels backed up: {split}")

    converted = 0
    skipped = 0

    for label_file in labels_dir.glob("*.txt"):
        output_lines = []

        for line in label_file.read_text().splitlines():
            if not line.strip():
                continue

            result = convert_line(line)

            if result is None:
                skipped += 1
            else:
                output_lines.append(result)
                converted += 1

        label_file.write_text(
            "\n".join(output_lines) + ("\n" if output_lines else "")
        )

    print(f"{split}: converted={converted}, skipped={skipped}")

print("\nConversion finished.")
print("Original segmentation annotations are preserved in backup folders.")
