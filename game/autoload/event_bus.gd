extends Node
## Global signal hub (autoload "EventBus").
## Systems announce things here instead of holding references to each other,
## so screens and services stay loosely coupled.

## BackendService status changed. `status` is a BackendService.Status value.
signal backend_status_changed(status: int, message: String)

## NetService (game server connection) status changed. `status` is a NetService.Status value.
signal net_status_changed(status: int, message: String)

## Round-trip time to the game server in milliseconds.
signal net_latency_changed(latency_ms: int)

## A player setting changed. `key` is "section/key", e.g. "graphics/quality_tier".
signal settings_changed(key: String, value: Variant)
