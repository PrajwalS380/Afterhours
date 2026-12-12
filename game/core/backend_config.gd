extends RefCounted
## Where dev builds find the backend (OPS-005).
## BASE_URL stays empty until the Oracle dev server has its DuckDNS name (OPS-006, D-24);
## while empty, the Connect button explains that the server is not set up yet.
## Tests and CI can point the app elsewhere with BackendService.configure().

## "dev" or "prod" (OPS-015, D-1177): CI writes "prod" into release builds together with the production URL and key.
const ENVIRONMENT := "dev"

## Example: "https://afterhours-dev.duckdns.org"
const BASE_URL := ""

## Nakama "server key". NOT a secret: it ships inside every APK and only stops casual misuse.
## Real protection is session tokens + server-side checks. Must match NAKAMA_SERVER_KEY in infra/.
const SERVER_KEY := "ahdev-5ed1e343e57ece3c622e1c7f"
