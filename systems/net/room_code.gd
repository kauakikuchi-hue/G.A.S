class_name RoomCode
extends RefCounted
## O código da sala: o endereço de quem hospeda, escrito em dez letras fáceis de ditar.

## Sem I, L, O e U, que se confundem.
const LETTERS: String = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const LENGTH: int = 10


static func encode(ip: String, port: int) -> String:
	var parts: PackedStringArray = ip.split(".")
	if parts.size() != 4 or port < 1 or port > 65535:
		return ""
	var value: int = 0
	for part: String in parts:
		if not part.is_valid_int() or part.to_int() < 0 or part.to_int() > 255:
			return ""
		value = value << 8 | part.to_int()
	value = value << 16 | port
	# Dois bits de conferência: letra trocada quase sempre aparece.
	value = value << 2 | _check(value)
	var code: String = ""
	for i: int in LENGTH:
		code = LETTERS[value & 31] + code
		value >>= 5
	return code.insert(5, "-")


## {"ip": String, "port": int}, ou vazio se o código não presta.
static func decode(code: String) -> Dictionary:
	var clean: String = code.to_upper().replace("-", "").replace(" ", "")
	clean = clean.replace("O", "0").replace("I", "1").replace("L", "1")
	if clean.length() != LENGTH:
		return {}
	var value: int = 0
	for letter: String in clean:
		var digit: int = LETTERS.find(letter)
		if digit < 0:
			return {}
		value = value << 5 | digit
	var body: int = value >> 2
	if _check(body) != value & 3 or body & 0xFFFF == 0:
		return {}
	var ip: PackedStringArray = PackedStringArray()
	for shift: int in [40, 32, 24, 16]:
		ip.append(str(body >> shift & 255))
	return {"ip": ".".join(ip), "port": body & 0xFFFF}


static func _check(value: int) -> int:
	var sum: int = 0
	while value > 0:
		sum = sum * 3 + (value & 31)
		value >>= 5
	return sum % 4


## O endereço desta máquina na rede de casa, ou vazio.
static func home_address() -> String:
	var fallback: String = ""
	for address: String in IP.get_local_addresses():
		if address.begins_with("192.168.") or address.begins_with("10."):
			return address
		if address.begins_with("172.") and address.split(".")[1].to_int() in range(16, 32):
			fallback = address
	return fallback
