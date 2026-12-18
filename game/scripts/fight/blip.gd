class_name Blip
extends RefCounted
## Placeholder sound effects made in code (a metronome tick, a hit, a miss),
## so the rhythm modes have audio before real sounds exist.

const RATE := 22050

const SOUNDS := {
	"tick": [1320.0, 0.04, 0.30, true],
	"tock": [880.0, 0.06, 0.35, true],
	"hit": [1760.0, 0.05, 0.22, false],
	"miss": [180.0, 0.12, 0.30, true],
	"catch": [1040.0, 0.25, 0.25, false],
}


static func build_all() -> Dictionary:
	var out := {}
	for sound in SOUNDS:
		var s: Array = SOUNDS[sound]
		out[sound] = make(s[0], s[1], s[2], s[3])
	# Cooking (#602, Grill the Fish): a sizzle that grows with the rhythm,
	# and a hiss of steam when it's perfect.
	out["sizzle1"] = sizzle(0.22, 0.10, 3)
	out["sizzle2"] = sizzle(0.28, 0.17, 4)
	out["sizzle3"] = sizzle(0.34, 0.25, 5)
	out["steam"] = steam(0.6, 0.18)
	# Fog Navigation (#768): the wash of surf on rocks nearby.
	out["surf"] = surf(0.9, 0.3)
	return out


## A sizzle: hiss with crackles, `pops` of them, fading out.
static func sizzle(length: float, volume: float, seed: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var count := int(RATE * length)
	var data := PackedByteArray()
	data.resize(count * 2)
	var last := 0.0
	var pop_at := {}
	for k in seed * 3:
		pop_at[rng.randi_range(0, count - 200)] = rng.randf_range(0.6, 1.0)
	var pop := 0.0
	for i in count:
		var white := rng.randf_range(-1.0, 1.0)
		var hiss := white - last * 0.6   # a little brighter than white noise
		last = white
		if pop_at.has(i):
			pop = pop_at[i]
		pop *= 0.985
		var fade := 1.0 - float(i) / count
		var attack := minf(1.0, float(i) / 200.0)
		var v := (hiss * 0.5 + white * pop) * fade * attack * volume
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	return _wav(data)


## Steam: a soft hiss that swells and dies away.
static func steam(length: float, volume: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var count := int(RATE * length)
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	for i in count:
		var white := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, white, 0.35)
		var u := float(i) / count
		var swell := sin(PI * u) * (1.0 - u * 0.4)
		data.encode_s16(i * 2, int(clampf((white - low) * swell * volume * 1.6, -1.0, 1.0) * 32767.0))
	return _wav(data)


## Surf: a low wash of noise that swells and falls back, like a wave on rocks.
static func surf(length: float, volume: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var count := int(RATE * length)
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	for i in count:
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.08)
		var u := float(i) / count
		var swell := sin(PI * minf(u * 1.6, 1.0)) * (1.0 - u) + (1.0 - u) * 0.3
		data.encode_s16(i * 2, int(clampf(low * swell * volume * 4.0, -1.0, 1.0) * 32767.0))
	return _wav(data)


static func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream


## A short tone that fades out. `square` gives a chiptune edge.
static func make(freq: float, length: float, volume: float, square: bool) -> AudioStreamWAV:
	var count := int(RATE * length)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / RATE
		var wave := sin(TAU * freq * t)
		if square:
			wave = signf(wave) * 0.6
		var fade := 1.0 - float(i) / count
		var attack := minf(1.0, float(i) / 40.0)
		data.encode_s16(i * 2, int(clampf(wave * fade * fade * attack * volume, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream
