## Alto-falante da voz de um jogador: fica na cabeça do boneco (som 3D vindo do lado certo da mesa).
## Também mede o volume para mexer a boca do boneco e mostrar o "🔊" de quem está falando.
extends Node3D

const VoiceCodec := preload("res://scripts/voice_codec.gd")

var player: AudioStreamPlayer3D
var level := 0.0        # 0..1, cai sozinho quando a pessoa para de falar
var last_heard := -10.0 # segundos (Time) do último pedaço recebido


func _ready() -> void:
	player = AudioStreamPlayer3D.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = VoiceCodec.RATE
	gen.buffer_length = 0.5
	player.stream = gen
	player.bus = "Voice"
	player.unit_size = 4.0
	player.max_db = 6.0
	add_child(player)


func push(data: PackedByteArray, volume: float) -> void:
	if volume <= 0.001:
		return
	player.volume_db = linear_to_db(volume)
	if not player.playing:
		player.play()
	var pb := player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var samples := VoiceCodec.decode(data)
	var peak := 0.0
	for s in samples:
		peak = maxf(peak, absf(s))
	level = maxf(level, clampf(peak * 3.0, 0.0, 1.0))
	last_heard = Time.get_ticks_msec() / 1000.0
	if pb.get_frames_available() < samples.size():
		return   # atrasou demais: descarta este pedaço em vez de acumular (clear_buffer dá erro tocando)
	for s in samples:
		pb.push_frame(Vector2(s, s))


## Voz enrolada quando a pessoa está bêbada (canal "Bebado": tom mais grave, arrastado e tremido).
func drunk(on: bool) -> void:
	var bus := "Bebado" if on else "Voice"
	if player != null and player.bus != bus:
		player.bus = bus


func talking() -> bool:
	return Time.get_ticks_msec() / 1000.0 - last_heard < 0.35


func _process(delta: float) -> void:
	level = move_toward(level, 0.0, delta * 3.0)
