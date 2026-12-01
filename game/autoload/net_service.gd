extends Node
## Connection to the authoritative game server (autoload "NetService").
## The server decides hits, damage, loot and extraction; the client only predicts and displays.
##
## Stage 0 / OPS-001: there is no game server yet, so the status is NOT_CONFIGURED.
## The UDP (ENet) connection test is wired in OPS-004 / OPS-005.

enum Status { NOT_CONFIGURED, CONNECTING, CONNECTED, FAILED }

var status: Status = Status.NOT_CONFIGURED
var status_message := "Not set up yet (arrives in OPS-004)."


func status_name() -> String:
	return Status.keys()[status]


func _set_status(new_status: Status, message: String) -> void:
	status = new_status
	status_message = message
	EventBus.net_status_changed.emit(status, status_message)
