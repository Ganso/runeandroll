class_name Sfx
extends Node
## Sound effects manager: plays imported Dulce Voltaje WAVs from res://assets/audio/,
## falling back to procedural synthesis if an asset is missing.

const RATE := 22050
const POOL_SIZE := 8
const PENTATONIC := [392.0, 440.0, 493.88, 587.33, 659.25, 783.99, 880.0, 987.77]
const MUSIC_TRACKS := [
	"batalla_taberna_celta.ogg",
	"batalla_epica_orquestal_v2.ogg",
	"batalla_epica_orquestal_v3.ogg",
	"batalla_mazmorra_jefe_v2.ogg",
	"batalla_mazmorra_jefe_v3.ogg",
	"river.ogg",
	"wheel.ogg",
]

var muted := false
var music_idx := 4
var _normal_alt := 0
var _boss_alt := 0
var _music_started := false
var _music_player: AudioStreamPlayer
var _players: Array[AudioStreamPlayer] = []
var _cursor := 0
var _cache := {}


const PREF_PATH := "user://options.cfg"
var haptics := preload("res://scripts/ui/vibracion.gd").new()
var preferences := ConfigFile.new()
static var flashes_enabled := true
static var long_cues := false


func set_option(key: String, value: Variant) -> void:
	preferences.set_value("options", key, value)
	match key:
		"vibration":
			haptics.configure(int(value))
		"large_text":
			RuneUi.large = value
			for item in get_tree().get_nodes_in_group("reading_text"):
				RuneUi.apply_size(item)
		"flashes":
			flashes_enabled = value
		"long_cues":
			long_cues = value
		"music", "effects":
			var bus := AudioServer.get_bus_index(key)
			AudioServer.set_bus_mute(bus, value == 0)
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(0.001, float(value) / 100.0)))


func _ready() -> void:
	preferences.load(PREF_PATH)
	add_child(haptics)
	haptics.configure(int(preferences.get_value("options", "vibration", haptics.Mode.NORMAL)))
	RuneUi.large = preferences.get_value("options","large_text",false)
	for key in ["music", "effects"]:
		if AudioServer.get_bus_index(key) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, key)
		set_option(key, preferences.get_value("options", key, 100))
	flashes_enabled = preferences.get_value("options", "flashes", true)
	long_cues = preferences.get_value("options", "long_cues", false)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "music"
	_music_player.volume_db = -14.0
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "effects"
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)


func _on_music_finished() -> void:
	if _music_started and not muted and _music_player.stream != null:
		_music_player.play()


func start_music() -> void:
	if _music_started:
		return
	_music_started = true
	play_music(music_idx)


func play_music(idx: int) -> void:
	music_idx = posmod(idx, MUSIC_TRACKS.size())
	var path := "res://assets/audio/musica/%s" % MUSIC_TRACKS[music_idx]
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_music_player.stream = stream
	_music_player.volume_db = -14.0
	if not muted:
		_music_player.play()


func next_music() -> void:
	_music_started = true
	play_music(music_idx + 1)


func play_menu_music() -> void:
	if music_idx == 4 and _music_started and _music_player.stream != null:
		return
	music_idx = 4
	if _music_started:
		play_music(4)


func play_normal_music() -> void:
	var idx := 2 + _normal_alt
	_normal_alt = 1 - _normal_alt
	music_idx = idx
	if _music_started:
		play_music(idx)


func play_boss_music() -> void:
	var idx := _boss_alt
	_boss_alt = 1 - _boss_alt
	music_idx = idx
	if _music_started:
		play_music(idx)


func play_river_music(boss: bool) -> void:
	var index := 6 if boss else 5
	if music_idx == index:
		return
	music_idx = index
	if _music_started:
		play_music(index)


func play_river_fx(effect: String) -> void:
	haptics.play("break" if effect in ["break", "basket"] else "shield")
	_play_stream(_load_wav("river_%s.wav" % effect), -8.0)


# Let the audio thread retire pending playback before the engine shuts down.
func stop_playback() -> void:
	set_muted(true)
	for player in _players:
		player.stop()


func set_muted(flag: bool) -> void:
	muted = flag
	if muted:
		_music_player.stop()
	elif _music_started:
		if _music_player.stream == null:
			play_music(music_idx)
		elif not _music_player.playing:
			_music_player.play()


func _load_wav(filename: String) -> AudioStream:
	if _cache.has(filename):
		return _cache[filename]
	var path := "res://assets/audio/%s" % filename
	if ResourceLoader.exists(path):
		var s: AudioStream = load(path)
		_cache[filename] = s
		return s
	return null


func _play_stream(stream: AudioStream, db := -6.0) -> void:
	if muted or stream == null:
		return
	var p := _players[_cursor]
	_cursor = (_cursor + 1) % POOL_SIZE
	p.stream = stream
	p.volume_db = db
	p.play()


func _play_asset(filename: String, fallback_key: String, fallback_wav: Callable, db := -6.0) -> void:
	var s := _load_wav(filename)
	if s != null:
		_play_stream(s, db)
		return
	if not _cache.has(fallback_key):
		_cache[fallback_key] = fallback_wav.call()
	_play_stream(_cache[fallback_key], db - 3.0)


func _tone(freq0: float, freq1: float, dur: float, wave: String = "sine", vol := 0.35) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(n)
		var f := lerpf(freq0, freq1, t)
		phase += TAU * f / float(RATE)
		var env := sin(minf(1.0, t * 14.0) * PI * 0.5) * pow(1.0 - t, 1.8)
		var s := 0.0
		match wave:
			"sine":
				s = sin(phase)
			"tri":
				s = 2.0 * absf(2.0 * fmod(phase / TAU, 1.0) - 1.0) - 1.0
			"square":
				s = 1.0 if sin(phase) >= 0.0 else -1.0
			"noise":
				s = sin(phase * 1.7) * 0.4 + sin(phase * 3.13) * 0.35 + (1.0 if sin(phase * 7.91) >= 0.0 else -1.0) * 0.25
		var sample := clampi(int(s * env * vol * 32767.0), -32767, 32767)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav


func play_swap() -> void:
	haptics.play("swap")
	_play_asset("m3_desliza.wav", "swap", func(): return _tone(320.0, 480.0, 0.07, "sine", 0.22), -8.0)


func play_invalid() -> void:
	haptics.play("invalid")
	_play_asset("m3_no.wav", "invalid", func(): return _tone(220.0, 140.0, 0.12, "square", 0.2), -8.0)


func play_match(cascade_step: int = 1) -> void:
	haptics.play("match" if cascade_step <= 1 else ("chain" if cascade_step == 2 else "cascade"))
	var idx := clampi(cascade_step, 1, 8)
	var f: float = PENTATONIC[idx - 1]
	_play_asset("m3_nota_%d.wav" % idx, "match_%d" % idx, func(): return _tone(f, f * 1.25, 0.14, "tri", 0.3), -6.0)


func play_powerup(heavy := false) -> void:
	haptics.play("combo" if heavy else "power")
	_play_asset("m3_rayo.wav", "powerup", func(): return _tone(520.0, 1040.0, 0.22, "tri", 0.35), -5.0)


func play_dice() -> void:
	haptics.play("dice")
	var idx := (Time.get_ticks_msec() % 3) + 1
	_play_asset("dados_%d.wav" % idx, "dice", func(): return _tone(260.0, 180.0, 0.09, "noise", 0.22), -7.0)


func play_hit(crit: bool = false) -> void:
	haptics.play("critical" if crit else "hit")
	if crit:
		_play_asset("m3_combo.wav", "crit", func(): return _tone(240.0, 70.0, 0.24, "square", 0.35), -4.0)
	else:
		var idx := (Time.get_ticks_msec() % 3) + 1
		_play_asset("tajo_impacto_%d.wav" % idx, "hit", func(): return _tone(190.0, 80.0, 0.14, "noise", 0.32), -5.0)


func play_miss() -> void:
	haptics.play("miss")
	_play_asset("m3_no.wav", "miss", func(): return _tone(320.0, 160.0, 0.11, "sine", 0.2), -10.0)


func play_heal() -> void:
	haptics.play("heal")
	_play_asset("m3_estrella.wav", "heal", func(): return _tone(440.0, 660.0, 0.22, "sine", 0.28), -6.0)


func play_shield() -> void:
	haptics.play("shield")
	_play_asset("m3_burbuja.wav", "shield", func(): return _tone(300.0, 450.0, 0.18, "tri", 0.28), -6.0)


func play_cast() -> void:
	haptics.play("cast")
	_play_asset("m3_prisma.wav", "cast", func(): return _tone(380.0, 760.0, 0.24, "sine", 0.32), -6.0)


func play_hurt() -> void:
	haptics.play("hurt")
	_play_asset("dado_golpe.wav", "hurt", func(): return _tone(160.0, 75.0, 0.18, "square", 0.28), -5.0)


func play_ice() -> void:
	haptics.play("break")
	_play_asset("m3_cristal.wav", "ice", func(): return _tone(980.0, 1320.0, 0.12, "tri", 0.25), -6.0)


func play_web() -> void:
	haptics.play("invalid")
	_play_asset("m3_candado.wav", "web", func(): return _tone(340.0, 260.0, 0.12, "square", 0.22), -7.0)


func play_victory() -> void:
	_play_asset("m3_victoria.wav", "victory", func(): return _tone(523.25, 783.99, 0.32, "tri", 0.32), -5.0)

func play_coin() -> void:
	haptics.play("coin")
	_play_asset("m3_estrella.wav", "coin", func(): return _tone(880.0, 1320.0, 0.14, "tri", 0.28), -6.0)


func play_defeat() -> void:
	_play_asset("m3_derrota.wav", "defeat", func(): return _tone(260.0, 130.0, 0.4, "sine", 0.28), -5.0)


func play_shuffle() -> void:
	haptics.play("chain")
	_play_asset("m3_baraja.wav", "shuffle", func(): return _tone(300.0, 620.0, 0.25, "noise", 0.22), -6.0)


func play_bomb() -> void:
	haptics.play("bomb")
	_play_asset("m3_burbuja.wav", "bomb", func(): return _tone(140.0, 55.0, 0.3, "square", 0.38), -4.0)


func _play_voice(filename: String, db := -5.0) -> void:
	if muted:
		return
	var path := "res://assets/audio/voces/%s" % filename
	if not ResourceLoader.exists(path):
		return
	if not _cache.has(path):
		_cache[path] = load(path)
	_play_stream(_cache[path], db)


func play_hero_attack() -> void:
	var idx := (Time.get_ticks_msec() % 2) + 1
	_play_voice("voz_heroe_ataque_%d.wav" % idx, -5.0)


func play_hero_crit() -> void:
	_play_voice("voz_heroe_critico.wav", -4.0)


func play_hero_hit() -> void:
	_play_voice("voz_heroe_golpe.wav", -5.0)


func play_hero_victory() -> void:
	_play_voice("voz_heroe_victoria.wav", -4.0)


func play_enemy_taunt(eid: String = "goblin") -> void:
	if eid == "artificiero":
		_play_voice("voz_kobold_burla.wav", -6.0)
	elif eid == "arana":
		_play_voice("voz_arana_burla.wav", -5.0)
	else:
		var idx := (Time.get_ticks_msec() % 2) + 1
		_play_voice("voz_goblin_burla_%d.wav" % idx, -6.0)


func play_enemy_attack(eid: String = "goblin") -> void:
	if eid == "arana":
		_play_voice("voz_arana_ataque.wav", -5.0)
	else:
		_play_voice("voz_goblin_ataque.wav", -6.0)


func play_enemy_death(eid: String = "goblin") -> void:
	haptics.play("break")
	if eid == "arana":
		_play_voice("voz_arana_muerte.wav", -4.0)
	else:
		_play_voice("voz_goblin_muerte.wav", -5.0)


func play_cosme_lute() -> void:
	_play_stream(_load_wav("cosme_laud.wav"), -5.0)


func play_map_step() -> void:
	haptics.play("swap")
	_play_stream(_load_wav("mapa_paso.wav"), -4.0)


func play_campfire() -> void:
	haptics.play("heal")
	_play_stream(_load_wav("hoguera_descanso.wav"), -5.0)


func play_coins() -> void:
	haptics.play("coin")
	_play_stream(_load_wav("monedas_bolsa.wav"), -4.0)


func play_event_success() -> void:
	haptics.play("power")
	_play_stream(_load_wav("suceso_exito.wav"), -4.0)


func play_skeleton_bones() -> void:
	haptics.play("break")
	_play_stream(_load_wav("esqueleto_huesos.wav"), -4.0)
