#include <Arduino.h>

void setup() {
    Serial.begin(115200);
}

void loop() {
    Serial.print("uptime_ms=");
    Serial.println(millis());
    delay(1000);
}
