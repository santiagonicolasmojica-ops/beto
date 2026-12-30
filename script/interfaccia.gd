class_name Interfaccia
extends CanvasLayer
## Menu e pannelli. I nodi si possono spostare e ridisegnare in scene/interfaccia.tscn.

@onready var menu: Control = $Menu
@onready var pannello_oggetti: Control = $Oggetti
@onready var pannello_fasi: Control = $Fasi
@onready var pannello_canzone: Control = $LaTuaCanzone
@onready var pannello_pausa: Control = $Pausa
@onready var pannello_fine: Control = $Fine
@onready var tasto_pausa: Button = $TastoPausa
@onready var ascolto: AudioStreamPlayer = $Ascolto
@onready var scelta_file: FileDialog = $SceltaFile

var gioco: Gioco
var _dopo_analisi := false


func prepara(g: Gioco) -> void:
	gioco = g
	%Gioca.pressed.connect(_gioca)
	%ApriCanzone.pressed.connect(_mostra.bind(pannello_canzone))
	%ApriOggetti.pressed.connect(_mostra.bind(pannello_oggetti))
	%ApriFasi.pressed.connect(_mostra.bind(pannello_fasi))
	for b: Button in [%ChiudiOggetti, %ChiudiFasi, %ChiudiCanzone]:
		b.pressed.connect(func(): _ferma_ascolto(); _mostra(menu))
	tasto_pausa.pressed.connect(func(): gioco.pausa(true))
	%Riprendi.pressed.connect(func(): gioco.pausa(false))
	%EsciPausa.pressed.connect(func(): gioco.torna_al_menu())
	%Riprova.pressed.connect(func(): gioco.riprova())
	%EsciFine.pressed.connect(func(): gioco.torna_al_menu())
	for i in Fasi.OGGETTI.size():
		_riga(%ListaOggetti, Fasi.OGGETTI[i].nome, Fasi.OGGETTI[i].effetto)
	for i in Fasi.ELENCO.size():
		var b := Button.new()
		b.text = Fasi.ELENCO[i].nome
		b.pressed.connect(func(): gioco.comincia(i, true))
		%ListaFasi.add_child(b)
	# la canzone
	%ScegliFile.pressed.connect(_scegli_file)
	scelta_file.file_selected.connect(_file_scelto)
	%Ascolta.pressed.connect(func(): _ferma_ascolto() if ascolto.playing else _ascolta(0.0))
	%Cambio.pressed.connect(_segna)
	%Battito.item_selected.connect(func(i: int): gioco.canzone.battito = [1.0, 0.5, 2.0][i]; gioco.canzone.salva())
	%CancellaCambi.pressed.connect(func(): gioco.canzone.stima(); gioco.canzone.salva(); _elenca_cambi())
	%TogliCanzone.pressed.connect(func(): _ferma_ascolto(); gioco.canzone.togli(); _aggiorna_canzone(); _dici("Canzone tolta da questo dispositivo."))
	%GiocaCanzone.pressed.connect(_gioca)
	gioco.canzone.pronta.connect(func(): _dici(""); _aggiorna_canzone())
	gioco.canzone.errore.connect(_dici)
	gioco.canzone.analizzata.connect(_analizzata)
	_aggiorna_canzone()
	aggiorna()


func al_menu() -> bool:
	return menu.visible


func aggiorna() -> void:
	_ferma_ascolto()
	match gioco.modo:
		Gioco.Modo.MENU: _mostra(menu)
		Gioco.Modo.PAUSA: _mostra(pannello_pausa)
		_: _mostra(null)
	tasto_pausa.visible = gioco.modo == Gioco.Modo.GIOCO
	tasto_pausa.position.y = 10 + gioco.quadro.alto


func _mostra(quale: Control) -> void:
	for p: Control in [menu, pannello_oggetti, pannello_fasi, pannello_canzone, pannello_pausa, pannello_fine]:
		p.visible = p == quale
	if quale == menu:
		gioco.con_canzone = gioco.canzone.c_e()
		var r := gioco.record()
		%Record.text = "Record: " + Gioco.numero(r) if r > 0 else "Alza il volume: i rumori diventano musica."
		%ConCanzone.visible = gioco.canzone.c_e()
		%ConCanzone.text = "Con la tua canzone: " + gioco.canzone.nome


func mostra_fine(titolo: String, testo: String) -> void:
	aggiorna()
	_mostra(pannello_fine)
	%TitoloFine.text = titolo
	%PuntiFine.text = Gioco.numero(gioco.punti)
	%TestoFine.text = testo
	for c in %ListaFine.get_children():
		c.queue_free()
	_riga(%ListaFine, "Suoni ritrovati", "%d su 6" % gioco.ritrovati.size())
	_riga(%ListaFine, "Note raccolte", str(gioco.note_prese))
	_riga(%ListaFine, "Serie migliore", str(gioco.serie_migliore))
	if gioco.con_canzone:
		_riga(%ListaFine, "Tratto", "%d di %d" % [gioco.giro + 1, gioco.canzone.tratti.size()])
	else:
		_riga(%ListaFine, "Giro", str(gioco.giro + 1))


func _riga(dove: Control, a: String, b: String) -> void:
	var r := HBoxContainer.new()
	var sinistra := Label.new()
	sinistra.text = a
	sinistra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var destra := Label.new()
	destra.text = b
	destra.theme_type_variation = "Forte"
	r.add_child(sinistra)
	r.add_child(destra)
	dove.add_child(r)


# --- la canzone del giocatore ----------------------------------------------

func _gioca() -> void:
	_ferma_ascolto()
	var c := gioco.canzone
	if not c.c_e():
		gioco.comincia()
	elif c.tratti.is_empty():
		_dopo_analisi = true
		_mostra(pannello_canzone)
		c.analizza()
	else:
		gioco.comincia(0, false, true)


func _analizzata(riuscita: bool) -> void:
	_dici("" if riuscita else "Non trovo un battito in questo file.")
	if riuscita and _dopo_analisi and pannello_canzone.visible:
		gioco.comincia(0, false, true)
	_dopo_analisi = false


func _process(_d: float) -> void:
	if gioco == null or not pannello_canzone.visible:
		return
	if gioco.canzone.in_analisi:
		_dici("Cerco il battito… %d%%" % int(gioco.canzone.avanzamento * 100))
	for b: Button in [%GiocaCanzone, %Cambio, %ScegliFile, %CancellaCambi, %TogliCanzone]:
		b.disabled = gioco.canzone.in_analisi
	if gioco.canzone.c_e():
		%Posizione.text = "%s di %s" % [_minuti(ascolto.get_playback_position() if ascolto.playing else 0.0), _minuti(gioco.canzone.durata)]
	%Ascolta.text = "Ferma" if ascolto.playing else "Ascolta"


func _scegli_file() -> void:
	_ferma_ascolto()
	scelta_file.popup_centered_ratio(0.95)


func _file_scelto(percorso: String) -> void:
	_dici("Leggo la canzone…")
	await get_tree().process_frame
	gioco.canzone.carica(percorso)


func _aggiorna_canzone() -> void:
	var c := gioco.canzone
	%ModificaCanzone.visible = c.c_e()
	%GiocaCanzone.visible = c.c_e()
	%ScegliFile.text = c.nome if c.c_e() else "Scegli il file"
	if c.c_e():
		%Battito.select([1.0, 0.5, 2.0].find(c.battito))
		_elenca_cambi()


func _elenca_cambi() -> void:
	var c := gioco.canzone
	for n in %ListaCambi.get_children():
		n.queue_free()
	for i in c.segni.size():
		var s := c.segni[i]
		var r := HBoxContainer.new()
		var ora := Button.new()
		ora.text = _minuti(s.t)
		ora.flat = true
		ora.theme_type_variation = "Piatto"
		ora.custom_minimum_size.x = 64
		ora.pressed.connect(func(): _ascolta(s.t))
		var scelta := OptionButton.new()
		scelta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for f in Fasi.ELENCO:
			scelta.add_item(f.nome)
		scelta.select(s.fase)
		scelta.item_selected.connect(func(k: int): s.fase = k; c.salva())
		r.add_child(ora)
		r.add_child(scelta)
		if i > 0:
			var via := Button.new()
			via.text = "Togli"
			via.theme_type_variation = "Piatto"
			via.pressed.connect(func(): c.segni.erase(s); c.salva(); _elenca_cambi())
			r.add_child(via)
		%ListaCambi.add_child(r)


func _segna() -> void:
	if not ascolto.playing:
		_dici("Prima tocca Ascolta.")
	elif gioco.canzone.segna(ascolto.get_playback_position()):
		_dici("")
		_elenca_cambi()
	else:
		_dici("Troppo vicino a un altro cambio: servono almeno 3 secondi.")


func _ascolta(da: float) -> void:
	gioco.musica.riapri()
	ascolto.stream = gioco.canzone.audio
	ascolto.play(da)


func _ferma_ascolto() -> void:
	ascolto.stop()


func _dici(testo: String) -> void:
	%Messaggio.text = testo
	%Messaggio.visible = testo != ""


static func _minuti(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]
