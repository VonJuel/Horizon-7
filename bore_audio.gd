extends RefCounted

const VOICES = [
	[preload("res://assets/bore/fragment0.wav"), preload("res://assets/bore/fragment1.wav")],
	[preload("res://assets/bore/dialog0.wav"), preload("res://assets/bore/dialog1.wav")]
]
const RATE := 11025

static func make(kind: int, seed_value: int) -> AudioStream:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var duration := rng.randf_range(7.0, 10.0)
	var voice: AudioStream
	if kind in [1, 2]:
		voice = VOICES[kind - 1][rng.randi_range(0, 1)]
		duration = maxf(duration, voice.get_length() + 0.6)
	var bed := _fractures(rng, duration)
	if not voice:
		return bed
	# Let the mixer preserve the voice sample rate and the length of both tracks.
	var mix := AudioStreamSynchronized.new()
	mix.stream_count = 2
	mix.set_sync_stream(0, bed)
	mix.set_sync_stream_volume(0, -13.0)
	mix.set_sync_stream(1, voice)
	# The filtered recordings peak at -9 dB or less.
	mix.set_sync_stream_volume(1, 6.0)
	return mix

static func _fractures(rng: RandomNumberGenerator, seconds: float) -> AudioStreamWAV:
	var count := int(seconds * RATE)
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var echo := PackedFloat32Array()
	echo.resize(rng.randi_range(930, 1720))
	var tap := 0
	var next := rng.randi_range(2400, 10000)
	var rumble := 0.0
	var grit := 0.0
	var impact := 0.0
	var damping := 0.0
	var resonance := 0.0
	var speed := 0.0
	var stiffness := 0.0
	for i in count:
		if i == next:
			# A pressure release is often followed by several smaller cracks.
			impact = rng.randf_range(0.24, 0.82)
			damping = rng.randf_range(0.982, 0.9992)
			stiffness = rng.randf_range(0.002, 0.018)
			next += rng.randi_range(300, 2400) if rng.randf() < 0.6 else rng.randi_range(4900, 18000)
		var noise := rng.randf() * 2.0 - 1.0
		rumble += (noise - rumble) * 0.043
		grit += (noise - grit) * 0.47
		speed = (speed - resonance * stiffness + noise * impact * 0.004) * 0.997
		resonance += speed
		var sample := rumble * 0.62 + grit * (0.029 + impact) + resonance * 0.45 + echo[tap] * 0.39
		impact *= damping
		echo[tap] = sample
		tap = (tap + 1) % echo.size()
		var fade := minf(1.0, minf(i * 0.0004, (count - i) * 0.0002))
		pcm.encode_s16(i * 2, int(clampf(sample * fade, -0.98, 0.98) * 32767))
	var bed := AudioStreamWAV.new()
	bed.format = AudioStreamWAV.FORMAT_16_BITS
	bed.mix_rate = RATE
	bed.data = pcm
	return bed
