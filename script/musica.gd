class_name Musica
extends Node
## Suona le tracce originali (una per strumento), la canzone del giocatore e gli effetti.
## Tiene anche l'orologio del gioco: `ora` sono i secondi dentro la musica che sta suonando.

const CARTELLA_EFFETTI := "res://audio/effetti/"

var ora := 0.0
var velocita := 1.0
var livello := 1
var attiva := false
var in_pausa := false

var _lettori: Array[AudioStreamPlayer] = []
var _corrente := 0
var _tracce: Array[AudioStreamSynchronized] = []
var _volumi: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _canzone: AudioStreamPlayer
var _con_canzone := false
var _voci: Array[AudioStreamPlayer] = []
var _voce := 0
var _effetti := {}
var _nastro: AudioEffectLowPassFilter
var _alti: AudioEffectLowPassFilter
var _bassi: AudioEffectHighPassFilter


func _ready() -> void:
	for i in Fasi.ELENCO.size():
		var insieme := AudioStreamSynchronized.new()
		insieme.stream_count = Fasi.STRUMENTI.size()
		for k in Fasi.STRUMENTI.size():
			insieme.set_sync_stream(k, load("res://audio/tracce/fase%d_%d.ogg" % [i + 1, k + 1]))
		_tracce.append(insieme)
	for i in 2:
		_lettori.append(_nuovo("Musica"))
	_canzone = _nuovo("Canzone")
	for i in 20:
		_voci.append(_nuovo("Effetti"))
	for nome in ["corda60", "corda72", "corda84", "bassa", "urto", "rullante", "piatto", "gong", "crotali", "vuoto"]:
		_effetti[nome] = load(CARTELLA_EFFETTI + nome + ".wav")
	for voce in Fasi.OGGETTI + Fasi.SMARRITI:
		_effetti[voce.suono] = load(CARTELLA_EFFETTI + voce.suono + ".wav")
	_nastro = AudioServer.get_bus_effect(AudioServer.get_bus_index("Master"), 0)
	_alti = AudioServer.get_bus_effect(AudioServer.get_bus_index("Canzone"), 0)
	_bassi = AudioServer.get_bus_effect(AudioServer.get_bus_index("Canzone"), 1)


func _nuovo(bus: String) -> AudioStreamPlayer:
	var lettore := AudioStreamPlayer.new()
	lettore.bus = bus
	add_child(lettore)
	return lettore


## Fa partire le tracce di una fase. `da` serve ad attaccarsi alla fase precedente senza buchi.
func suona_fase(indice: int, vel: float, da := 0.0) -> void:
	_con_canzone = false
	attiva = true
	velocita = vel
	ora = da
	_corrente = 1 - _corrente
	var lettore := _lettori[_corrente]
	lettore.stream = _tracce[indice]
	lettore.pitch_scale = vel
	lettore.volume_db = 0.0
	_applica_volumi(1.0)
	lettore.play(da)


func suona_canzone(audio: AudioStream) -> void:
	_con_canzone = true
	attiva = true
	velocita = 1.0
	ora = 0.0
	_canzone.stream = audio
	_canzone.pitch_scale = 1.0
	_canzone.volume_db = 0.0
	_canzone.play()


func pausa(si: bool) -> void:
	in_pausa = si
	for lettore in _lettori + [_canzone] + _voci:
		lettore.stream_paused = si


func ferma(lentamente := false) -> void:
	attiva = false
	var accesi: Array[AudioStreamPlayer] = [_canzone, _lettori[0], _lettori[1]]
	for lettore in accesi:
		if not lettore.playing:
			continue
		if lentamente: # come un nastro che si ferma
			var t := create_tween().set_parallel()
			t.tween_property(lettore, "pitch_scale", 0.4, 1.4)
			t.tween_property(lettore, "volume_db", -40.0, 1.6)
			t.chain().tween_callback(lettore.stop)
		else:
			lettore.stop()


func _process(delta: float) -> void:
	_applica_volumi(delta * 2.5)
	if not attiva or in_pausa:
		return
	ora += delta * velocita
	var lettore := _canzone if _con_canzone else _lettori[_corrente]
	if lettore.playing and not lettore.stream_paused:
		# l'orologio scorre liscio e si riallinea piano a quello dell'audio
		var vera := lettore.get_playback_position() + (AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()) * velocita
		var scarto := vera - ora
		if absf(scarto) > 0.25:
			ora = maxf(vera, 0.0)
		else:
			ora += scarto * minf(1.0, delta * 3.0)


func finita() -> bool:
	return _con_canzone and attiva and not _canzone.playing


## Gli strumenti ci sono sempre, in lontananza; quando li conquisti passano in primo piano.
func _applica_volumi(peso: float) -> void:
	for k in _volumi.size():
		var meta := 0.0 if k < livello else (-15.0 if k == 3 else -10.0)
		_volumi[k] = lerpf(_volumi[k], meta, clampf(peso, 0.0, 1.0))
		for insieme in _tracce:
			insieme.set_sync_stream_volume(k, _volumi[k])


## segnale 0..1: quando cala, tutto si ovatta. La canzone si apre insieme al livello.
func filtra(segnale: float, delta: float) -> void:
	var taglio := 18000.0 if segnale > 0.35 else 350.0 + segnale * segnale * 60000.0
	_nastro.cutoff_hz = lerpf(_nastro.cutoff_hz, taglio, minf(1.0, delta * 5.0))
	_alti.cutoff_hz = lerpf(_alti.cutoff_hz, [2600.0, 3800.0, 6000.0, 10000.0, 20000.0][livello - 1], minf(1.0, delta * 2.0))
	_bassi.cutoff_hz = lerpf(_bassi.cutoff_hz, [260.0, 190.0, 120.0, 60.0, 20.0][livello - 1], minf(1.0, delta * 2.0))


func riapri() -> void:
	_nastro.cutoff_hz = 18000.0


func effetto(nome: String, volume := 0.0, tono := 1.0) -> void:
	var v := _voci[_voce]
	_voce = (_voce + 1) % _voci.size()
	v.stream = _effetti[nome]
	v.volume_db = volume
	v.pitch_scale = tono
	v.play()


## Una nota di chitarra, in numero MIDI.
func corda(nota: int, volume := 0.0) -> void:
	var base := 60 if nota < 66 else (72 if nota < 78 else 84)
	effetto("corda%d" % base, volume, pow(2.0, (nota - base) / 12.0))


func accordo(note: Array, volume := -6.0) -> void:
	for i in range(1, note.size()):
		corda(note[i], volume)
		await get_tree().create_timer(0.018).timeout
