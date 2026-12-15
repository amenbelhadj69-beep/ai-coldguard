
from pathlib import Path
import shutil
import yaml

SOURCE = Path("additional_datasets/fruit_vegetable/extracted/AgricultureDataset")
DEST = Path("additional_datasets/fruit_vegetable/detection_converted")

SPLITS = ["train", "valid", "test"]


def convert_annotation(line):
    values = line.split()

    if len(values) < 5:
        return None

    try:
        class_id = int(values[0])
        coords = [float(v) for v in values[1:]]
    except ValueError:
        return None

    if class_id < 0 or not all(0 <= v <= 1 for v in coords):
        return None

    # Existing YOLO detection box
    if len(coords) == 4:
        x, y, w, h = coords
        if w <= 0 or h <= 0:
            return None
        return f"{class_id} {x:.6f} {y:.6f} {w:.6f} {h:.6f}"

    # YOLO segmentation polygon -> detection bounding box
    if len(coords) >= 6 and len(coords) % 2 == 0:
        xs = coords[0::2]
        ys = coords[1::2]

        xmin, xmax = min(xs), max(xs)
        ymin, ymax = min(ys), max(ys)

        x_center = (xmin + xmax) / 2
        y_center = (ymin + ymax) / 2
        width = xmax - xmin
        height = ymax - ymin

        if width <= 0 or height <= 0:
            return None

        return (
            f"{class_id} {x_center:.6f} {y_center:.6f} "
            f"{width:.6f} {height:.6f}"
        )

    return None


def main():
    if DEST.exists():
        raise FileExistsError(
            f"{DEST} already exists. Do not overwrite it. "
            "Rename or inspect it before running again."
        )

    with open(SOURCE / "data.yaml", encoding="utf-8") as f:
        config = yaml.safe_load(f)

    names = config["names"]
    nc = config["nc"]

    if len(names) != nc:
        raise ValueError("Class count does not match class names.")

    total_boxes = 0
    total_invalid = 0
    total_images = 0

    for split in SPLITS:
        source_images = SOURCE / split / "images"
        source_labels = SOURCE / split / "labels_segmentation_backup"

        dest_images = DEST / split / "images"
        dest_labels = DEST / split / "labels"

        if not source_images.exists() or not source_labels.exists():
            raise FileNotFoundError(f"Missing source folder for {split}")

        dest_images.mkdir(parents=True)
        dest_labels.mkdir(parents=True)

        image_files = [
            p for p in source_images.iterdir()
            if p.is_file()
        ]

        converted = 0
        invalid = 0

        for image_path in image_files:
            shutil.copy2(image_path, dest_images / image_path.name)

            label_path = source_labels / f"{image_path.stem}.txt"
            output_path = dest_labels / f"{image_path.stem}.txt"

            output_lines = []

            if label_path.exists():
                for line in label_path.read_text(encoding="utf-8").splitlines():
                    if not line.strip():
                        continue

                    result = convert_annotation(line)

                    if result is None:
                        invalid += 1
                    else:
                        output_lines.append(result)
                        converted += 1

            output_path.write_text(
                "\n".join(output_lines),
                encoding="utf-8"
            )

        total_boxes += converted
        total_invalid += invalid
        total_images += len(image_files)

        print(
            f"{split}: images={len(image_files)}, "
            f"converted_boxes={converted}, invalid={invalid}"
        )

    data_config = {
        "path": str(DEST.resolve()).replace("\\", "/"),
        "train": "train/images",
        "val": "valid/images",
        "test": "test/images",
        "nc": nc,
        "names": names,
    }

    with open(DEST / "data.yaml", "w", encoding="utf-8") as f:
        yaml.safe_dump(
            data_config,
            f,
            sort_keys=False,
            allow_unicode=True
        )

    print("\nCONVERSION SUMMARY")
    print("Total images:", total_images)
    print("Total valid boxes:", total_boxes)
    print("Total invalid annotations:", total_invalid)
    print("Output:", DEST.resolve())


if __name__ == "__main__":
    main()
