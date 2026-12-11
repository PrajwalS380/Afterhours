class_name FaceFrame
extends RefCounted
## One moment of a face in an avatar video call (PHN-005, D-1202): ten small numbers, never a picture.
## Byte 0 is the version; then one byte each for the face shapes (0–255 = 0–1) and the head turn (128 = straight).
## 11 bytes in all, sent about 10 times a second (~110 bytes/s). The server refuses anything over 16 bytes, so a
## camera picture can never travel this way, even by mistake.

const VERSION := 1
const SHAPES := ["talk", "smile", "laugh", "surprise", "sad", "blink", "wink"]
const TURNS := ["yaw", "pitch", "roll"]
const SIZE := 1 + 7 + 3


## {shape: 0–1, yaw/pitch/roll: −1–1} → 11 bytes. Missing values are neutral.
static func encode(face: Dictionary) -> PackedByteArray:
	var b := PackedByteArray()
	b.append(VERSION)
	for s in SHAPES:
		b.append(int(round(clampf(float(face.get(s, 0.0)), 0.0, 1.0) * 255.0)))
	for t in TURNS:
		b.append(int(round((clampf(float(face.get(t, 0.0)), -1.0, 1.0) + 1.0) * 127.5)))
	return b


## 11 bytes → the same dictionary; {} for anything that isn't a face frame.
static func decode(b: PackedByteArray) -> Dictionary:
	if b.size() != SIZE or b[0] != VERSION:
		return {}
	var out := {}
	for i in SHAPES.size():
		out[SHAPES[i]] = b[1 + i] / 255.0
	for i in TURNS.size():
		out[TURNS[i]] = b[1 + SHAPES.size() + i] / 127.5 - 1.0
	return out
