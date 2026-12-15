
import cv2

camera = cv2.VideoCapture(0)

if not camera.isOpened():
    print("ERROR: Webcam inaccessible")
    exit()

print("Webcam connected successfully!")
print("Press Q to quit.")

while True:
    success, frame = camera.read()

    if not success:
        print("Video reading error")
        break

    cv2.imshow("AI COLDGUARD - Webcam Test", frame)

    if cv2.waitKey(1) & 0xFF == ord('q'):
        break

camera.release()
cv2.destroyAllWindows()
