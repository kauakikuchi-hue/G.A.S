class_name PilotFrame
extends RefCounted
## O que um jogador apertou num quadro, em poucos bytes, para viajar pela rede.

const SIZE: int = 10
const POINTER_BIT: int = 31
const CM: float = 100.0

var bits: int = 0
var move: Vector2 = Vector2.ZERO
## Ponto do chão sob o cursor; só vale com `pointer`.
var aim: Vector3 = Vector3.ZERO
var pointer: bool = false


func pack() -> PackedByteArray:
	var data: PackedByteArray = PackedByteArray()
	data.resize(SIZE)
	data.encode_u32(0, bits | (int(pointer) << POINTER_BIT))
	data.encode_s8(4, roundi(clampf(move.x, -1.0, 1.0) * 127.0))
	data.encode_s8(5, roundi(clampf(move.y, -1.0, 1.0) * 127.0))
	data.encode_s16(6, clampi(roundi(aim.x * CM), -32000, 32000))
	data.encode_s16(8, clampi(roundi(aim.z * CM), -32000, 32000))
	return data


static func unpack(data: PackedByteArray, at: int = 0) -> PilotFrame:
	var frame: PilotFrame = PilotFrame.new()
	if data.size() < at + SIZE:
		return frame
	var raw: int = data.decode_u32(at)
	frame.pointer = raw >> POINTER_BIT & 1 == 1
	frame.bits = raw & ~(1 << POINTER_BIT)
	var stick: Vector2 = Vector2(data.decode_s8(at + 4), data.decode_s8(at + 5)) / 127.0
	frame.move = stick.limit_length(1.0)
	frame.aim = Vector3(data.decode_s16(at + 6) / CM, 0.0, data.decode_s16(at + 8) / CM)
	return frame
