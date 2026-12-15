
from pathlib import Path
from PIL import Image, ImageDraw
import random

ROOTS = {
    "FISH": Path("FISH_dataset/train"),
    "FRUIT": Path(
        "additional_datasets/fruit_vegetable/"
        "detection_converted/train"
    )
}

TARGETS = {
    "FISH": 7,   # Bell Pepper
    "FRUIT": 19  # Pepper
}

random.seed(42)

for dataset, root in ROOTS.items():
    target_id = TARGETS[dataset]
    images_dir = root / "images"
    labels_dir = root / "labels"

    selected = []

    for label in labels_dir.glob("*.txt"):
        lines = label.read_text(encoding="utf-8").splitlines()

        if any(
            line.split() and int(line.split()[0]) == target_id
            for line in lines
        ):
            image_path = images_dir / (label.stem + ".jpg")

            if image_path.exists():
                selected.append(image_path)
            else:
                for ext in [".jpeg", ".png", ".JPG", ".JPEG", ".PNG"]:
                    candidate = images_dir / (label.stem + ext)
                    if candidate.exists():
                        selected.append(candidate)
                        break

    print(f"{dataset}: {len(selected)} images found")

    samples = random.sample(selected, min(12, len(selected)))

    output = Image.new("RGB", (800, 900), "white")
    draw = ImageDraw.Draw(output)

    for i, path in enumerate(samples):
        img = Image.open(path).convert("RGB")
        img.thumbnail((190, 240))

        x = (i % 4) * 200
        y = (i // 4) * 290 + 35

        output.paste(img, (x, y))
        draw.text((x + 5, y - 25), path.name[:22], fill="black")

    draw.text((10, 5), dataset, fill="black")

    output.save(f"pepper_{dataset.lower()}.jpg")
