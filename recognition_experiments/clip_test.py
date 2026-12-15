import os
import torch
import pillow_avif
from PIL import Image
from transformers import CLIPModel, CLIPProcessor

# =========================================================
# CONFIGURATION
# =========================================================

MODEL_NAME = "openai/clip-vit-base-patch32"
IMAGE_FOLDER = r"test_images"

classes = [
    "apple", "avocado", "banana", "beef", "bell pepper",
    "cabbage", "carrot", "cashew nut", "cauliflower",
    "cherry tomato", "chicken", "corn", "cucumber", "date",
    "egg", "eggplant", "fish", "garlic", "ginger",
    "green beans", "lamb", "lemon", "mushroom", "orange",
    "peach", "pear", "pineapple", "pomegranate", "potato",
    "red onion", "tomato", "walnut", "white onion", "zucchini",
    "rice", "salad"
]

# =========================================================
# DEVICE
# =========================================================

device = "cuda" if torch.cuda.is_available() else "cpu"

print("=" * 70)
print("AI COLDGUARD - CLIP FOOD IDENTIFICATION TEST")
print("=" * 70)
print(f"Device: {device}")

if device == "cuda":
    print(f"GPU: {torch.cuda.get_device_name(0)}")

# =========================================================
# LOAD MODEL
# =========================================================

print("\nLoading CLIP model...")

processor = CLIPProcessor.from_pretrained(MODEL_NAME)
model = CLIPModel.from_pretrained(MODEL_NAME).to(device)

model.eval()

print("CLIP loaded successfully!")

# =========================================================
# PREPARE FOOD CLASSES
# =========================================================

prompts = [
    f"a photo of {name}"
    for name in classes
]

print(f"\nPreparing {len(classes)} food categories...")

text_inputs = processor(
    text=prompts,
    return_tensors="pt",
    padding=True
).to(device)

# Extract text embeddings
with torch.no_grad():
    text_features = model.get_text_features(**text_inputs)

    # Transformers compatibility
    if hasattr(text_features, "pooler_output"):
        text_features = text_features.pooler_output

    # Normalize embeddings
    text_features = text_features / text_features.norm(
        dim=-1,
        keepdim=True
    )

# =========================================================
# LOAD TEST IMAGES
# =========================================================

if not os.path.exists(IMAGE_FOLDER):
    print(f"\nERROR: Folder '{IMAGE_FOLDER}' not found!")
    exit()

files = [
    f for f in os.listdir(IMAGE_FOLDER)
    if f.lower().endswith(
        (".jpg", ".jpeg", ".png", ".webp", ".bmp", ".avif")
    )
]

if len(files) == 0:
    print("\nERROR: No images found in test_images folder!")
    exit()

print(f"\nImages found: {len(files)}")
print("=" * 70)

# =========================================================
# TEST EACH IMAGE
# =========================================================

for filename in files:

    path = os.path.join(IMAGE_FOLDER, filename)

    image = Image.open(path).convert("RGB")

    inputs = processor(
        images=image,
        return_tensors="pt"
    ).to(device)

    # Extract image embeddings
    with torch.no_grad():

        image_features = model.get_image_features(**inputs)

        # Transformers compatibility
        if hasattr(image_features, "pooler_output"):
            image_features = image_features.pooler_output

        # Normalize embeddings
        image_features = image_features / image_features.norm(
            dim=-1,
            keepdim=True
        )

        # Calculate similarity between image and food categories
        similarity = (
            image_features @ text_features.T
        ).squeeze(0)

        # Retrieve the 5 most similar categories
        top_indices = similarity.topk(5).indices

    # =====================================================
    # DISPLAY RESULTS
    # =====================================================

    print(f"\nIMAGE: {filename}")
    print("-" * 50)

    for rank, idx in enumerate(top_indices, 1):

        index = idx.item()
        score = similarity[index].item()

        print(
            f"{rank}. {classes[index]} - {score:.4f}"
        )

# =========================================================
# END
# =========================================================

print("\n" + "=" * 70)
print("TEST COMPLETE")
print("=" * 70)