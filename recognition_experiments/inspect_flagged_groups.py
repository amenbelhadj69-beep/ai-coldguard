
from pathlib import Path
import hashlib

ROOT = Path("additional_datasets/unified_detection")
TARGETS = {
    "d19dd76b7629c0f80e47991be3bf8fe7fd76bc3bfcbb63141ac989ad9fe1014d",
    "763e619bc3b87b08f18da208a2f935231dba6164e60caa87640ed78f1043eb94",
    "54050fedac0704e83dc047ba0e9a09ac7efb6c4251fd4b41490c7b20ef215126",
    "2f8ca5f7ba4c0ea0ea5b0a97283ec013866122f6bd1711afa36ab92190a860e9",
    "93c26be528da357c4830bbcaeaf7a166920548e463e67392328ed35745d73249",
    "87207edd07ed1daf6dbc2dd851b93e914d723e857c0500d5f7da97dc04f8f4da",
}

def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()

for split in ["train", "valid", "test"]:
    for image in (ROOT / split / "images").iterdir():
        if not image.is_file():
            continue
        digest = sha256(image)
        if digest not in TARGETS:
            continue

        label = ROOT / split / "labels" / f"{image.stem}.txt"

        print(f"\n{split.upper()} | {image.name}")
        print(f"Hash: {digest}")

        if label.exists():
            lines = label.read_text(encoding="utf-8").splitlines()
            print(f"Boxes: {len(lines)}")
            for line in lines:
                print(" ", line)
        else:
            print("LABEL FILE MISSING")

