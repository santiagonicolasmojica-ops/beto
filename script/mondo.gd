class_name Mondo
extends Node3D
## Quello che si vede: tubo, stelle, nave, oggetti. Le regole stanno in gioco.gd.

const RAGGIO := 4.2           # distanza della nave dal centro del tubo
const Z_NAVE := -12.0
const Z_LONTANO := -105.0
const INCHIOSTRO := Color("1b1420")
const CREMA := Color("fff3dc")
const CIELI: Array[Color] = [Color("f4d9c0"), Color("9fc9c6"), Color("e2b58c"), Color("efe0c4"), Color("c9d3cf"), Color("f1e6da")]

const OSTACOLI: Array[PackedScene] = [
	preload("res://scene/ostacoli/aquilone.tscn"), preload("res://scene/ostacoli/asteroide.tscn"),
	preload("res://scene/ostacoli/scheggia.tscn"), preload("res://scene/ostacoli/nodo.tscn"),
	preload("res://scene/ostacoli/ombrello.tscn")]
const OGGETTI: Array[PackedScene] = [
	preload("res://scene/oggetti/lampione.tscn"), preload("res://scene/oggetti/trottola.tscn"),
	preload("res://scene/oggetti/bandoneon.tscn"), preload("res://scene/oggetti/jacaranda.tscn"),
	preload("res://scene/oggetti/mate.tscn")]
const NOTA := preload("res://scene/oggetti/nota.tscn")
const SMARRITO := preload("res://scene/oggetti/suono_smarrito.tscn")
const DECORI: Array[Array] = [
	[preload("res://scene/decorazioni/casa.tscn")],
	[preload("res://scene/decorazioni/pianeta.tscn"), preload("res://scene/decorazioni/pianeta_anelli.tscn")],
	[preload("res://scene/decorazioni/punta.tscn")],
	[preload("res://scene/decorazioni/ciambella.tscn")],
	[preload("res://scene/decorazioni/finestra.tscn")],
	[preload("res://scene/decorazioni/casa.tscn")]]

@onready var camera: Camera3D = $Camera
@onready var nave: Node3D = $Nave
@onready var corpo: Node3D = $Nave/Corpo
@onready var altoparlante: Node3D = $Nave/Corpo/Altoparlante
@onready var fiamme: Array[Node] = [$Nave/Corpo/FiammaSinistra, $Nave/Corpo/FiammaDestra]
@onready var lancetta: Node3D = $Nave/Corpo/Lancetta
@onready var sciarpa: Node3D = $Nave/Corpo/Sciarpa
@onready var cupola: Node3D = $Cupola
@onready var anello_battito: Node3D = $Battito
@onready var tubo: ShaderMaterial = $Tubo.material_override
@onready var stelle: ShaderMaterial = $Stelle.material_override
@onready var fondo: StandardMaterial3D = $Fondo.material_override
@onready var spazio: Node3D = $Oggetti
@onready var onda_intera: Mesh = preload("res://modelli/onda_intera.res")
@onready var onda_corta: Mesh = preload("res://modelli/onda_corta.res")

var corsa := 0.0
var tempo := 0.0
var _corsa_prima := 0.0
var _decori: Array[Node3D] = []
var _scintille: Array[Dictionary] = []
var _prossima := 0


func _ready() -> void:
	for i in 11:
		var d := Node3D.new()
		$Decorazioni.add_child(d)
		d.position.z = -138.0 + i * 12.6
		_decori.append(d)
		_vesti(d, 0)
	var forma := BoxMesh.new()
	forma.size = Vector3(0.18, 0.18, 0.18)
	for i in 70:
		var m := MeshInstance3D.new()
		m.mesh = forma
		m.material_override = preload("res://materiali/oro_piatto.tres") if i % 3 == 0 else preload("res://materiali/crema_piatta.tres")
		m.visible = false
		$Scintille.add_child(m)
		_scintille.append({nodo = m, v = Vector3.ZERO, vita = 0.0})
	get_viewport().size_changed.connect(_inquadra)
	_inquadra()


## Il tubo deve stare sempre dentro la larghezza dello schermo.
func _inquadra() -> void:
	var s := get_viewport().get_visible_rect().size
	var aspetto := s.x / s.y
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = clampf(rad_to_deg(2.0 * atan(maxf(0.45 / aspetto, 0.6))), 40.0, 120.0)


static func z_di(p: float) -> float:
	return lerpf(Z_LONTANO, Z_NAVE, p) if p <= 1.0 else Z_NAVE + (Z_NAVE - Z_LONTANO) * (p - 1.0)


static func raggio_di(p: float) -> float:
	return RAGGIO if p >= 1.0 else RAGGIO * (1.0 - (1.0 - p) * (1.0 - p) * 0.97)


func crea(o: Dictionary) -> Node3D:
	var n: Node3D
	match o.tipo:
		"nota": n = NOTA.instantiate()
		"smarrito":
			n = SMARRITO.instantiate()
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_texture = load("res://icone/suono%d.png" % (o.indice + 1))
			n.get_node("Faccia").material_override = m
		"oggetto": n = OGGETTI[o.indice].instantiate()
		_: n = OSTACOLI[o.indice].instantiate()
	spazio.add_child(n)
	o.nodo = n
	disponi(o)
	return n


func disponi(o: Dictionary) -> void:
	var r := raggio_di(o.p)
	var n: Node3D = o.nodo
	n.position = Vector3(sin(o.a) * r, -cos(o.a) * r, z_di(o.p))
	match o.tipo:
		"ostacolo":
			if o.indice in [1, 2, 3]:
				n.rotation = Vector3(o.eta * 0.9 + o.seme, o.eta * 1.2 + o.seme, o.seme)
			else:
				n.rotation = Vector3(0, sin(o.eta * 2.0) * 0.5, o.a + sin(o.eta * 2.4 + o.seme) * 0.3)
		"oggetto":
			n.rotation = Vector3(0, 0, o.a)
			n.get_node("Forma").rotation.y = o.eta * (9.0 if o.indice == Fasi.Oggetto.TROTTOLA else 1.6)
		_:
			n.rotation = Vector3(0, sin(o.eta * 3.0) * 0.45, o.a)
	n.scale = Vector3.ONE * o.misura * minf(1.0, 0.25 + o.p * 4.0)


func svuota() -> void:
	for n in spazio.get_children():
		n.queue_free()


func crea_onda(angolo: float, piena: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = onda_intera if piena else onda_corta
	m.material_override = preload("res://materiali/oro_piatto.tres") if piena else preload("res://materiali/crema_piatta.tres")
	m.rotation.z = angolo
	spazio.add_child(m)
	return m


func scoppio(punto: Vector3, quante: int) -> void:
	for i in quante:
		var s := _scintille[_prossima]
		_prossima = (_prossima + 1) % _scintille.size()
		var a := randf() * TAU
		var f := randf_range(2.0, 8.0)
		s.nodo.position = punto
		s.v = Vector3(cos(a) * f, sin(a) * f, randf_range(-4.0, 8.0))
		s.vita = randf_range(0.3, 0.8)


func sullo_schermo(punto: Vector3) -> Vector2:
	return camera.unproject_position(punto)


## `s` e' lo stato del gioco (vedi gioco.gd).
func disegna(s: Gioco, delta: float) -> void:
	tempo += delta
	var menu := s.modo == Gioco.Modo.MENU
	var dal_battito := fmod(tempo, 0.7) if menu else maxf(0.0, s.musica.ora - s.battito_t) / s.musica.velocita
	var colpo := exp(-dal_battito * 6.0)
	tubo.set_shader_parameter("fase_prima", float(s.fase_prima))
	tubo.set_shader_parameter("fase", float(s.fase))
	tubo.set_shader_parameter("cambio", s.cambio)
	tubo.set_shader_parameter("corsa", fmod(corsa * 0.45, 13800.0))
	tubo.set_shader_parameter("tempo", tempo)
	tubo.set_shader_parameter("battito", colpo)
	tubo.set_shader_parameter("colore", 0.9 if menu else clampf(0.15 + s.segnale * 1.1, 0.15, 1.0))
	stelle.set_shader_parameter("corsa", fmod(corsa, 14000.0))
	stelle.set_shader_parameter("scia", 1.2 if menu else 2.6)
	fondo.albedo_color = CIELI[s.fase if s.cambio > 0.12 else s.fase_prima]

	var passo := minf(corsa - _corsa_prima, 20.0) * 0.8
	_corsa_prima = corsa
	for d in _decori:
		d.position.z += passo
		if d.position.z > 2.0:
			d.position.z -= 138.0
			_vesti(d, s.fase)
		if d.has_meta("giro"):
			d.get_child(-1).rotation.y += delta * float(d.get_meta("giro"))
	for f in _scintille:
		if f.vita > 0.0:
			f.vita -= delta
			f.nodo.position += f.v * delta
			f.nodo.rotation.x += delta * 9.0
		f.nodo.visible = f.vita > 0.0

	camera.rotation.z = sin(tempo * 0.3) * 0.15 if menu else s.inclinazione
	camera.position = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * s.scossa * 0.25
	if menu:
		nave.visible = true
		nave.position = Vector3(0.6, 2.0 + sin(tempo * 1.6) * 0.12, -7.4)
		nave.rotation = Vector3(0.12, 0, -0.1)
		corpo.rotation = Vector3(0, tempo * 0.8, 0)
		nave.scale = Vector3.ONE * 1.05
		cupola.visible = false
		anello_battito.visible = false
	else:
		nave.scale = Vector3.ONE * 0.92
		nave.position = Vector3(sin(s.angolo) * RAGGIO, -cos(s.angolo) * RAGGIO, Z_NAVE)
		nave.rotation = Vector3(0, 0, s.angolo)
		corpo.rotation = Vector3(0.1 + colpo * 0.05, clampf(-s.spinta * 0.16, -0.7, 0.7),
			clampf(-s.spinta * 0.13, -0.6, 0.6) + smoothstep(0.0, 1.0, 1.0 - s.avvitamento) * TAU * signf(s.avvitamento))
		nave.visible = s.modo != Gioco.Modo.FINE and (s.protetta <= 0.0 or int(s.protetta * 9.0) % 2 == 1)
		var luce: float = s.attivi[Fasi.Oggetto.LAMPIONE]
		cupola.visible = luce > 0.0 and (luce > 2.0 or int(luce * 6.0) % 2 == 0)
		cupola.position = nave.position
		cupola.scale = Vector3.ONE * (1.0 + colpo * 0.06)
		anello_battito.visible = s.modo != Gioco.Modo.FINE
		anello_battito.position = nave.position
		var q := clampf(dal_battito * s.musica.velocita / s.battito_d, 0.0, 1.0)
		anello_battito.scale = Vector3.ONE * (1.45 + (1.0 - q) * 0.8)
	altoparlante.scale = Vector3.ONE * (1.0 + colpo * 0.18)
	lancetta.position.x = (fmod(tempo * 0.25, 1.0) - 0.5) * 1.25
	sciarpa.rotation.z = -0.4 + sin(tempo * 9.0) * 0.25
	for f in fiamme:
		var l := 0.7 + colpo * 0.8 + randf() * 0.15
		f.scale = Vector3(1, l, 1)
		f.position.z = 0.35 + l * 0.5


func _vesti(d: Node3D, fase: int) -> void:
	for c in d.get_children():
		d.remove_child(c)
		c.queue_free()
	var a := randf() * TAU
	var r := randf_range(8.0, 10.5)
	d.position = Vector3(sin(a) * r, -cos(a) * r, d.position.z)
	d.rotation.z = a
	d.scale = Vector3.ONE * randf_range(0.8, 1.7)
	d.add_child((DECORI[fase].pick_random() as PackedScene).instantiate())
	d.set_meta("giro", randf_range(-0.5, 0.5) if fase in [1, 2, 3] else 0.0)
