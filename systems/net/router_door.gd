class_name RouterDoor
extends RefCounted
## Pede ao roteador para deixar os amigos entrarem de fora de casa (UPnP). Só acontece quando
## o jogador abre a sala para a internet, e a porta é fechada ao sair.

## Endereço de fora de casa, ou vazio se o roteador não ajudou.
signal answered(address: String)

const LEASE_SECONDS: int = 6 * 3600

var _thread: Thread
var _port: int = 0
var _upnp: UPNP
var _opened: bool = false


func open(port: int) -> void:
	_port = port
	_thread = Thread.new()
	_thread.start(_ask)


func close() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()
	_thread = null
	if _opened:
		_upnp.delete_port_mapping(_port, "UDP")
	_opened = false


func _ask() -> void:
	_upnp = UPNP.new()
	var address: String = ""
	if _upnp.discover() == UPNP.UPNP_RESULT_SUCCESS:
		var gateway: UPNPDevice = _upnp.get_gateway()
		if gateway and gateway.is_valid_gateway():
			var result: int = _upnp.add_port_mapping(_port, _port, "GAS", "UDP", LEASE_SECONDS)
			_opened = result == UPNP.UPNP_RESULT_SUCCESS
			if _opened:
				address = _upnp.query_external_address()
	answered.emit.call_deferred(address)
