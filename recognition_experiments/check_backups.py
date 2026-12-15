
from pathlib import Path

root = Path("additional_datasets/fruit_vegetable/extracted/AgricultureDataset")

for split in ["train", "valid", "test"]:
    backup = root / split / "labels_segmentation_backup"
    active = root / split / "labels"

    print(f"\n--- {split.upper()} ---")
    print("Backup exists:", backup.exists())
    print("Backup label files:", len(list(backup.glob("*.txt"))) if backup.exists() else 0)
    print("Active label files:", len(list(active.glob("*.txt"))) if active.exists() else 0)
