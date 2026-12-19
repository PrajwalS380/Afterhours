extends RefCounted
## Google sign-in settings (ACC-002, D-1179). NOT secret: an OAuth "Web client ID" is public by design (Google checks
## the app's package and signing key, not this ID). CI writes it from the GitHub variable AH_GOOGLE_WEB_CLIENT_ID;
## while empty, every Google button stays hidden.

const WEB_CLIENT_ID := ""
