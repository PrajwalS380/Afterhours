#!/usr/bin/env python3
"""Writes the Firebase app values for push notifications into game/core/firebase_config.gd (D-1279).

Reads the owner's google-services.json from the environment variable AH_GOOGLE_SERVICES_JSON (a GitHub secret) and
picks the Android app whose package matches this build. The four values are public app identifiers (Firebase puts the
same values into every Android app), but they are never printed here. Usage: firebase_config.py <package_name>
"""
import json
import os
import re
import sys

CONFIG = "game/core/firebase_config.gd"


def main() -> int:
    package = sys.argv[1]
    raw = os.environ.get("AH_GOOGLE_SERVICES_JSON", "").strip()
    if not raw:
        print("Push notifications: no google-services.json (secret AH_GOOGLE_SERVICES_JSON) — the switch stays hidden.")
        return 0
    try:
        data = json.loads(raw)
    except ValueError:
        print("::error::AH_GOOGLE_SERVICES_JSON is not valid JSON (paste the whole google-services.json)")
        return 1
    project = data.get("project_info", {})
    client = next((c for c in data.get("client", [])
                   if c.get("client_info", {}).get("android_client_info", {}).get("package_name") == package), None)
    if client is None:
        print(f"Push notifications: google-services.json has no Android app for {package} — the switch stays hidden.")
        return 0
    keys = client.get("api_key", [])
    values = {
        "APP_ID": client.get("client_info", {}).get("mobilesdk_app_id", ""),
        "API_KEY": keys[0].get("current_key", "") if keys else "",
        "PROJECT_ID": project.get("project_id", ""),
        "SENDER_ID": project.get("project_number", ""),
    }
    checks = {
        "APP_ID": r"^1:[0-9]+:android:[0-9a-f]+$",
        "API_KEY": r"^[A-Za-z0-9_-]{30,60}$",
        "PROJECT_ID": r"^[a-z0-9-]{4,40}$",
        "SENDER_ID": r"^[0-9]{6,20}$",
    }
    for name, pattern in checks.items():
        if not re.match(pattern, values[name]):
            print(f"::error::google-services.json: {name} is missing or unexpected")
            return 1
    with open(CONFIG, encoding="utf-8") as f:
        text = f.read()
    for name, value in values.items():
        text, n = re.subn(rf'^const {name} := .*$', f'const {name} := "{value}"', text, flags=re.M)
        if n != 1:
            print(f"::error::{CONFIG} has no line for {name}")
            return 1
    with open(CONFIG, "w", encoding="utf-8") as f:
        f.write(text)
    print(f"Push notifications: Firebase app for {package} set (project {values['PROJECT_ID']}).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
