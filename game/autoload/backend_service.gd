extends Node
## The ONLY place the game talks to the platform backend (autoload "BackendService").
## Rule (OPS-009): no direct Nakama SDK calls anywhere else, so the provider can be swapped later.
##
## Stage 0 / OPS-001: there is no backend yet, so the status is NOT_CONFIGURED.
## Nakama sign-in (device ID, dev builds only, decision D-27) is wired in OPS-005.

enum Status { NOT_CONFIGURED, CONNECTING, CONNECTED, FAILED }

var status: Status = Status.NOT_CONFIGURED
var status_message := "Not set up yet (arrives in OPS-005)."


func status_name() -> String:
	return Status.keys()[status]


func _set_status(new_status: Status, message: String) -> void:
	status = new_status
	status_message = message
	EventBus.backend_status_changed.emit(status, status_message)
