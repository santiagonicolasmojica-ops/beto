class_name Quadro
extends Control
## Quadro comandi: vita, onda, punti, strumenti, segnale, oggetti attivi, messaggi.

const INCHIOSTRO := Color("1b1420")
const SPENTO := Color("3a2d38")
const CREMA := Color("fff3dc")
const ORO := Color("ffd23f")
const TITOLI := preload("res://font/Chango-Regular.ttf")
const TESTO := preload("res://font/rubik_semibold.tres")

var gioco: Gioco
var alto := 0.0     # spazio per la tacca del telefono


func _ready() -> void:
	get_viewport().size_changed.connect(_tacca)
	_tacca()


func _tacca() -> void:
	if OS.has_feature("mobile"):
		var scala := size.x / maxf(1.0, DisplayServer.window_get_size().x)
		alto = DisplayServer.get_display_safe_area().position.y * scala


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	if gioco == null or gioco.modo == Gioco.Modo.MENU:
		return
	var w := size.x
	draw_rect(Rect2(0, 0, w, 112 + alto), INCHIOSTRO)
	draw_set_transform(Vector2(0, alto))
	_avanzamento(w)
	for i in 4:
		draw_rect(Rect2(16 + i * 17, 41, 8, 14), Color("ff6a45") if i < gioco.vite else SPENTO)
	for i in 3:
		draw_circle(Vector2(104 + i * 21, 48), 7, CREMA if i < gioco.cariche else SPENTO, true, -1.0, true)
	draw_string(TITOLI, Vector2(150, 57), Gioco.numero(gioco.punti), HORIZONTAL_ALIGNMENT_RIGHT, w - 218, 24, CREMA)
	if gioco.con_canzone:
		draw_string(TESTO, Vector2(16, 84), "Sintonia", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, CREMA)
		for i in 5:
			draw_rect(Rect2(84 + i * (w - 95) / 5.0, 72, (w - 95) / 5.0 - 7, 14), ORO if i < gioco.musica.livello else SPENTO)
	else:
		var largo := (w - 28 - 4 * 5.5) / 5.0
		for i in 5:
			var acceso := i < gioco.musica.livello
			var x := 14 + i * (largo + 5.5)
			draw_rect(Rect2(x, 68, largo, 22), ORO if acceso else SPENTO)
			draw_string(TESTO, Vector2(x, 84), Fasi.STRUMENTI[i], HORIZONTAL_ALIGNMENT_CENTER, largo, 13, INCHIOSTRO if acceso else Color("c9bfc4"))
	draw_rect(Rect2(14, 97, w - 28, 7), SPENTO)
	draw_rect(Rect2(14, 97, (w - 28) * gioco.segnale, 7), Color("ff6a45") if gioco.segnale < 0.35 else Color("9fd3cc"))
	var x := 14.0
	for i in Fasi.OGGETTI.size():
		if gioco.attivi[i] > 0.0:
			draw_rect(Rect2(x, 118, 112, 22), INCHIOSTRO)
			draw_rect(Rect2(x, 136, 112 * gioco.attivi[i] / Fasi.OGGETTI[i].secondi, 4), Color("b9a2ff"))
			draw_string(TESTO, Vector2(x + 8, 132), Fasi.OGGETTI[i].nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, CREMA)
			x += 118
	if gioco.modo != Gioco.Modo.FINE:
		_messaggi(w)
	draw_set_transform(Vector2.ZERO)
	for s in gioco.scritte:
		_scritta("+%d" % s.punti, s.dove.y - 26, TESTO, 17, Color(ORO, minf(1.0, s.vita * 2.0)), s.dove.x - 60, 120)


func _avanzamento(w: float) -> void:
	if gioco.con_canzone:
		var lunga := gioco.canzone.durata
		draw_rect(Rect2(15, 19, w - 90, 8), Color("5b4750"))
		draw_rect(Rect2(15, 19, (w - 90) * clampf(gioco.musica.ora / lunga, 0, 1), 8), Color("e9c57e"))
		for t in gioco.canzone.tratti:
			draw_rect(Rect2(14 + (w - 90) * t.t / lunga, 16, 2, 14), CREMA)
		return
	var totale := 0.0
	for i in Fasi.ELENCO.size():
		totale += Gioco.durata_fase(i)
	var x := 15.0
	for i in Fasi.ELENCO.size():
		var largo := (w - 88) * Gioco.durata_fase(i) / totale
		draw_rect(Rect2(x, 19, largo - 6, 8), Color("5b4750"))
		var pieno := 1.0 if i < gioco.fase else (clampf(gioco.musica.ora * Fasi.ELENCO[i].velocita / Gioco.durata_fase(i) / Fasi.ELENCO[i].velocita, 0, 1) if i == gioco.fase else 0.0)
		draw_rect(Rect2(x, 19, (largo - 6) * pieno, 8), ORO)
		x += largo


func _messaggi(w: float) -> void:
	if gioco.titolo_t > 0.0:
		var c := Color(CREMA, minf(1.0, gioco.titolo_t * 2.0))
		_scritta(Fasi.ELENCO[gioco.fase].nome, 200, TITOLI, 42, c, 0, w)
		if not gioco.con_canzone:
			for i in 2:
				_scritta(Fasi.ELENCO[gioco.fase].versi[i], 234 + i * 24, TESTO, 18, c, 0, w)
	if gioco.avviso_t > 0.0:
		_scritta(gioco.avviso, 166, TESTO, 19, Color(CREMA, minf(1.0, gioco.avviso_t * 2.0)), 0, w)
	elif gioco.segnale < 0.35 and gioco.titolo_t <= 0.0:
		_scritta("I ricordi svaniscono: cerca le note", 166, TESTO, 18, CREMA, 0, w)


func _scritta(testo: String, y: float, font: Font, corpo: int, colore: Color, x: float, largo: float) -> void:
	draw_string_outline(font, Vector2(x, y), testo, HORIZONTAL_ALIGNMENT_CENTER, largo, corpo, 7, Color(INCHIOSTRO, colore.a))
	draw_string(font, Vector2(x, y), testo, HORIZONTAL_ALIGNMENT_CENTER, largo, corpo, colore)
