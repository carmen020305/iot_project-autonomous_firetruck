#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include "secrets.h"

String idToken = "";

String readJsonValue(String text, String key) {
  String marker = "\"" + key + "\": \"";
  int start = text.indexOf(marker);
  if (start < 0) {
    return "";
  }
  start += marker.length();
  int end = text.indexOf("\"", start);
  return text.substring(start, end);
}

bool signIn() {
  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;
  String url = "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=";
  url += FIREBASE_API_KEY;
  http.begin(client, url);
  http.addHeader("Content-Type", "application/json");
  http.addHeader("Referer", "https://carmen-6a07c.web.app/");
  String body = "{\"email\":\"";
  body += ROBOT_EMAIL;
  body += "\",\"password\":\"";
  body += ROBOT_PASSWORD;
  body += "\",\"returnSecureToken\":true}";
  int code = http.POST(body);
  String response = http.getString();
  http.end();
  Serial.print("Sign in code: ");
  Serial.println(code);
  if (code != 200) {
    Serial.println(response);
    return false;
  }
  idToken = readJsonValue(response, "idToken");
  return idToken.length() > 0;
}

bool writeMessage(String message) {
  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;
  String url = "https://firestore.googleapis.com/v1/projects/carmen-6a07c/databases/(default)/documents/status/robot?updateMask.fieldPaths=message";
  http.begin(client, url);
  http.addHeader("Content-Type", "application/json");
  http.addHeader("Authorization", "Bearer " + idToken);
  http.addHeader("Referer", "https://carmen-6a07c.web.app/");
  String body = "{\"fields\":{\"message\":{\"stringValue\":\"" + message + "\"}}}";
  int code = http.sendRequest("PATCH", body);
  String response = http.getString();
  http.end();
  Serial.print("Write code: ");
  Serial.println(code);
  if (code != 200) {
    Serial.println(response);
    return false;
  }
  return true;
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
    writeMessage("Hello from Pico");
  }
}

void loop() {
}