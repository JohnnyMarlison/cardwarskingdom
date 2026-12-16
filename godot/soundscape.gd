extends Node
## Synthesized score and short positional cues. No external audio files.
const SCORE = [48, 55, 60, 64, 52, 59, 64, 67, 45, 52, 60, 62, 43, 50, 59, 55]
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
	voice.stream = pluck({"play": 74, "hero": 83, "flip": 81, "end": 55}.get(action, 62))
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
