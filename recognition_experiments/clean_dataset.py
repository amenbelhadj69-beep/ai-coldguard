from pathlib import Path
from collections import Counter
import yaml

yaml_path = Path("FISH_dataset/data_local.yaml")

with open(yaml_path, encoding="utf-8") as f:
    data = yaml.safe_load(f)

names = data["names"]

removed = {
    "Guava",
    "Leek",
    "Lobster",
    "Lychee",
    "Mangosteen",
    "Passion Fruit",
    "Pork",
    "Rambutan",
    "Star Fruit"
}

removed_ids = {
    i for i, name in enumerate(names) if name in removed
}

if len(removed_ids) != 9:
    raise ValueError("Les 9 classes n'ont pas toutes été trouvées.")

kept_names = [
    name for i, name in enumerate(names)
    if i not in removed_ids
]

new_ids = {}
index = 0

for old_id in range(len(names)):
    if old_id not in removed_ids:
        new_ids[old_id] = index
        index += 1

root = Path(data["path"])

for split in ["train", "valid", "test"]:
    label_dir = root / split / "labels"

    if not label_dir.exists():
        raise FileNotFoundError(label_dir)

    files = list(label_dir.glob("*.txt"))
    removed_annotations = 0
    kept_annotations = 0

    for file in files:
        new_lines = []

        for line in file.read_text().splitlines():
            parts = line.split()

            if not parts:
                continue

            old_id = int(float(parts[0]))

            if old_id in removed_ids:
                removed_annotations += 1
                continue

            parts[0] = str(new_ids[old_id])
            new_lines.append(" ".join(parts))
            kept_annotations += 1

        file.write_text(
            "\n".join(new_lines) + ("\n" if new_lines else ""),
            encoding="utf-8"
        )

    print(f"\n{split.upper()}")
    print("Fichiers :", len(files))
    print("Annotations supprimées :", removed_annotations)
    print("Annotations conservées :", kept_annotations)

data["nc"] = len(kept_names)
data["names"] = kept_names

with open(yaml_path, "w", encoding="utf-8") as f:
    yaml.safe_dump(
        data,
        f,
        allow_unicode=True,
        sort_keys=False
    )

print("\nNETTOYAGE TERMINÉ")
print("Anciennes classes :", len(names))
print("Classes supprimées :", len(removed_ids))
print("Nouvelles classes :", len(kept_names))
print("Fichier YAML mis à jour :", yaml_path)
