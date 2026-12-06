#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include "secrets.h"

String idToken = "";
String lastSummary = "";
int lastCode = 0;
unsigned long lastSignIn = 0;
unsigned long lastRead = 0;
unsigned long lastSensors = 0;

String docUrl = "https://firestore.googleapis.com/v1/projects/carmen-6a07c/databases/(default)/documents/";

String request(String method, String url, String body) {
  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;
  http.begin(client, url);
  http.addHeader("Content-Type", "application/json");
  http.addHeader("Referer", "https://carmen-6a07c.web.app/");
  if (idToken.length() > 0) {
    http.addHeader("Authorization", "Bearer " + idToken);
  }
  lastCode = http.sendRequest(method.c_str(), body);
  String response = http.getString();
  http.end();
  return response;
}

String getValue(String text, String key) {
  int start = text.indexOf("\"" + key + "\"");
  if (start < 0) {
    return "";
  }
  start = text.indexOf(": ", start) + 2;
  if (text.charAt(start) == '{') {
    start = text.indexOf(": ", start) + 2;
  }
  String result = "";
  if (text.charAt(start) == '"') {
    int end = text.indexOf("\"", start + 1);
    result = text.substring(start + 1, end);
  } else {
    int end = text.indexOf("\n", start);
    result = text.substring(start, end);
    result.trim();
  }
  return result;
}

bool signIn() {
  idToken = "";
  String url = "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=" FIREBASE_API_KEY;
  String body = "{\"email\":\"" ROBOT_EMAIL "\",\"password\":\"" ROBOT_PASSWORD "\",\"returnSecureToken\":true}";
  String response = request("POST", url, body);
  Serial.print("Sign in code: ");
  Serial.println(lastCode);
  if (lastCode != 200) {
    Serial.println(response);
    return false;
  }
  idToken = getValue(response, "idToken");
  lastSignIn = millis();
  return idToken.length() > 0;
}

void writeMessage(String message) {
  String body = "{\"fields\":{\"message\":{\"stringValue\":\"" + message + "\"}}}";
  String response = request("PATCH", docUrl + "status/robot?updateMask.fieldPaths=message", body);
  Serial.print("Write code: ");
  Serial.println(lastCode);
  if (lastCode != 200) {
    Serial.println(response);
  }
}

void writeSensors(bool flame, bool smoke, int distance) {
  String url = docUrl + "status/robot?updateMask.fieldPaths=flame&updateMask.fieldPaths=smoke&updateMask.fieldPaths=distance";
  String body = "{\"fields\":{";
  body += "\"flame\":{\"booleanValue\":" + String(flame ? "true" : "false") + "},";
  body += "\"smoke\":{\"booleanValue\":" + String(smoke ? "true" : "false") + "},";
  body += "\"distance\":{\"integerValue\":\"" + String(distance) + "\"}";
  body += "}}";
  String response = request("PATCH", url, body);
  Serial.print("Sensors code: ");
  Serial.println(lastCode);
  if (lastCode != 200) {
    Serial.println(response);
  }
}

void readCommands() {
  String response = request("GET", docUrl + "commands/robot", "");
  if (lastCode == 401) {
    signIn();
    return;
  }
  if (lastCode != 200) {
    Serial.print("Read code: ");
    Serial.println(lastCode);
    Serial.println(response);
    return;
  }
  String direction = getValue(response, "direction");
  String mode = getValue(response, "mode");
  String pump = getValue(response, "pump");
  String summary = "Direction: " + direction + ", mode: " + mode + ", pump: " + pump;
  if (summary != lastSummary) {
    lastSummary = summary;
    Serial.println(summary);
  }
}

void setup() {
  Serial.begin(115200);
  delay(3000);
  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  Serial.print("Connecting");
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println();
  Serial.print("IP address: ");
  Serial.println(WiFi.localIP());

  if (signIn()) {
    Serial.println("Signed in");
    writeMessage("Robot online");
  }
}

void loop() {
  if (WiFi.status() != WL_CONNECTED) {
    WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
    delay(2000);
    return;
  }
  if (millis() - lastSignIn > 3000000UL) {
    signIn();
  }
  if (millis() - lastRead > 1500) {
    lastRead = millis();
    if (idToken.length() > 0) {
      readCommands();
    }
  }
    if (millis() - lastSensors > 10000) {
    lastSensors = millis();
    if (idToken.length() > 0) {
      bool flame = random(0, 4) == 0;
      bool smoke = random(0, 3) == 0;
      int distance = random(10, 100);
      writeSensors(flame, smoke, distance);
    }
  }
}