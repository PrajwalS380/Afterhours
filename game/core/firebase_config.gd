extends RefCounted
## Firebase app values for push notifications (HUB-005, D-1279). NOT secret: they identify our Firebase app and ship
## inside every Android app that uses Firebase. CI writes them from the GitHub secret AH_GOOGLE_SERVICES_JSON (the
## owner's google-services.json) for the app's package; while empty, the push switch stays hidden.

const APP_ID := ""
const API_KEY := ""
const PROJECT_ID := ""
const SENDER_ID := ""
