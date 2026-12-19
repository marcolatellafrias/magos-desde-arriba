class_name Baston
extends Node3D
## El bastón que lleva el mago, con sus gemas a la vista. Cuántas gemas entran es, por ahora, todo
## lo que cambia de uno a otro.

const LISTA := [
	{"nombre": "Ramita", "gemas": 1, "madera": Color(0.5, 0.38, 0.24)},
	{"nombre": "Vara de roble", "gemas": 2, "madera": Color(0.4, 0.26, 0.15)},
	{"nombre": "Cayado", "gemas": 3, "madera": Color(0.32, 0.2, 0.16)},
	{"nombre": "Bastón antiguo", "gemas": 4, "madera": Color(0.2, 0.18, 0.24)}]

static var _gema: SphereMesh


static func entran(cual: int) -> int:
	return LISTA[cual].gemas


func armar(cual: int, gemas: Array) -> void:
	for n in get_children():
		n.queue_free()
	var madera: Color = LISTA[cual].madera
	var alto := 1.35 + 0.1 * cual
	_vara(Vector3(0, alto / 2.0 - 0.62, 0), Efectos.cono(0.026, 0.036 + 0.005 * cual, alto), madera)
	var punta := alto - 0.62
	var n := entran(cual)
	for i in n:
		# Una sola va en la punta; varias, en una horqueta alrededor.
		var a := TAU * i / n + PI / 2.0
		var fuera := Vector3(cos(a), 0, sin(a)) * (0.0 if n == 1 else 0.07 + 0.02 * n)
		if n > 1:
			var rama := _vara(Vector3(0, punta + 0.02, 0) + fuera * 0.6, Efectos.cono(0.02, 0.014, 0.2), madera.darkened(0.15))
			rama.rotation = Vector3(fuera.z, 0, -fuera.x) * 4.5
		var p: int = gemas[i] if i < gemas.size() else -1
		if p == -1:
			continue
		if _gema == null:
			_gema = SphereMesh.new()
			_gema.radius = 0.062
			_gema.height = 0.17
			_gema.radial_segments = 5
			_gema.rings = 1
		var g := MeshInstance3D.new()
		g.mesh = _gema
		var m := Efectos.mate(Poderes.COLORES[p])
		m.emission_enabled = true
		m.emission = Poderes.COLORES[p]
		m.emission_energy_multiplier = 1.3
		g.material_override = m
		g.position = Vector3(0, punta + 0.13, 0) + fuera * 1.15
		add_child(g)


func _vara(donde: Vector3, malla: Mesh, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = Efectos.mate(color)
	m.position = donde
	add_child(m)
	return m
