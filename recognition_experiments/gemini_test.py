
import os
import glob
import time
from google import genai
from PIL import Image

# Gemini client
client = genai.Client(api_key=os.environ["GEMINI_API_KEY"])

IMAGE_FOLDER = r"test_images"

# Expected labels, in the EXACT order of your 12 phone photos
EXPECTED = [
    "apple",
    "celery",
    "courgette",
    "cucumber",
    "green onion",
    "lettuce",
    "pear",
    "lime",
    "clementine",
    "zucchini",
    "date",
    "pomegranate"
]

PROMPT = """
Identify the food product visible in this image.

Rules:
- Focus on the main product.
- Do not guess if the image is unclear.
- Distinguish similar products carefully (for example cucumber vs zucchini,
  lime vs lemon, clementine vs orange).
- Return ONLY:
Product: <name>
Alternative: <name or None>
"""

files = sorted(
    [
        f for f in glob.glob(os.path.join(IMAGE_FOLDER, "*"))
        if f.lower().endswith((".jpg", ".jpeg", ".png", ".webp", ".avif"))
    ]
)

print(f"Found {len(files)} images\n")

for i, file in enumerate(files):
    print("=" * 50)
    print(f"Image {i+1}: {os.path.basename(file)}")
    print(f"Expected: {EXPECTED[i] if i < len(EXPECTED) else 'Unknown'}")

    try:
        img = Image.open(file).convert("RGB")

        response = client.models.generate_content(
            model="gemini-3.8-flash",
            contents=[
                PROMPT,
                img
            ]
        )

        print(response.text.strip())

    except Exception as e:
        print("ERROR:", e)

    time.sleep(1)
