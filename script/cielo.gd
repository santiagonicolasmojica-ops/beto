class_name Cielo
extends Node3D
## Lo spazio aperto attorno alla nave. Cosa si vede in ogni tappa e' scritto in viaggio.gd.
## Ogni valore scivola piano verso quello della tappa: per questo non ci sono stacchi.

const LONTANO := -190.0
const POSTI_NUVOLE := 22
const POSTI_CORPI := 7
const NASCITA := 3.2       # secondi in cui la costellazione si disegna
const SOSTA := 1.8         # poi resta ferma
const VOLO := 2.6          # e raggiunge il suo posto nel cielo

@onready var _fondo: ShaderMaterial = $Fondo.material_override
@onready var _lontane: ShaderMaterial = $StelleLontane.material_override
@onready var _vicine: ShaderMaterial = $StelleVicine.material_override

var _ora := {}                       # valori attuali del cielo
var _tappa := 0
var _tempo := 0.0
var _scorso := 0.0
var _nebulosa := 0.0
var _lampo := 0.0
var _attesa_lampo := 0.0
var _battito := -1.0
var _nuvole: Array[MeshInstance3D] = []
var _corpi: Array[Node3D] = []
var _grandi: Array[Dictionary] = []
var _segni: Array[Dictionary] = []   # una costellazione per tappa
var _nasce := -1                     # quella che si sta disegnando
var _nasce_t := 0.0


func _ready() -> void:
	$StelleLontane.mesh = _forma_lontane()
	$StelleVicine.mesh = _forma_vicine()
	for i in POSTI_NUVOLE:
		var m := MeshInstance3D.new()
		m.mesh = QuadMesh.new()
		m.material_override = ShaderMaterial.new()
		m.material_override.shader = preload("res://shader/nuvola.gdshader")
		$Nuvole.add_child(m)
		_nuvole.append(m)
	for i in POSTI_CORPI:
		var n := Node3D.new()
		$Corpi.add_child(n)
		_corpi.append(n)
	for i in Viaggio.TAPPE.size():
		var m := MeshInstance3D.new()
		m.mesh = Costellazioni.forma(Viaggio.TAPPE[i].disegno)
		m.material_override = ShaderMaterial.new()
		m.material_override.shader = preload("res://shader/costellazione.gdshader")
		m.visible = false
		$Costellazioni.add_child(m)
		_segni.append({nodo = m, accesa = false, luce = 0.0})
	ricomincia(0)


## Nuovo viaggio da una tappa: cielo pulito, nessuna costellazione ricordata.
func ricomincia(tappa: int, con_segno := false) -> void:
	_tappa = tappa
	_ora = _meta(tappa, 0.0)
	_nasce = -1
	for s in _segni:
		s.accesa = false
		s.luce = 0.0
		s.nodo.visible = false
	for g in _grandi:
		g.nodo.queue_free()
	_grandi.clear()
	for i in _nuvole.size():
		_vesti_nuvola(_nuvole[i], LONTANO + (i + randf()) * -LONTANO / _nuvole.size())
	for i in _corpi.size():
		_vesti_corpo(_corpi[i], LONTANO + (i + randf()) * (-LONTANO - 40.0) / _corpi.size())
	_nuovo_grande()
	if con_segno:
		_accendi(tappa)


func cambia(tappa: int) -> void:
	_tappa = tappa
	for g in _grandi:
		g.via = true
	_nuovo_grande()
	_accendi(tappa)


## avanti: quanto spazio passa. progresso: 0..1 dentro la tappa. salto: 0..1 spinta al cambio di fase.
func aggiorna(delta: float, avanti: float, progresso: float, salto: float, colpo: float, battito: float, segnale: float, rollio: float) -> void:
	_tempo += delta
	var k := 1.0 - exp(-delta * 0.9)
	var meta := _meta(_tappa, progresso)
	for c in meta:
		_ora[c] = lerp(_ora[c], meta[c], k)
	avanti *= 1.0 + salto * 2.5
	_scorso = fmod(_scorso + avanti, 17200.0)
	_nebulosa = fmod(_nebulosa + avanti * 0.0022 + delta * 0.006, 1.0)

	_temporale(delta, battito)
	RenderingServer.global_shader_parameter_set("colore", segnale)
	RenderingServer.global_shader_parameter_set("lampo", _lampo)
	RenderingServer.global_shader_parameter_set("foschia", _vec(_ora.medio.lerp(_ora.centro, 0.35)))
	for c in ["centro", "medio", "bordo", "nebula_a", "nebula_b"]:
		_fondo.set_shader_parameter(c, _vec(_ora[c]))
	for c in ["nebula", "orizzonte", "onde"]:
		_fondo.set_shader_parameter(c, _ora[c])
	_fondo.set_shader_parameter("corsa", _nebulosa)
	_fondo.set_shader_parameter("tempo", _tempo)
	_lontane.set_shader_parameter("densita", _ora.stelle)
	_lontane.set_shader_parameter("tempo", _tempo)
	_vicine.set_shader_parameter("densita", _ora.stelle * 0.8 + 0.1)
	_vicine.set_shader_parameter("corsa", _scorso)
	_vicine.set_shader_parameter("scia", _ora.scia * (1.0 + salto * 5.0 + colpo * 0.15))

	for n in _nuvole:
		n.position.z += avanti
		if n.position.z > 0.0:
			_vesti_nuvola(n, LONTANO - randf() * 8.0)
	for n in _corpi:
		n.position += Vector3(0, 0, avanti) + n.get_meta("moto", Vector3.ZERO) * delta
		n.rotate_object_local(Vector3.UP, n.get_meta("giro", 0.0) * delta)
		if n.position.z > 0.0:
			_vesti_corpo(n, LONTANO)
	_muovi_grandi(delta, progresso)
	_muovi_segni(delta, rollio)


# --- valori del cielo ------------------------------------------------------

func _meta(tappa: int, progresso: float) -> Dictionary:
	var t := Viaggio.TAPPE[tappa]
	var fine: Dictionary = t.get("fine", {})
	var d := {}
	for c in ["centro", "medio", "bordo", "nebula_a", "nebula_b", "nebula", "orizzonte", "onde", "stelle", "scia"]:
		d[c] = lerp(t[c], fine[c], progresso) if fine.has(c) else t[c]
	return d


static func _vec(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


## Lampi morbidi e distanziati, sempre sul battito.
func _temporale(delta: float, battito: float) -> void:
	_lampo = maxf(0.0, _lampo - delta * 1.8)
	_attesa_lampo -= delta
	if battito != _battito:
		_battito = battito
		if Viaggio.TAPPE[_tappa].temporale and _attesa_lampo <= 0.0 and randf() < 0.4:
			_lampo = randf_range(0.5, 0.85)
			_attesa_lampo = 2.5


# --- nuvole e corpi --------------------------------------------------------

func _vesti_nuvola(n: MeshInstance3D, z: float) -> void:
	var t := Viaggio.TAPPE[_tappa]
	n.visible = randf() < t.nuvole
	n.position.z = z
	if not n.visible:
		return
	var velo: bool = randf() < t.veli
	var immagine: Texture2D = (Viaggio.VELI if velo else Viaggio.NUVOLE).pick_random()
	var alto := randf_range(8.0, 13.0) if velo else randf_range(4.5, 9.5)
	var largo := alto * immagine.get_width() / immagine.get_height()
	n.mesh.size = Vector2(largo * (1.0 if randf() < 0.5 else -1.0), alto)
	n.rotation.z = randf() * TAU if velo else randf_range(-0.08, 0.08)
	# il bordo resta fuori dal cerchio della nave: le nuvole non coprono mai gli ostacoli
	var a := randf() * TAU
	var mezzo := alto * 0.4 if velo else sqrt(pow(largo * 0.42 * sin(a), 2.0) + pow(alto * 0.42 * cos(a), 2.0))
	var r := Mondo.RAGGIO + 1.8 + mezzo + randf() * randf() * 14.0
	n.position.x = sin(a) * r
	n.position.y = -cos(a) * r
	var i := randi() % int(t.luci.size())
	var m: ShaderMaterial = n.material_override
	m.set_shader_parameter("immagine", immagine)
	m.set_shader_parameter("luce", _vec(t.luci[i]))
	m.set_shader_parameter("ombra", _vec(t.ombre[i]))
	m.set_shader_parameter("forza", 0.7 if velo else 0.95)


func _vesti_corpo(n: Node3D, z: float) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
	var t := Viaggio.TAPPE[_tappa]
	n.position.z = z - randf() * 20.0
	if t.corpi.is_empty() or randf() > t.quanti:
		return
	var a := randf() * TAU
	var r := randf_range(13.0, 26.0)
	n.position = Vector3(sin(a) * r, -cos(a) * r, n.position.z)
	n.scale = Vector3.ONE
	n.rotation = Vector3(randf_range(-0.4, 0.4), randf() * TAU, randf_range(-0.4, 0.4))
	n.set_meta("giro", randf_range(-0.3, 0.3))
	n.set_meta("moto", Vector3.ZERO)
	var scena: PackedScene = t.corpi.pick_random()
	if scena == Viaggio.COMETA: # attraversa il cielo restando fuori dal cerchio della nave
		var verso := a + PI * 0.5 * (1.0 if randf() < 0.5 else -1.0) + randf_range(-0.3, 0.3)
		var v := Vector3(sin(verso), -cos(verso), 0) * randf_range(3.0, 7.0)
		n.set_meta("moto", v)
		n.set_meta("giro", 0.0)
		n.rotation = Vector3(0, 0, atan2(-v.y, -v.x))
	n.scale = Vector3.ONE * randf_range(t.misura.x, t.misura.y)
	n.add_child(scena.instantiate())


func _nuovo_grande() -> void:
	var g: Dictionary = Viaggio.TAPPE[_tappa].grande
	var n: Node3D = g.scena.instantiate()
	$Grandi.add_child(n)
	var d := {nodo = n, dati = g, eta = 0.0, via = false, z = LONTANO + 4.0}
	n.rotation = Vector3(0.25, randf() * TAU, 0.15)
	n.scale = Vector3.ONE * 0.01
	var r: float = g.raggio * g.get("largo", 1.05) + Mondo.RAGGIO + 2.0
	n.position = Vector3(sin(g.angolo) * r, -cos(g.angolo) * r, d.z)
	_svanisci(n, 0.0)
	_grandi.append(d)


func _svanisci(n: Node3D, quanto: float) -> void:
	(n.get_node("Forma").material_override as ShaderMaterial).set_shader_parameter("dissolvi", quanto)
	if n.has_node("Alone"):
		n.get_node("Alone").visible = quanto <= 0.0


func _muovi_grandi(delta: float, progresso: float) -> void:
	for d in _grandi:
		var n: Node3D = d.nodo
		d.eta += delta
		n.scale = Vector3.ONE * d.dati.raggio * smoothstep(0.0, 3.0, d.eta)
		n.get_node("Forma").rotation.y += delta * d.dati.giro
		if d.via:
			d.z += delta * lerpf(20.0, 110.0, clampf((d.z - LONTANO) / 150.0, 0.0, 1.0))
		else:
			d.z = lerpf(d.z, lerpf(LONTANO + 4.0, d.dati.vicino, pow(progresso, 1.2)), 1.0 - exp(-delta * 2.0))
			if d.dati.dissolve:
				_svanisci(n, smoothstep(0.72, 1.0, progresso))
		n.position.z = d.z
		if d.z > d.dati.raggio * 0.5 or (d.via and d.dati.dissolve):
			n.queue_free()
			d.nodo = null
	_grandi = _grandi.filter(func(d): return d.nodo != null)


# --- costellazioni ---------------------------------------------------------

func _accendi(i: int) -> void:
	if _nasce >= 0:
		_segni[_nasce].accesa = true
	_nasce = i
	_nasce_t = 0.0


## Posto fisso di ogni costellazione gia' incontrata: un cerchio attorno al centro.
func _posto(i: int) -> Vector3:
	var a := TAU * i / _segni.size() + 0.5
	return Vector3(sin(a) * 56.0, -cos(a) * 56.0, -178.0)


func _muovi_segni(delta: float, rollio: float) -> void:
	var buio := 0.0
	# piu' ci si allontana, piu' restano solo i ricordi
	var ricordo: float = [0.35, 0.35, 0.3, 0.35, 0.7, 1.0][_tappa]
	for i in _segni.size():
		var s := _segni[i]
		var n: MeshInstance3D = s.nodo
		var m: ShaderMaterial = n.material_override
		m.set_shader_parameter("tempo", _tempo)
		if i == _nasce:
			_nasce_t += delta
			var volo := smoothstep(NASCITA + SOSTA, NASCITA + SOSTA + VOLO, _nasce_t)
			n.visible = true
			n.position = Vector3(0, 0, -160).lerp(_posto(i), volo)
			n.rotation.z = lerp_angle(rollio, 0.0, volo) # dritta per chi guarda, poi dritta nel cielo
			n.scale = Vector3.ONE * lerpf(50.0, 20.0, volo)
			s.luce = lerpf(1.0, ricordo, volo)
			m.set_shader_parameter("svelato", _nasce_t / NASCITA)
			buio = smoothstep(0.0, 0.6, _nasce_t) * (1.0 - volo)
			if volo >= 1.0:
				s.accesa = true
				_nasce = -1
		elif s.accesa:
			n.visible = true
			n.position = _posto(i)
			n.rotation.z = 0.0
			n.scale = Vector3.ONE * 20.0
			m.set_shader_parameter("svelato", 2.0)
			s.luce = lerpf(s.luce, ricordo, 1.0 - exp(-delta))
		m.set_shader_parameter("alfa", s.luce)
	_fondo.set_shader_parameter("buio", buio)


# --- stelle ----------------------------------------------------------------

func _forma_lontane() -> ArrayMesh:
	var caso := RandomNumberGenerator.new()
	caso.seed = 11
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 620:
		var a := caso.randf() * TAU
		var r := sqrt(caso.randf()) * 235.0
		var c := Vector3(sin(a) * r, cos(a) * r, -188.0)
		var d := 0.55 + pow(caso.randf(), 5.0) * 2.0
		var dati := Vector2(caso.randf(), caso.randf())
		for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_uv(v)
			st.set_uv2(dati)
			st.add_vertex(c + Vector3(v.x - 0.5, v.y - 0.5, 0) * d * 2.0)
	return st.commit()


func _forma_vicine() -> ArrayMesh:
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 420:
		var a := caso.randf() * TAU
		var r := lerpf(3.0, 26.0, caso.randf())
		var c := Vector3(sin(a) * r, cos(a) * r, caso.randf() * 172.0)
		var soglia := caso.randf()
		for lato: Vector3 in [Vector3(cos(a), -sin(a), 0) * 0.026, Vector3(sin(a), cos(a), 0) * 0.026]:
			for v in [[-1, 0], [1, 0], [-1, 1], [1, 0], [1, 1], [-1, 1]]:
				st.set_uv(Vector2(v[1], soglia))
				st.add_vertex(c + lato * v[0])
	return st.commit()
