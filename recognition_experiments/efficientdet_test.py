import cv2
import numpy as np
from ai_edge_litert.interpreter import Interpreter

# 1. Charger le modèle
interpreter = Interpreter(
    model_path="efficientdet_lite0.tflite"
)
interpreter.allocate_tensors()

input_details = interpreter.get_input_details()
output_details = interpreter.get_output_details()

# 2. Charger l'image
image = cv2.imread("test_objects.jpg")

if image is None:
    raise ValueError("Impossible de charger l'image.")

height, width = image.shape[:2]

# 3. Préparer l'image pour le modèle
resized = cv2.resize(image, (320, 320))
input_data = np.expand_dims(resized, axis=0)
input_data = cv2.cvtColor(
    input_data[0], cv2.COLOR_BGR2RGB
)
input_data = np.expand_dims(input_data, axis=0)
input_data = input_data.astype(np.uint8)

# 4. Exécuter la détection
interpreter.set_tensor(
    input_details[0]["index"], input_data
)
interpreter.invoke()

boxes = interpreter.get_tensor(output_details[0]["index"])[0]
classes = interpreter.get_tensor(output_details[1]["index"])[0]
scores = interpreter.get_tensor(output_details[2]["index"])[0]
count = int(interpreter.get_tensor(output_details[3]["index"])[0])

# 5. Charger les noms des classes
with open("coco_labels.txt", "r") as f:
    labels = [line.strip() for line in f.readlines()]

# 6. Afficher les résultats
print(f"\nNombre de détections : {count}")

for i in range(count):
    if scores[i] < 0.30:
        continue

    class_id = int(classes[i])

    if class_id < 0 or class_id >= len(labels):
        continue

    object_name = labels[class_id]

    ymin, xmin, ymax, xmax = boxes[i]

    x1 = int(xmin * width)
    y1 = int(ymin * height)
    x2 = int(xmax * width)
    y2 = int(ymax * height)

    print(
        f"Objet : {object_name} | "
        f"Confiance : {scores[i]:.2%}"
    )

    cv2.rectangle(
        image, (x1, y1), (x2, y2), (0, 255, 0), 2
    )

    cv2.putText(
        image,
        f"{object_name} {scores[i]:.0%}",
        (x1, max(y1 - 10, 20)),
        cv2.FONT_HERSHEY_SIMPLEX,
        0.6,
        (0, 255, 0),
        2
    )

# 7. Afficher l'image
cv2.imshow("EfficientDet-Lite0 Detection", image)
cv2.waitKey(0)
cv2.destroyAllWindows()