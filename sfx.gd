extends Node
## Sound effects: a small pool of voices on the SFX bus playing the clips Data.SFX names.
## Also muffles and slows the music while the Sandevistan has time slowed.

const Data := preload("res://data.gd")
const VOICES := 12 # sounds that can overlap; past that the oldest one is cut off
const MUFFLED := 900.0 # low-pass cutoff on the music while time is slowed, in Hz
const SLOWED := 0.8 # music pitch while time is slowed

var voices: Array[AudioStreamPlayer] = []
var clips := {} # clip name -> AudioStream, or null when its file is missing
var last := {} # sound name -> when it last played, in seconds
var muffled := false
var filter := AudioEffectLowPassFilter.new()

@onready var game = get_parent()
@onready var combat = $"../Combat"
@onready var title = $"../Title"


func _ready() -> void:
	filter.cutoff_hz = MUFFLED
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = Data.BUSES[1]
		add_child(voice)
		voices.append(voice)


func _process(_d: float) -> void:
	var slow: bool = combat.slowmo() and not game.fronted()
	if slow != muffled:
		muffle(slow)
		if not slow and game.phase == "play": # time snaps back to normal
			play("chrono_off")


func play(sound: String, pitch := 1.0) -> void: # pitch multiplies the sound's own, with a little variation so repeats don't drone
	var s: Array = Data.SFX[sound]
	var now := Time.get_ticks_msec() / 1000.0
	if now - last.get(sound, -INF) < s[2]: # rapid repeats (full auto, a swing through a crowd) play once
		return
	var stream: AudioStream = clip(s[0])
	if stream == null:
		return
	last[sound] = now
	var voice := free_voice()
	voice.stream = stream
	voice.volume_db = s[1]
	voice.pitch_scale = s[3] * pitch * randf_range(0.95, 1.05)
	voice.play()


func clip(name: String) -> AudioStream:
	if not clips.has(name):
		var path: String = Data.SFX_DIR % name
		clips[name] = load(path) if ResourceLoader.exists(path) else null
	return clips[name]


func free_voice() -> AudioStreamPlayer: # an idle voice, else the one furthest through its sound
	var oldest := voices[0]
	for voice in voices:
		if not voice.playing:
			return voice
		if voice.get_playback_position() > oldest.get_playback_position():
			oldest = voice
	return oldest


func muffle(on: bool) -> void: # Sandevistan: the music goes dull and slow while time is slowed
	muffled = on
	var bus := AudioServer.get_bus_index(Data.BUSES[0])
	if bus < 0:
		return
	if on:
		AudioServer.add_bus_effect(bus, filter)
	else:
		for i in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
			if AudioServer.get_bus_effect(bus, i) == filter:
				AudioServer.remove_bus_effect(bus, i)
	title.music.pitch_scale = SLOWED if on else 1.0
