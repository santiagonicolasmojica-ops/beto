class_name Costellazioni
extends RefCounted
## Costellazioni inventate per il gioco. `stelle`: punti tra -1 e 1 (y verso l'alto).
## `linee`: coppie di stelle, nell'ordine in cui si disegnano.

const ELENCO := {
	radio = {
		stelle = [Vector2(-.85, -.55), Vector2(.85, -.55), Vector2(.85, .3), Vector2(-.85, .3), Vector2(.55, .3), Vector2(.95, .95),
			Vector2(-.42, .08), Vector2(-.2, -.12), Vector2(-.42, -.34), Vector2(-.64, -.12), Vector2(.1, .05), Vector2(.62, .05), Vector2(.36, -.28)],
		linee = [0, 1, 1, 2, 2, 4, 4, 3, 3, 0, 4, 5, 6, 7, 7, 8, 8, 9, 9, 6, 10, 11]},
	aquilone = {
		stelle = [Vector2(.1, .95), Vector2(.65, .35), Vector2(0, -.3), Vector2(-.5, .4), Vector2(.05, .37),
			Vector2(.22, -.5), Vector2(-.05, -.68), Vector2(.18, -.84), Vector2(-.12, -1.0)],
		linee = [0, 1, 1, 2, 2, 3, 3, 0, 0, 4, 4, 2, 3, 4, 4, 1, 2, 5, 5, 6, 6, 7, 7, 8]},
	treno = {
		stelle = [Vector2(-.95, -.35), Vector2(-.95, .5), Vector2(-.35, .5), Vector2(-.35, .12), Vector2(.35, .12), Vector2(.35, .6), Vector2(.58, .6),
			Vector2(.58, .12), Vector2(.8, .1), Vector2(.98, -.35), Vector2(-.6, -.55), Vector2(0, -.55), Vector2(.55, -.55), Vector2(.7, .85), Vector2(.35, .98)],
		linee = [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 0, 0, 10, 10, 11, 11, 12, 12, 9, 6, 13, 13, 14]},
	jacaranda = {
		stelle = [Vector2(.05, -1.0), Vector2(0, -.35), Vector2(-.42, 0), Vector2(.4, .02), Vector2(.02, .3), Vector2(-.85, .1), Vector2(-.62, .5),
			Vector2(-.18, .82), Vector2(.32, .85), Vector2(.7, .52), Vector2(.88, .1), Vector2(-.7, -.6), Vector2(.55, -.75)],
		linee = [0, 1, 1, 2, 1, 3, 1, 4, 2, 5, 2, 6, 4, 7, 4, 8, 3, 9, 3, 10, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10]},
	lampione = {
		stelle = [Vector2(-.3, -1.0), Vector2(.3, -1.0), Vector2(0, -.82), Vector2(0, .3), Vector2(-.2, .4), Vector2(.2, .4), Vector2(.3, .78),
			Vector2(-.3, .78), Vector2(0, 1.0), Vector2(0, .58), Vector2(-.35, .12), Vector2(.35, .12)],
		linee = [0, 1, 0, 2, 1, 2, 2, 3, 3, 10, 3, 11, 3, 4, 3, 5, 4, 7, 5, 6, 7, 6, 7, 8, 8, 6]},
	casa = {
		stelle = [Vector2(-.7, -.7), Vector2(.7, -.7), Vector2(.7, .15), Vector2(0, .8), Vector2(-.7, .15), Vector2(.42, .41), Vector2(.42, .85),
			Vector2(-.12, -.7), Vector2(-.12, -.2), Vector2(.2, -.2), Vector2(.2, -.7), Vector2(0, .3), Vector2(-.98, -.05), Vector2(.98, -.05)],
		linee = [0, 7, 7, 10, 10, 1, 1, 2, 2, 5, 5, 3, 3, 4, 4, 0, 4, 2, 5, 6, 7, 8, 8, 9, 9, 10, 4, 12, 2, 13]},
}


static func forma(nome: String) -> ArrayMesh:
	var d: Dictionary = ELENCO[nome]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var linee: Array = d.linee
	var n := linee.size() / 2
	var nasce := {}
	for i in n:
		var a: Vector2 = d.stelle[linee[i * 2]]
		var b: Vector2 = d.stelle[linee[i * 2 + 1]]
		nasce[linee[i * 2]] = nasce.get(linee[i * 2], float(i) / n)
		nasce[linee[i * 2 + 1]] = nasce.get(linee[i * 2 + 1], float(i + 1) / n)
		var dir := (b - a).normalized()
		var lato := dir.orthogonal() * 0.012
		a += dir * 0.05
		b -= dir * 0.05
		for k in 8: # la linea si allunga a pezzetti
			var p := a.lerp(b, k / 8.0)
			var q := a.lerp(b, (k + 1) / 8.0)
			_quadro(st, [p - lato, q - lato, q + lato, p + lato], Vector2((i + k / 8.0) / n * 0.9, 0))
	for i in d.stelle.size():
		var c: Vector2 = d.stelle[i]
		var r := 0.15 if i % 3 == 0 else 0.11
		_quadro(st, [c + Vector2(-r, -r), c + Vector2(r, -r), c + Vector2(r, r), c + Vector2(-r, r)], Vector2(nasce.get(i, 0.95) * 0.9, 1))
	return st.commit()


static func _quadro(st: SurfaceTool, v: Array, dati: Vector2) -> void:
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for j in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uv[j])
		st.set_uv2(dati)
		st.add_vertex(Vector3(v[j].x, v[j].y, 0))
