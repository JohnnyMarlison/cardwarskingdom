extends Node
## Synthesized score and short positional cues. No external audio files.
const SCORE = [48, 55, 60, 64, 52, 59, 64, 67, 45, 52, 60, 62, 43, 50, 59, 55]
# Start/end pitch, duration, spring depth, noise, delay before contact.
const FOLEY = {
	"attack": [720, 130, 0.18, 0, 0.55, 0],
	"drag": [380, 970, 0.17, 0, 0.32, 0],
	"thump": [188, 49, 0.24, 0.15, 0.46, 0.20],
	"play": [179, 510, 0.29, 0.39, 0.03, 0.08],
	"flip": [510, 138, 0.39, 0.48, 0.01, 0],
	"hero": [326, 982, 0.44, 0.14, 0.03, 0],
	"heal": [530, 1050, 0.38, 0.05, 0, 0.12],
	"ice": [1470, 950, 0.31, 0.07, 0.08, 0.14],
	"shield": [850, 690, 0.33, 0.02, 0.12, 0.13],
	"land": [230, 98, 0.32, 0.23, 0.26, 0.16],
	"end": [392, 262, 0.21, 0.04, 0, 0],
	"poison": [160, 407, 0.37, 0.54, 0.14, 0.12],
	"spell": [320, 812, 0.27, 0.21, 0.08, 0.05],
	"fall": [510, 62, 0.43, 0.13, 0.04, 0.25]
}

var enabled := true
var notes := {}
var step := 0
var clock := 0.0


func pluck(note: int) -> AudioStreamWAV:
	if notes.has(note):
		return notes[note]
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 22050
	var samples := PackedByteArray()
	samples.resize(26460)
	var freq := 440.0 * pow(2, (note - 69) / 12.0)
	for i in 13230:
		var t := i / 22050.0
		var phase := TAU * freq * t
		samples.encode_s16(
			i * 2,
			int((sin(phase) + 0.21 * sin(2 * phase)) * 10000 * minf(t * 120, 1) * exp(-9 * t))
		)
	clip.data = samples
	notes[note] = clip
	return clip


func cue(action: String, where: Vector3) -> void:
	if not enabled:
		return
	var voice := AudioStreamPlayer3D.new()
	add_child(voice)
	voice.position = where
	voice.unit_size = 16
	voice.stream = effect(action if FOLEY.has(action) else "play")
	voice.finished.connect(voice.queue_free)
	voice.play()


func _process(delta: float) -> void:
	if not enabled:
		return
	clock -= delta
	if clock <= 0:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voice.volume_db = -18
		voice.stream = pluck(SCORE[step])
		voice.finished.connect(voice.queue_free)
		voice.play()
		clock = 0.52
		step = (step + 1) % SCORE.size()


func effect(kind: String) -> AudioStreamWAV:
	if notes.has(kind):
		return notes[kind]
	var p: Array = FOLEY[kind]
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 22050
	var samples := PackedByteArray()
	var length := int(p[2] * clip.mix_rate)
	var delay := int(p[5] * clip.mix_rate)
	samples.resize(2 * (length + delay))
	var angle := 0.0
	var noise := RandomNumberGenerator.new()
	noise.seed = kind.hash()
	for i in length:
		var t := float(i) / length
		var freq := lerpf(p[0], p[1], t) * (1.0 + float(p[3]) * sin(t * TAU * 3) * exp(-2 * t))
		angle += TAU * freq / clip.mix_rate
		var wave := sin(angle) + 0.24 * sin(2.01 * angle) + float(p[4]) * noise.randf_range(-1, 1)
		if kind in ["ice", "shield", "heal"]:
			wave += 0.38 * sin(angle * 1.5)
		var seconds := float(i) / clip.mix_rate
		if kind == "thump":
			wave += (
				0.55 * sin(TAU * 83 * seconds) * exp(-6 * t)
				+ noise.randf_range(-1, 1) * exp(-31 * t)
			)
		elif kind in ["ice", "shield", "heal", "hero"]:
			wave += 0.33 * sin(angle * 2.006) * sin(PI * t) + 0.22 * sin(angle * 0.5)
		else:
			wave += 0.24 * sin(angle * 0.501) + 0.16 * sin(angle * 1.993) * sin(TAU * t)
		var env := minf(1, t * 35) * pow(1 - t, 2)
		samples.encode_s16((i + delay) * 2, int(17300 * tanh(0.69 * wave * env)))
	clip.data = samples
	notes[kind] = clip
	return clip
