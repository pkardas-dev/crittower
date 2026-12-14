class_name SfxSynth
extends RefCounted
## Tiny sfxr-style synthesizer: builds short AudioStreamWAV effects at startup,
## so the game needs no external sound files in Stage 1.

enum Wave { SQUARE, SAW, SINE, NOISE, TRIANGLE }

const MIX_RATE: int = 22050


## Sweeps frequency from start_hz to end_hz with a linear-attack / exponential-decay envelope.
static func tone(wave: Wave, start_hz: float, end_hz: float, duration: float, volume: float = 0.5,
		attack: float = 0.005, duty: float = 0.5) -> PackedFloat32Array:
	var count: int = int(duration * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(count)
	var phase: float = 0.0
	var noise_value: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var hz: float = lerpf(start_hz, end_hz, t)
		var prev_phase: float = phase
		phase = fmod(phase + hz / MIX_RATE, 1.0)
		var s: float = 0.0
		match wave:
			Wave.SQUARE:
				s = 1.0 if phase < duty else -1.0
			Wave.SAW:
				s = phase * 2.0 - 1.0
			Wave.SINE:
				s = sin(phase * TAU)
			Wave.TRIANGLE:
				s = 1.0 - 4.0 * absf(phase - 0.5)
			Wave.NOISE:
				if phase < prev_phase:
					noise_value = rng.randf_range(-1.0, 1.0)
				s = noise_value
		var time_s: float = float(i) / MIX_RATE
		var env: float = minf(time_s / maxf(attack, 0.0001), 1.0) * pow(1.0 - t, 2.0)
		out[i] = s * env * volume
	return out


static func mix(a: PackedFloat32Array, b: PackedFloat32Array, b_offset_s: float = 0.0) -> PackedFloat32Array:
	var offset: int = int(b_offset_s * MIX_RATE)
	var out := a.duplicate()
	if out.size() < b.size() + offset:
		out.resize(b.size() + offset)
	for i: int in range(b.size()):
		out[i + offset] += b[i]
	return out


static func to_stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i: int in range(samples.size()):
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = bytes
	return stream


## The Stage 1 sound bank.
static func build_bank() -> Dictionary[StringName, AudioStreamWAV]:
	var bank: Dictionary[StringName, AudioStreamWAV] = {}
	bank[&"swing"] = to_stream(tone(Wave.NOISE, 3000.0, 600.0, 0.12, 0.25, 0.03))
	bank[&"hit"] = to_stream(mix(tone(Wave.NOISE, 2200.0, 400.0, 0.09, 0.45), tone(Wave.SQUARE, 220.0, 90.0, 0.08, 0.3)))
	bank[&"crit"] = to_stream(mix(tone(Wave.SQUARE, 880.0, 1320.0, 0.12, 0.3, 0.002, 0.25), tone(Wave.NOISE, 4000.0, 800.0, 0.1, 0.3)))
	bank[&"mega"] = to_stream(mix(tone(Wave.SQUARE, 660.0, 990.0, 0.1, 0.3, 0.002, 0.25), tone(Wave.SQUARE, 990.0, 1480.0, 0.16, 0.3, 0.002, 0.25), 0.06))
	bank[&"ultra"] = to_stream(mix(mix(tone(Wave.SAW, 140.0, 40.0, 0.35, 0.45), tone(Wave.SQUARE, 1320.0, 1980.0, 0.18, 0.25, 0.002, 0.25)), tone(Wave.NOISE, 1500.0, 200.0, 0.3, 0.35)))
	var godlike := tone(Wave.SAW, 110.0, 30.0, 0.5, 0.45)
	var notes: PackedFloat32Array = [523.25, 659.25, 783.99, 1046.5]
	for n: int in range(notes.size()):
		godlike = mix(godlike, tone(Wave.SQUARE, notes[n], notes[n], 0.14, 0.22, 0.002, 0.3), 0.05 * n)
	bank[&"godlike"] = to_stream(godlike)
	bank[&"coin"] = to_stream(mix(tone(Wave.SQUARE, 1318.5, 1318.5, 0.05, 0.18, 0.001, 0.5), tone(Wave.SQUARE, 1975.5, 1975.5, 0.12, 0.18, 0.001, 0.5), 0.045))
	bank[&"jump"] = to_stream(tone(Wave.SQUARE, 300.0, 720.0, 0.14, 0.22, 0.002, 0.5))
	bank[&"hurt"] = to_stream(mix(tone(Wave.SAW, 420.0, 90.0, 0.25, 0.45), tone(Wave.NOISE, 1200.0, 200.0, 0.2, 0.3)))
	bank[&"enemy_die"] = to_stream(mix(tone(Wave.NOISE, 1400.0, 120.0, 0.35, 0.45), tone(Wave.SQUARE, 330.0, 60.0, 0.3, 0.25)))
	bank[&"shoot"] = to_stream(tone(Wave.TRIANGLE, 900.0, 300.0, 0.12, 0.35))
	bank[&"telegraph"] = to_stream(tone(Wave.SINE, 500.0, 900.0, 0.2, 0.2))
	bank[&"overkill"] = to_stream(mix(tone(Wave.SAW, 90.0, 30.0, 0.4, 0.5), tone(Wave.NOISE, 900.0, 100.0, 0.4, 0.4)))
	bank[&"boom"] = to_stream(mix(tone(Wave.NOISE, 900.0, 60.0, 0.5, 0.55), tone(Wave.SAW, 80.0, 30.0, 0.45, 0.45)))
	bank[&"roar"] = to_stream(mix(tone(Wave.SAW, 120.0, 70.0, 0.8, 0.45, 0.05), tone(Wave.NOISE, 600.0, 200.0, 0.7, 0.3, 0.05)))
	bank[&"card_flip"] = to_stream(tone(Wave.NOISE, 5000.0, 1500.0, 0.07, 0.2, 0.005))
	bank[&"pick"] = to_stream(mix(tone(Wave.SQUARE, 660.0, 660.0, 0.08, 0.22, 0.002, 0.4), tone(Wave.SQUARE, 990.0, 990.0, 0.14, 0.22, 0.002, 0.4), 0.07))
	var legendary := tone(Wave.SINE, 1046.5, 1046.5, 0.5, 0.2, 0.01)
	var chord: PackedFloat32Array = [523.25, 659.25, 783.99, 1046.5, 1318.5]
	for n: int in range(chord.size()):
		legendary = mix(legendary, tone(Wave.TRIANGLE, chord[n], chord[n], 0.4, 0.22, 0.005), 0.06 * n)
	bank[&"legendary"] = to_stream(legendary)
	bank[&"portal"] = to_stream(mix(tone(Wave.SINE, 300.0, 1200.0, 0.5, 0.3, 0.02), tone(Wave.TRIANGLE, 600.0, 1800.0, 0.4, 0.15, 0.02), 0.1))
	var victory := PackedFloat32Array()
	var fanfare: PackedFloat32Array = [523.25, 659.25, 783.99, 1046.5]
	for n: int in range(fanfare.size()):
		var note := tone(Wave.SQUARE, fanfare[n], fanfare[n], 0.18 if n < 3 else 0.6, 0.22, 0.003, 0.3)
		victory = note if victory.is_empty() else mix(victory, note, 0.16 * n)
	bank[&"victory"] = to_stream(victory)
	var defeat := PackedFloat32Array()
	var dirge: PackedFloat32Array = [392.0, 349.23, 311.13, 261.63]
	for n: int in range(dirge.size()):
		var note := tone(Wave.TRIANGLE, dirge[n], dirge[n] * (0.9 if n == 3 else 1.0), 0.25 if n < 3 else 0.7, 0.3, 0.005)
		defeat = note if defeat.is_empty() else mix(defeat, note, 0.22 * n)
	bank[&"defeat"] = to_stream(defeat)
	return bank
