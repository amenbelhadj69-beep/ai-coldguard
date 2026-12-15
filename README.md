# AI COLDGUARD

A prototype for monitoring cold storage and checking in refrigerated products.

## Setup

- **ESP32** reads temperature and humidity from a DHT22 every 2.5 seconds and sends them over MQTT.
- **Raspberry Pi 4** runs the MQTT broker, a FastAPI backend and a SQLite database. Each reading is checked against the limits set for each product. If something is out of range, an incident is logged and an LED on the ESP32 turns red, yellow or green depending on severity.
- **Product recognition:** to register a delivery, a webcam on the Pi takes a photo of the product, and a MobileCLIP model (ONNX, running on the Pi's CPU) compares it to three reference photos per product. The app suggests a match, and the operator confirms or corrects it before the reception is saved.
- **Flutter app** with five tabs: dashboard, product catalog, recognition, reception history and product status.

## Things that took longer than expected

- Stopping the same alert from being logged again and again (duplicates within 30 minutes are now ignored).
- Handling Wi-Fi and MQTT reconnections on the ESP32.
- Choosing a similarity threshold for recognition. The 0.70 currently used is a placeholder until it is tested with more images.

## Still to do

- Calibrate recognition on a proper image set.
- Secure the MQTT broker (it currently allows anonymous connections on the local network).
- Test what happens when the Wi-Fi, broker or camera goes down.

## Tech

IoT, ESP32, Raspberry Pi, MQTT, FastAPI, SQLite, computer vision, Flutter.

## What is in this repository

| Folder | Content |
|---|---|
| `app/` | Flutter app (dashboard, products, recognition, history, status) |
| `firmware/` | ESP32 firmware (PlatformIO): DHT22 readings over MQTT, alert LEDs |
| `recognition_experiments/` | Python scripts used to prepare datasets and try recognition models (CLIP, EfficientDet, Gemini) |

The FastAPI backend that runs on the Raspberry Pi is not included yet. Datasets and model weights are left out because of their size.

## Running it

**Firmware:** copy `firmware/src/secrets.example.h` to `firmware/src/secrets.h`, fill in your Wi-Fi details, set `MQTT_SERVER` in `main.cpp`, then run `pio run -t upload`.

**App:** set `baseUrl` (in `lib/main.dart` and the files in `lib/screens/`) to your backend address, then run `flutter pub get` and `flutter run` inside `app/`.
