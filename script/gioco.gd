class_name Gioco
extends Node
## Le regole: ritmo, comandi, urti, punti, oggetti. Ogni cosa in volo ha
## un angolo `a` e un avanzamento `p`: 0 = nasce al centro, 1 = arriva alla nave.

enum Modo { MENU, GIOCO, PAUSA, FINE }
const REGISTRO := "user://radio_cometa.cfg"

@onready var mondo: Mondo = $Mondo
@onready var musica: Musica = $Musica
@onready var canzone: Canzone = $Canzone
@onready var quadro: Quadro = $UI/Quadro
@onready var interfaccia: Interfaccia = $UI

var modo := Modo.MENU
var con_canzone := false
var prova := false              # prova di una fase sola: il record non cambia
var fase := 0
var fase_prima := 0
var cambio := 1.0
var giro := 0
var angolo := 0.0
var angolo_meta := 0.0
var spinta := 0.0
var inclinazione := 0.0
var avvitamento := 0.0
var scossa := 0.0
var vite := 4
var cariche := 2
var segnale := 1.0
var punti := 0.0
var note_prese := 0
var serie := 0
var serie_migliore := 0
var protetta := 0.0
var ritrovati: Array[int] = []
var attivi: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var battito_t := 0.0
var battito_d := 0.6
var titolo_t := 0.0
var avviso := ""
var avviso_t := 0.0
var scritte: Array[Dictionary] = []
var accordo: Array = Fasi.ELENCO[0].accordi[0]
var cose: Array[Dictionary] = []

var _onde: Array[Dictionary] = []
var _coda: Array[Dictionary] = []
var _passo := 0
var _parti := 0
var _nota_a := 0.0
var _verso := 1.0
var _ultimo_oggetto := -1
var _smarrito_preso := -1
var _prima_fase := 0
var _dito := -1
var _dito_mosso := 0.0
var _dito_t := 0


func _ready() -> void:
	randomize()
	quadro.gioco = self
	interfaccia.prepara(self)
	canzone.ricorda()


static func numero(n: float) -> String:
	var s := str(int(n))
	var i := s.length() - 3
	while i > 0:
		s = s.insert(i, ".")
		i -= 3
	return s


## Durata di una fase dentro la traccia audio, in secondi di musica.
static func durata_fase(i: int) -> float:
	var f := Fasi.ELENCO[i]
	return f.battute * f.passi * 60.0 / f.bpm / f.battito


## A che punto e' la fase in corso, 0..1. Nel menu resta all'inizio del viaggio.
func progresso() -> float:
	if modo == Modo.MENU:
		return 0.15
	if con_canzone:
		var t: float = canzone.tratti[giro].t
		var fine: float = canzone.tratti[giro + 1].t if giro + 1 < canzone.tratti.size() else canzone.durata
		return clampf((musica.ora - t) / maxf(1.0, fine - t), 0.0, 1.0)
	return clampf(musica.ora / durata_fase(fase), 0.0, 1.0)


func velocita_fase(i: int) -> float:
	return Fasi.ELENCO[i].velocita * minf(Fasi.VELOCITA_MASSIMA, 1.0 + giro * Fasi.ACCELERAZIONE)


## Durata di un passo, in secondi di musica.
func passo_d() -> float:
	if con_canzone:
		return canzone.tratti[giro].passo / Fasi.ELENCO[fase].battito
	return 60.0 / Fasi.ELENCO[fase].bpm / Fasi.ELENCO[fase].battito


# --- inizio, pausa, fine ---------------------------------------------------

func comincia(da_fase := 0, solo_prova := false, usa_canzone := false) -> void:
	mondo.svuota()
	musica.ferma()
	musica.pausa(false)
	musica.riapri()
	con_canzone = usa_canzone
	prova = solo_prova
	_prima_fase = da_fase
	giro = 0
	fase = canzone.tratti[0].fase if con_canzone else da_fase
	fase_prima = fase
	cambio = 1.0
	angolo = 0.0; angolo_meta = 0.0; spinta = 0.0; inclinazione = 0.0; avvitamento = 0.0; scossa = 0.0
	vite = 4; cariche = 2; segnale = 1.0; punti = 0.0; note_prese = 0; serie = 0; serie_migliore = 0
	protetta = 1.5
	ritrovati.clear(); cose.clear(); _onde.clear(); _coda.clear(); scritte.clear()
	attivi = [0.0, 0.0, 0.0, 0.0, 0.0]
	_passo = 0; _parti = 0; _nota_a = 0.0; _verso = 1.0; _smarrito_preso = -1; _dito = -1
	titolo_t = 2.6 if con_canzone else 6.0
	avviso_t = 0.0
	musica.livello = 1
	battito_t = 0.0
	battito_d = passo_d() * Fasi.ELENCO[fase].battito
	if con_canzone:
		musica.suona_canzone(canzone.audio)
	else:
		musica.suona_fase(fase, velocita_fase(fase))
	mondo.cielo.ricomincia(fase, true)
	modo = Modo.GIOCO
	interfaccia.aggiorna()


func riprova() -> void:
	comincia(_prima_fase, prova, con_canzone)


func pausa(si: bool) -> void:
	if si and modo == Modo.GIOCO:
		modo = Modo.PAUSA
	elif not si and modo == Modo.PAUSA:
		modo = Modo.GIOCO
	else:
		return
	_dito = -1
	musica.pausa(si)
	interfaccia.aggiorna()


func torna_al_menu() -> void:
	musica.pausa(false)
	musica.ferma()
	musica.riapri()
	mondo.svuota()
	cose.clear(); _onde.clear(); scritte.clear()
	fase = 0; fase_prima = 0; cambio = 1.0; scossa = 0.0
	mondo.cielo.ricomincia(0)
	modo = Modo.MENU
	interfaccia.aggiorna()


func _finisci(titolo: String, testo: String) -> void:
	modo = Modo.FINE
	musica.ferma(true)
	var n := int(punti)
	var vecchio := record()
	var nuovo := n > vecchio and not prova
	if nuovo:
		var cfg := ConfigFile.new()
		cfg.load(REGISTRO)
		cfg.set_value("record", _chiave(), n)
		cfg.save(REGISTRO)
	var inizio := "Prova di una fase: il record non cambia. " if prova else ("Nuovo record! " if nuovo else "Record: %s. " % numero(vecchio))
	interfaccia.mostra_fine(titolo, inizio + testo)


func _chiave() -> String:
	return "canzone" if con_canzone else "originale"


func record() -> int:
	var cfg := ConfigFile.new()
	return cfg.get_value("record", _chiave(), 0) if cfg.load(REGISTRO) == OK else 0


func _notification(cosa: int) -> void:
	match cosa:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if is_node_ready():
				pausa(true)
		NOTIFICATION_WM_GO_BACK_REQUEST: # tasto indietro di Android
			if modo == Modo.GIOCO: pausa(true)
			elif modo == Modo.MENU and interfaccia.al_menu(): get_tree().quit()
			else: torna_al_menu()


# --- comandi ---------------------------------------------------------------

func _unhandled_input(e: InputEvent) -> void:
	if modo != Modo.GIOCO:
		return
	if e is InputEventScreenTouch:
		if e.pressed and e.position.y > 112 + quadro.alto:
			if _dito >= 0: # secondo dito
				onda()
			else:
				_dito = e.index
				_dito_mosso = 0.0
				_dito_t = Time.get_ticks_msec()
		elif not e.pressed and e.index == _dito:
			_dito = -1
			if _dito_mosso < 12.0 and Time.get_ticks_msec() - _dito_t < 260:
				onda()
	elif e is InputEventScreenDrag and e.index == _dito:
		_dito_mosso += e.relative.length()
		angolo_meta += e.relative.x / quadro.size.x * 4.4
	elif e.is_action_pressed("ui_accept") and not e.is_echo():
		onda()
	elif e.is_action_pressed("ui_cancel"):
		pausa(true)


# --- ritmo -----------------------------------------------------------------

func _tempo_del_passo(n: int) -> float:
	if not con_canzone:
		return n * passo_d()
	var b: PackedFloat32Array = canzone.tratti[giro].battiti
	var per: int = Fasi.ELENCO[fase].battito
	var i := n / per
	if i >= b.size() - 1:
		return INF
	return lerpf(b[i], b[i + 1], float(n % per) / per)


func _avanza_musica() -> void:
	while true:
		var f := Fasi.ELENCO[fase]
		if con_canzone:
			if _tempo_del_passo(_passo) == INF:
				if giro + 1 >= canzone.tratti.size():
					break
				giro += 1
				_cambia_fase(canzone.tratti[giro].fase)
				continue
		elif _passo >= f.battute * f.passi:
			if musica.ora < durata_fase(fase):
				break
			var avanzo := musica.ora - durata_fase(fase)
			var prossima := (fase + 1) % Fasi.ELENCO.size()
			if prossima == 0:
				giro += 1
				_avvisa("Casa era un miraggio. Si riparte")
			musica.suona_fase(prossima, velocita_fase(prossima), avanzo)
			_coda.clear()
			_cambia_fase(prossima)
			continue
		var t := _tempo_del_passo(_passo)
		if t > musica.ora:
			break
		_al_passo(_passo % int(f.passi), _passo / int(f.passi), t)
		_passo += 1


func _cambia_fase(nuova: int) -> void:
	fase_prima = fase
	fase = nuova
	cambio = 0.0
	mondo.cielo.cambia(nuova)
	_passo = 0
	titolo_t = 2.6 if con_canzone else 6.0
	vite = mini(4, vite + 1)
	_segna_punti(100)


func _al_passo(s: int, b: int, t: float) -> void:
	var f := Fasi.ELENCO[fase]
	if s % int(f.battito) == 0:
		battito_t = t
		battito_d = passo_d() * f.battito
	accordo = canzone.tratti[giro].accordo if con_canzone else f.accordi[b % 4]
	if not con_canzone or b % 4 == 3:
		for g in ritrovati:
			if s in Fasi.SMARRITI[g].passi:
				musica.effetto(Fasi.SMARRITI[g].suono, -20.0)
	if b == 0:
		return
	var v: float = musica.velocita / ((8.0 if con_canzone else f.arrivo) * f.battito * passo_d())
	if f.note[s] == "x":
		_nota_a += 0.42 * _verso
		if randf() < 0.12:
			_verso = -_verso
		_nasce({tipo = "nota", a = _nota_a, v = v, misura = 0.62, indice = 0})
	if f.ostacoli[s] == "x":
		var base := angolo + randf_range(-0.3, 0.3) if randf() < 0.4 else randf() * TAU
		for i in int(f.quanti):
			var a: float = base + i * TAU / f.quanti + randf_range(-0.35, 0.35)
			if randf() < 0.75 and absf(angle_difference(_nota_a, a)) < 0.5: # lascia libera la via delle note
				a += 0.9
			var quale := fase
			if fase == 5:
				quale = (b + giro) % (5 if giro > 0 and not con_canzone else 2)
			_nasce({tipo = "ostacolo", a = a, v = v, misura = randf_range(f.misura.x, f.misura.y), indice = quale})
	if s == 8 and b % 5 == 3:
		_nasce_oggetto(v)
	if s == 0 and b >= 2 and b % 4 == 2 and _smarrito_preso != giro * 6 + fase \
			and not cose.any(func(c): return c.tipo == "smarrito"):
		_nasce({tipo = "smarrito", a = _nota_a + PI * 0.6 * _verso, v = v * 0.85, misura = 1.1, indice = fase})


func _nasce(o: Dictionary) -> void:
	o.merge({p = 0.0, eta = 0.0, seme = randf() * 9.0, via = false})
	mondo.crea(o)
	cose.append(o)


func _nasce_oggetto(v: float) -> void:
	var scelte := []
	for i in Fasi.OGGETTI.size():
		if attivi[i] <= 0.0 and i != _ultimo_oggetto and (i != Fasi.Oggetto.JACARANDA or vite < 4):
			scelte.append(i)
	if scelte.is_empty():
		return
	_ultimo_oggetto = scelte.pick_random()
	_nasce({tipo = "oggetto", a = _nota_a + PI + randf_range(-0.5, 0.5), v = v * 0.9, misura = 1.15, indice = _ultimo_oggetto})


## Rimanda un suono al prossimo passo, cosi' ogni rumore cade a tempo.
func _a_tempo(cosa: Callable) -> void:
	var t := _tempo_del_passo(_passo)
	_coda.append({t = t if t != INF else musica.ora, cosa = cosa})


# --- cosa succede ----------------------------------------------------------

func _avvisa(testo: String) -> void:
	avviso = testo
	avviso_t = 1.8


func _segna_punti(n: int, dove := Vector2.INF) -> void:
	n *= musica.livello * (2 if attivi[Fasi.Oggetto.TROTTOLA] > 0.0 else 1)
	punti += n
	if dove != Vector2.INF:
		scritte.append({dove = dove, punti = n, vita = 0.8})


func _aggiorna_livello() -> void:
	var l := 1
	for i in Fasi.SERIE_PER_STRUMENTO.size():
		if serie >= Fasi.SERIE_PER_STRUMENTO[i]:
			l = i + 1
	if l > musica.livello:
		musica.livello = l
		_avvisa("La canzone si avvicina" if con_canzone else "Entra: " + Fasi.STRUMENTI[l - 1])


func onda() -> void:
	if modo != Modo.GIOCO:
		return
	var q := fposmod(musica.ora - battito_t, battito_d)
	var a_tempo := minf(q, battito_d - q) / musica.velocita < 0.13
	if cariche < 1:
		musica.effetto("vuoto", -8.0)
		_avvisa("Onda scarica: raccogli note")
		return
	cariche -= 1
	if a_tempo:
		_parti += 1
		_avvisa("A tempo!")
	_onde.append({a = angolo, p = 1.02, fino = 0.15 if a_tempo else 0.5, meta = PI if a_tempo else 0.85, nodo = mondo.crea_onda(angolo, a_tempo)})
	avvitamento = 1.0
	_a_tempo(musica.accordo.bind(accordo, -7.0 if a_tempo else -11.0))


func _urto(o: Dictionary) -> void:
	if attivi[Fasi.Oggetto.LAMPIONE] > 0.0:
		attivi[Fasi.Oggetto.LAMPIONE] = 0.0
		protetta = 0.8
		mondo.scoppio(o.nodo.position, 16)
		musica.effetto("lampione", -8.0)
		_avvisa("Il lampione ti ha protetto")
		return
	vite -= 1
	protetta = 1.6
	serie = 0
	musica.livello = maxi(1, musica.livello - 1)
	scossa = 1.0
	musica.effetto("urto", -4.0)
	mondo.scoppio(o.nodo.position, 22)
	if vite <= 0:
		_finisci("Nessuno in ascolto", "La radio si è rotta nella fase “%s”%s" % [Fasi.ELENCO[fase].nome, "." if con_canzone else ", al giro %d." % (giro + 1)])


func _raccogli(o: Dictionary) -> void:
	var dove := mondo.sullo_schermo(o.nodo.position)
	serie += 1
	serie_migliore = maxi(serie_migliore, serie)
	mondo.scoppio(o.nodo.position, 7)
	match o.tipo:
		"nota":
			note_prese += 1
			_parti += 1
			segnale = minf(1.0, segnale + 0.09)
			_segna_punti(10, dove)
			_a_tempo(musica.corda.bind(accordo[1 + serie % 4] + 12 + (serie / 4 % 2) * 12, -7.0))
		"smarrito":
			_smarrito_preso = giro * 6 + fase
			segnale = 1.0
			_segna_punti(50, dove)
			if not o.indice in ritrovati:
				ritrovati.append(o.indice)
			musica.effetto("crotali", -10.0)
			musica.effetto(Fasi.SMARRITI[o.indice].suono, -8.0)
			_avvisa("Ritrovato: " + Fasi.SMARRITI[o.indice].nome.to_lower())
		"oggetto":
			prendi_oggetto(o.indice)
			_segna_punti(30, dove)
	_aggiorna_livello()


func prendi_oggetto(i: int) -> void:
	var b := Fasi.OGGETTI[i]
	attivi[i] = b.secondi
	if i == Fasi.Oggetto.JACARANDA: vite = mini(4, vite + 1)
	if i == Fasi.Oggetto.MATE: segnale = 1.0
	musica.effetto(b.suono, -8.0)
	_avvisa("%s: %s" % [b.nome, b.effetto])


func _togli(o: Dictionary) -> void:
	o.via = true
	o.nodo.queue_free()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if modo == Modo.GIOCO:
		_gioca(delta)
	elif modo == Modo.MENU:
		mondo.corsa += delta * 9.0
	if modo != Modo.PAUSA:
		scossa = maxf(0.0, scossa - delta * 3.0)
		mondo.disegna(self, delta)


func _gioca(delta: float) -> void:
	_avanza_musica()
	if con_canzone and musica.finita():
		_finisci("La canzone è finita", "Sei arrivato in fondo. Suoni ritrovati: %d." % ritrovati.size())
		return
	for c in _coda.duplicate():
		if musica.ora >= c.t:
			c.cosa.call()
			_coda.erase(c)
	angolo_meta += Input.get_axis("ui_left", "ui_right") * 3.6 * delta
	var prima := angolo
	angolo = lerpf(angolo, angolo_meta, 1.0 - exp(-delta * (10.0 if fase == 3 else 20.0)))
	spinta = lerpf(spinta, (angolo - prima) / maxf(delta, 0.001), 0.2)
	inclinazione = lerpf(inclinazione, angolo, 1.0 - exp(-delta / Fasi.INSEGUIMENTO))
	protetta = maxf(0.0, protetta - delta)
	titolo_t = maxf(0.0, titolo_t - delta)
	avviso_t = maxf(0.0, avviso_t - delta)
	avvitamento = maxf(0.0, avvitamento - delta * 1.9)
	cambio = minf(1.0, cambio + delta / 1.6)
	var lento := 0.5 if attivi[Fasi.Oggetto.BANDONEON] > 0.0 else 1.0
	for i in attivi.size():
		attivi[i] = maxf(0.0, attivi[i] - delta)
	if attivi[Fasi.Oggetto.MATE] <= 0.0:
		segnale = maxf(0.0, segnale - delta / Fasi.SILENZIO)
	punti += delta * 10.0 * musica.livello
	musica.filtra(segnale, delta)
	if segnale <= 0.0:
		_finisci("Troppo silenzio", "Senza ricordi il segnale si spegne. Raccogli note e suoni per tenerlo vivo.")
		return
	for s in scritte:
		s.dove.y -= delta * 50.0
		s.vita -= delta
	scritte = scritte.filter(func(s): return s.vita > 0.0)
	_muovi_onde(delta)
	for o in cose:
		if o.via:
			continue
		_muovi(o, delta, lento)
		if modo != Modo.GIOCO:
			return
	cose = cose.filter(func(o): return not o.via)
	while _parti >= 4:
		_parti -= 4
		cariche = mini(3, cariche + 1)
	var f := Fasi.ELENCO[fase]
	mondo.corsa += delta * lento * (Mondo.Z_NAVE - Mondo.Z_LONTANO) * musica.velocita / ((8.0 if con_canzone else f.arrivo) * f.battito * passo_d())


func _muovi_onde(delta: float) -> void:
	for w in _onde:
		w.p -= delta * 1.1
		var r := Mondo.raggio_di(maxf(w.p, 0.0))
		w.nodo.position.z = Mondo.z_di(w.p)
		w.nodo.scale = Vector3(r, r, r)
		for o in cose:
			if o.tipo == "ostacolo" and not o.via and o.p > w.p - 0.03 and o.p < 1.02 and absf(angle_difference(w.a, o.a)) < w.meta:
				mondo.scoppio(o.nodo.position, 10)
				_segna_punti(15, mondo.sullo_schermo(o.nodo.position))
				_a_tempo(musica.corda.bind(accordo[randi_range(1, 4)] + 12, -12.0))
				_togli(o)
		if w.p < w.fino:
			w.nodo.queue_free()
	_onde = _onde.filter(func(w): return w.p >= w.fino)


func _muovi(o: Dictionary, delta: float, lento: float) -> void:
	var prima: float = o.p
	o.eta += delta
	o.p += o.v * delta * lento
	if o.tipo == "ostacolo":
		if o.indice == 3: o.a += sin(o.eta * 1.6 + o.seme) * 0.5 * delta
		if o.indice == 4: o.a += sin(o.eta + o.seme) * 0.22 * delta
	var da := angle_difference(angolo, o.a)
	var distanza := absf(da) * Mondo.RAGGIO
	if o.tipo != "ostacolo" and o.p > 0.8 and o.p < 1.03 and absf(da) < 0.6:
		o.a -= da * delta * 6.0
	mondo.disponi(o)
	# il tratto percorso in questo fotogramma tocca la nave?
	var tocca: bool = o.p > 0.988 and prima < 1.012
	if o.tipo == "ostacolo":
		if tocca and protetta <= 0.0 and distanza < o.misura * 0.8 + 0.55:
			_urto(o)
			_togli(o)
			return
		if prima < 1.012 and o.p >= 1.012 and distanza < o.misura + 1.5:
			_a_tempo(musica.effetto.bind("piatto", -14.0))
			serie += 1
			_segna_punti(5, mondo.sullo_schermo(o.nodo.position))
			_aggiorna_livello()
	elif o.p > 0.985 and prima < 1.03 and distanza < o.misura + 0.75:
		_raccogli(o)
		_togli(o)
		return
	if o.p > 1.12:
		_togli(o)
