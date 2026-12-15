
#include <Arduino.h>
#include <WiFi.h>
#include <PubSubClient.h>
#include <DHT.h>
#include <esp_task_wdt.h>
#include <esp_idf_version.h>

// Wi-Fi
#include "secrets.h" // WIFI_SSID and WIFI_PASSWORD, see secrets.example.h

// MQTT
const char* MQTT_SERVER = "192.168.1.150";
const int MQTT_PORT = 1883;
const char* MQTT_SENSOR_TOPIC = "coldguard/sensors";
const char* MQTT_ALERT_TOPIC = "coldguard/alerts";

// DHT22
#define DHTPIN 4
#define DHTTYPE DHT22

// LEDs
#define RED_LED 18
#define GREEN_LED 21
#define YELLOW_LED 23

// Watchdog
#define WDT_TIMEOUT 10

DHT dht(DHTPIN, DHTTYPE);
WiFiClient espClient;
PubSubClient mqtt(espClient);

unsigned long previousMillis = 0;
const unsigned long interval = 2500;

// Current LED state
String currentSeverity = "";

// LED control
void setLEDs(bool red, bool yellow, bool green) {
    digitalWrite(RED_LED, red ? HIGH : LOW);
    digitalWrite(YELLOW_LED, yellow ? HIGH : LOW);
    digitalWrite(GREEN_LED, green ? HIGH : LOW);
}

void applySeverity(String severity) {
    severity.trim();
    severity.toLowerCase();

    if (severity == "high") {
        setLEDs(true, false, false);
        Serial.println("LED STATUS: RED - HIGH INCIDENT");
    }
    else if (severity == "medium") {
        setLEDs(false, true, false);
        Serial.println("LED STATUS: YELLOW - MEDIUM INCIDENT");
    }
    else if (severity == "low" || severity == "normal") {
        setLEDs(false, false, true);
        Serial.println("LED STATUS: GREEN - LOW / NORMAL");
    }
    else {
        setLEDs(false, false, false);
        Serial.println("Unknown severity - LEDs OFF");
        return;
    }

    currentSeverity = severity;
}

// MQTT incoming messages

void mqttCallback(char* topic, byte* payload, unsigned int length) {

    String message = "";

    for (unsigned int i = 0; i < length; i++) {
        message += (char)payload[i];
    }

    Serial.println("----------------------");
    Serial.print("MQTT received: ");
    Serial.println(message);

    if (String(topic) != MQTT_ALERT_TOPIC) {
        return;
    }

    // Extract severity while tolerating JSON whitespace
    int keyPosition = message.indexOf("\"severity\"");

    if (keyPosition == -1) {
        Serial.println("Severity field not found!");
        return;
    }

    int colonPosition = message.indexOf(":", keyPosition);

    if (colonPosition == -1) {
        Serial.println("Invalid JSON format!");
        return;
    }

    int valueStart = colonPosition + 1;

    while (valueStart < message.length() &&
           isspace(message[valueStart])) {
        valueStart++;
    }

    if (valueStart >= message.length() ||
        message[valueStart] != '"') {
        Serial.println("Invalid severity value!");
        return;
    }

    valueStart++;

    int valueEnd = message.indexOf('"', valueStart);

    if (valueEnd == -1) {
        Serial.println("Invalid severity value!");
        return;
    }

    String severity = message.substring(valueStart, valueEnd);

    applySeverity(severity);
}

// Initialize watchdog
void initWatchdog() {
#if ESP_IDF_VERSION_MAJOR >= 5
    esp_task_wdt_config_t config;
    config.timeout_ms = WDT_TIMEOUT * 1000;
    config.idle_core_mask = 0;
    config.trigger_panic = true;
    esp_task_wdt_init(&config);
#else
    esp_task_wdt_init(WDT_TIMEOUT, true);
#endif

    esp_task_wdt_add(NULL);
}

// Connect Wi-Fi
void connectWiFi() {
    Serial.println("\n--- WIFI DIAGNOSTICS ---");

    WiFi.disconnect(true);
    delay(500);

    WiFi.mode(WIFI_STA);
    WiFi.setSleep(false);
    WiFi.setScanMethod(WIFI_ALL_CHANNEL_SCAN);

    Serial.println("Connecting to Wi-Fi...");
    WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

    unsigned long start = millis();

    while (WiFi.status() != WL_CONNECTED &&
           millis() - start < 20000) {
        esp_task_wdt_reset();
        delay(500);
        Serial.print(".");
    }

    Serial.println();

    if (WiFi.status() == WL_CONNECTED) {
        Serial.println("WIFI CONNECTED!");
        Serial.println(WiFi.localIP());
    } else {
        Serial.println("WIFI CONNECTION FAILED!");
    }
}

// Connect MQTT
void reconnectMQTT() {
    if (WiFi.status() != WL_CONNECTED || mqtt.connected())
        return;

    Serial.println("Connecting to MQTT...");

    if (mqtt.connect("ESP32_DHT22")) {
        Serial.println("MQTT connected!");

        mqtt.subscribe(MQTT_ALERT_TOPIC);
        Serial.println("Subscribed to incident alerts!");
    } else {
        Serial.print("MQTT error: ");
        Serial.println(mqtt.state());
    }
}

// Read DHT22 and publish
void readSensor() {
    float temperature = dht.readTemperature();
    float humidity = dht.readHumidity();

    if (isnan(temperature) || isnan(humidity)) {
        Serial.println("DHT22 reading error!");
        return;
    }

    String payload = "{";
    payload += "\"temperature\":" + String(temperature, 1) + ",";
    payload += "\"humidite\":" + String(humidity, 1);
    payload += "}";

    Serial.println("----------------------");
    Serial.printf("Temperature: %.1f C\n", temperature);
    Serial.printf("Humidity: %.1f %%\n", humidity);

    if (mqtt.connected()) {
        if (mqtt.publish(MQTT_SENSOR_TOPIC, payload.c_str())) {
            Serial.println("MQTT sensor message sent!");
        } else {
            Serial.println("MQTT publish failed!");
        }
    }
}

void setup() {
    Serial.begin(115200);
    delay(500);

    Serial.println("\nAI COLDGUARD - ESP32 START");

    pinMode(RED_LED, OUTPUT);
    pinMode(YELLOW_LED, OUTPUT);
    pinMode(GREEN_LED, OUTPUT);

    setLEDs(false, false, false);

    initWatchdog();
    dht.begin();

    mqtt.setServer(MQTT_SERVER, MQTT_PORT);
    mqtt.setCallback(mqttCallback);
    mqtt.setSocketTimeout(2);

    connectWiFi();
}

void loop() {
    esp_task_wdt_reset();

    if (WiFi.status() != WL_CONNECTED)
        connectWiFi();

    if (!mqtt.connected())
        reconnectMQTT();

    mqtt.loop();

    if (millis() - previousMillis >= interval) {
        previousMillis = millis();
        readSensor();
    }

    delay(10);
}
