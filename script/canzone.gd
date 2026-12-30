class_name Canzone
extends Node
## La canzone del giocatore: il file resta sul dispositivo (cartella user://), non viene mai inviato.
## Trova battito e note da solo; i cambi di fase si possono segnare ascoltando.

signal pronta
signal errore(messaggio: String)
signal analizzata(riuscita: bool)

const COPIA := "user://canzone.dat"
const REGISTRO := "user://radio_cometa.cfg"
const CAMPIONI := 8000        # frequenza ridotta usata solo per l'analisi
const FINESTRA := 80          # 10 millesimi di secondo
## Stima iniziale dei cambi, in proporzione alla durata, con la parte veloce circa a metà.
const STIMA: Array[float] = [0.0, 0.17, 0.42, 0.56, 0.7, 0.86]

var audio: AudioStream
var nome := ""
var id := ""
var durata := 0.0
var segni: Array[Dictionary] = []      # {t = secondi, fase = indice}
var segnati_a_mano := false
var battito := 1.0                     # 0.5 dimezza, 2 raddoppia
var tratti: Array[Dictionary] = []     # {t, fase, battiti, passo, accordo}
var in_analisi := false
var avanzamento := 0.0

var _campioni := PackedFloat32Array()
var _attacchi := PackedFloat32Array()
var _lavoro := -1
var _annulla := false


func _exit_tree() -> void:
	_annulla = true
	if _lavoro >= 0:
		WorkerThreadPool.wait_for_task_completion(_lavoro)


func c_e() -> bool:
	return audio != null


## Riapre la canzone scelta l'ultima volta.
func ricorda() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(REGISTRO) == OK and FileAccess.file_exists(COPIA):
		_apri(FileAccess.get_file_as_bytes(COPIA), cfg.get_value("canzone", "nome", "La tua canzone"))


## `percorso` puo' essere un file normale o un indirizzo content:// di Android.
func carica(percorso: String) -> void:
	var dati := FileAccess.get_file_as_bytes(percorso)
	if dati.is_empty():
		errore.emit("Non riesco a leggere questo file.")
		return
	var titolo := percorso.uri_decode().get_file()
	if not _apri(dati, titolo):
		return
	var f := FileAccess.open(COPIA, FileAccess.WRITE)
	if f:
		f.store_buffer(dati)
	var cfg := ConfigFile.new()
	cfg.load(REGISTRO)
	cfg.set_value("canzone", "nome", nome)
	cfg.save(REGISTRO)


func _apri(dati: PackedByteArray, titolo: String) -> bool:
	var nuovo: AudioStream = null
	var testa := dati.slice(0, 4)
	if testa == "OggS".to_ascii_buffer():
		nuovo = AudioStreamOggVorbis.load_from_buffer(dati)
	elif testa == "RIFF".to_ascii_buffer():
		nuovo = AudioStreamWAV.load_from_buffer(dati)
	elif testa.slice(0, 3) == "ID3".to_ascii_buffer() or (dati.size() > 1 and dati[0] == 0xFF and (dati[1] & 0xE0) == 0xE0):
		nuovo = AudioStreamMP3.load_from_buffer(dati)
	if nuovo == null:
		errore.emit("Formato non supportato. Usa un file MP3, OGG o WAV.")
		return false
	if nuovo.get_length() < 25.0:
		errore.emit("Il file è troppo corto: servono almeno 25 secondi.")
		return false
	audio = nuovo
	nome = titolo
	durata = audio.get_length()
	id = str(hash(dati))
	_campioni = PackedFloat32Array()
	_attacchi = PackedFloat32Array()
	tratti.clear()
	battito = 1.0
	stima()
	var cfg := ConfigFile.new()
	if cfg.load(REGISTRO) == OK and cfg.has_section_key("cambi", id):
		var v: Dictionary = cfg.get_value("cambi", id)
		segni.assign(v.segni)
		battito = v.battito
		segnati_a_mano = v.a_mano
	pronta.emit()
	return true


func togli() -> void:
	audio = null
	nome = ""
	tratti.clear()
	if FileAccess.file_exists(COPIA):
		DirAccess.remove_absolute(COPIA)


func stima() -> void:
	segnati_a_mano = false
	segni.clear()
	for i in STIMA.size():
		segni.append({t = STIMA[i] * durata, fase = i})
	tratti.clear()


## Segna un cambio nel punto ascoltato. Il primo segno a mano sostituisce la stima.
func segna(t: float) -> bool:
	if not segnati_a_mano:
		segni = [segni[0]]
		segnati_a_mano = true
	for s in segni:
		if absf(s.t - t) < 3.0:
			return false
	segni.append({t = t, fase = 0})
	segni.sort_custom(func(a, b): return a.t < b.t)
	for i in range(1, segni.size()):
		if segni[i].t == t:
			segni[i].fase = (segni[i - 1].fase + 1) % Fasi.ELENCO.size()
	salva()
	return true


func salva() -> void:
	tratti.clear()
	var cfg := ConfigFile.new()
	cfg.load(REGISTRO)
	cfg.set_value("cambi", id, {segni = segni, battito = battito, a_mano = segnati_a_mano})
	cfg.save(REGISTRO)


## Cerca il battito su un altro processo, senza bloccare il gioco. Alla fine emette `analizzata`.
func analizza() -> void:
	if in_analisi:
		return
	in_analisi = true
	avanzamento = 0.0
	_lavoro = WorkerThreadPool.add_task(_analisi.bind(segni.duplicate(true), battito, audio.instantiate_playback(), durata))


func _analisi(lista: Array, mul: float, lettura: AudioStreamPlayback, lunga: float) -> void:
	if _campioni.is_empty():
		_leggi(lettura, lunga)
		_trova_attacchi()
	var esito: Array[Dictionary] = []
	for i in lista.size():
		if _annulla:
			return
		var a: float = lista[i].t
		var b: float = lista[i + 1].t if i + 1 < lista.size() else lunga - 0.2
		if b - a < 3.0:
			continue
		var tratto := _battiti(int(a * 100), mini(_attacchi.size(), int(b * 100)), mul)
		if tratto.battiti.size() > 3:
			tratto.t = a
			tratto.fase = lista[i].fase
			tratto.accordo = _note(a, b)
			esito.append(tratto)
		avanzamento = 0.6 + 0.4 * (i + 1) / lista.size()
	_fine.call_deferred(esito)


func _fine(esito: Array[Dictionary]) -> void:
	WorkerThreadPool.wait_for_task_completion(_lavoro)
	_lavoro = -1
	tratti = esito
	in_analisi = false
	analizzata.emit(not tratti.is_empty())


func _leggi(lettura: AudioStreamPlayback, lunga: float) -> void:
	lettura.start()
	var totale := int(lunga * CAMPIONI)
	var passo := AudioServer.get_mix_rate() / CAMPIONI
	_campioni.resize(totale)
	var n := 0
	while n < totale and not _annulla:
		var pezzo := lettura.mix_audio(passo, mini(4000, totale - n))
		if pezzo.is_empty():
			break
		for v in pezzo:
			_campioni[n] = (v.x + v.y) * 0.5
			n += 1
		avanzamento = 0.45 * n / totale
	_campioni.resize(n)


## Quanto cresce l'energia ogni 10 ms, separando i bassi dal resto.
func _trova_attacchi() -> void:
	var n := _campioni.size() / FINESTRA
	_attacchi.resize(n)
	var basso := 0.0
	var k := 1.0 - exp(-TAU * 180.0 / CAMPIONI)
	var prima_b := 0.0
	var prima_a := 0.0
	var j := 0
	for i in n:
		var eb := 0.0
		var ea := 0.0
		for _x in FINESTRA:
			var v := _campioni[j]
			j += 1
			basso += (v - basso) * k
			eb += basso * basso
			var r := v - basso
			ea += r * r
		eb = log(1e-5 + eb / FINESTRA)
		ea = log(1e-5 + ea / FINESTRA)
		_attacchi[i] = maxf(0.0, eb - prima_b) * 0.6 + maxf(0.0, ea - prima_a) if i > 0 else 0.0
		prima_b = eb
		prima_a = ea
		if i % 500 == 0:
			avanzamento = 0.45 + 0.15 * i / n
			if _annulla:
				return


## Tempo medio del tratto, poi i singoli battiti con la programmazione dinamica,
## cosi' la griglia segue anche una band che accelera o rallenta.
func _battiti(a: int, b: int, mul: float) -> Dictionary:
	var n := b - a
	var media := 0.0
	for i in range(a, b):
		media += _attacchi[i] / n
	var varianza := 0.0
	for i in range(a, b):
		varianza += pow(_attacchi[i] - media, 2.0) / n
	var dev := maxf(sqrt(varianza), 0.0001)
	var y := PackedFloat32Array()
	y.resize(n)
	for i in n:
		y[i] = maxf(0.0, (_attacchi[a + i] - media) / dev)
	var auto := PackedFloat32Array()
	auto.resize(202)
	for ritardo in range(36, 202):
		if ritardo > 101 and ritardo % 2 == 1:
			continue
		var q := 0.0
		for i in maxi(0, n - ritardo):
			q += y[i] * y[i + ritardo]
		auto[ritardo] = q / maxi(1, n - ritardo)
	var migliore := -1.0
	var lungo := 57.0
	for l in range(37, 101):
		var peso := exp(-0.5 * pow(log(l / 57.0) / log(2.0) / 0.55, 2.0))
		var q := peso * (maxf(auto[l], maxf(auto[l - 1], auto[l + 1]) * 0.9) + 0.5 * auto[l * 2])
		if q > migliore:
			migliore = q
			lungo = l
	lungo /= mul
	var punti := PackedFloat32Array()
	var indietro := PackedInt32Array()
	punti.resize(n)
	indietro.resize(n)
	var d0 := int(lungo * 0.6)
	var d1 := int(lungo * 1.6)
	var costo := PackedFloat32Array()
	costo.resize(d1 + 1)
	for d in range(maxi(1, d0), d1 + 1):
		costo[d] = 90.0 * pow(log(d / lungo), 2.0)
	for i in n:
		var g := 0.0
		var da := -1
		for d in range(maxi(1, d0), mini(d1, i) + 1):
			var v := punti[i - d] - costo[d]
			if da < 0 or v > g:
				g = v
				da = i - d
		punti[i] = y[i] + (0.0 if da < 0 else g)
		indietro[i] = da
	var k := n - 1
	for i in range(maxi(0, n - int(lungo)), n):
		if punti[i] > punti[k]:
			k = i
	var trovati := PackedFloat32Array()
	while k >= 0:
		trovati.append((a + k) * 0.01)
		k = indietro[k]
	trovati.reverse()
	var passo := (trovati[-1] - trovati[0]) / (trovati.size() - 1) if trovati.size() > 1 else lungo * 0.01
	return {battiti = trovati, passo = passo}


## Le note piu' presenti: servono a far suonare gli effetti in armonia con la canzone.
func _note(t0: float, t1: float) -> Array:
	const N := 1024
	var croma := PackedFloat32Array()
	croma.resize(12)
	for w in 10:
		var inizio := int((t0 + (t1 - t0) * (w + 0.5) / 10.5) * CAMPIONI)
		if inizio + N * 2 >= _campioni.size():
			continue
		for m in range(52, 76):
			var k := 2.0 * cos(TAU * 440.0 * pow(2.0, (m - 69) / 12.0) * 2.0 / CAMPIONI)
			var a := 0.0
			var b := 0.0
			for i in N:
				var q := _campioni[inizio + i * 2] * (0.5 - 0.5 * cos(TAU * i / N)) + k * a - b
				b = a
				a = q
			croma[m % 12] += sqrt(maxf(0.0, a * a + b * b - k * a * b))
	var migliore := -1.0
	var tonica := 0
	for k in 12:
		var v := croma[k] * 0.1
		for g in [0, 2, 4, 7, 9]:
			v += croma[(k + g) % 12]
		if v > migliore:
			migliore = v
			tonica = k
	var accordo := []
	for g in [0, 4, 7, 9]:
		accordo.append(57 + posmod(tonica + g - 57, 12))
	accordo.sort()
	accordo.push_front(36 + tonica)
	return accordo
