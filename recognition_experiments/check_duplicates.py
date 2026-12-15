
from pathlib import Path
from collections import defaultdict
import hashlib

ROOT = Path("additional_datasets/unified_detection")

hashes = defaultdict(list)

for split in ["train", "valid", "test"]:
    image_dir = ROOT / split / "images"

    for image in image_dir.iterdir():
        if not image.is_file():
            continue

        digest = hashlib.sha256(image.read_bytes()).hexdigest()
        hashes[digest].append((split, image.name))

duplicates = {
    digest: files
    for digest, files in hashes.items()
    if len(files) > 1
}

cross_split = 0
same_split = 0

for files in duplicates.values():
    splits = {split for split, _ in files}

    if len(splits) > 1:
        cross_split += 1
    else:
        same_split += 1

print("TOTAL UNIQUE HASHES:", len(hashes))
print("DUPLICATE GROUPS:", len(duplicates))
print("DUPLICATES ACROSS SPLITS:", cross_split)
print("DUPLICATES WITHIN SAME SPLIT:", same_split)

print("\nEXAMPLES:")
for files in list(duplicates.values())[:20]:
    print(files)
