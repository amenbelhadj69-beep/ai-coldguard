
from pathlib import Path
import yaml
import re

FISH_YAML = Path("FISH_dataset/data_local.yaml")

FRUIT_YAML = Path(
    "additional_datasets/fruit_vegetable/detection_converted/data.yaml"
)


def load_classes(path):
    with open(path, encoding="utf-8") as f:
        data = yaml.safe_load(f)

    names = data["names"]

    if isinstance(names, dict):
        return {int(k): str(v) for k, v in names.items()}

    return {i: str(name) for i, name in enumerate(names)}


def normalize(name):
    return re.sub(r"[^a-z0-9]", "", name.lower())


fish = load_classes(FISH_YAML)
fruit = load_classes(FRUIT_YAML)

fish_normalized = {normalize(v): (k, v) for k, v in fish.items()}
fruit_normalized = {normalize(v): (k, v) for k, v in fruit.items()}

exact_matches = []
fish_only = []
fruit_only = []

for key, (fish_id, fish_name) in fish_normalized.items():
    if key in fruit_normalized:
        fruit_id, fruit_name = fruit_normalized[key]
        exact_matches.append(
            (fish_id, fish_name, fruit_id, fruit_name)
        )
    else:
        fish_only.append((fish_id, fish_name))

for key, (fruit_id, fruit_name) in fruit_normalized.items():
    if key not in fish_normalized:
        fruit_only.append((fruit_id, fruit_name))

print("=" * 65)
print("CLASS COMPARISON REPORT")
print("=" * 65)

print(f"\nFISH classes: {len(fish)}")
print(f"Fruit & Vegetable classes: {len(fruit)}")
print(f"Exact matches: {len(exact_matches)}")

print("\n--- EXACT MATCHES ---")
for fid, fname, vid, vname in exact_matches:
    print(f"FISH [{fid:02}] {fname:<18} <-> FRUIT [{vid:02}] {vname}")

print("\n--- FISH ONLY ---")
for class_id, name in fish_only:
    print(f"[{class_id:02}] {name}")

print("\n--- FRUIT & VEGETABLE ONLY ---")
for class_id, name in fruit_only:
    print(f"[{class_id:02}] {name}")

print("\n--- POSSIBLE ALIASES TO REVIEW ---")
aliases = [
    ("Eggplant", "Aubegine"),
    ("Zucchini", "Courgette"),
    ("Bell Pepper", "Pepper"),
]

for fish_name, fruit_name in aliases:
    print(f"{fish_name} <-> {fruit_name}")

print("\n" + "=" * 65)
