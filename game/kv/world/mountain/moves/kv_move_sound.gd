class_name KvMoveSound
extends RefCounted
## Numbers from -1 to 1 into a sound, as loud as it goes (K-43, K-44).

const RATE := 22050


static func wav(out: PackedFloat32Array, again := false) -> AudioStreamWAV:
	var top := 0.01
	for x in out:
		top = maxf(top, absf(x))
	var b := PackedByteArray()
	b.resize(out.size() * 2)
	for i in out.size():
		b.encode_s16(i * 2, int(clampf(out[i] / top * 0.9, -1.0, 1.0) * 32767.0))
	var a := AudioStreamWAV.new()
	a.format = AudioStreamWAV.FORMAT_16_BITS
	a.mix_rate = RATE
	a.data = b
	if again:
		a.loop_mode = AudioStreamWAV.LOOP_FORWARD
		a.loop_end = out.size()
	return a
