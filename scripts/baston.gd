class_name Baston
extends Node3D
## El bastón que lleva el mago. Lo que da está en Items (lugares de cadena); acá, cómo se ve.

const LISTA := [
	{"nombre": "Ramita", "madera": Color(0.5, 0.38, 0.24)},
	{"nombre": "Vara de roble", "madera": Color(0.4, 0.26, 0.15)},
	{"nombre": "Cayado", "madera": Color(0.32, 0.2, 0.16)},
	{"nombre": "Bastón antiguo", "madera": Color(0.2, 0.18, 0.24)}]


## -1: no lleva ninguno.
func armar(cual: int) -> void:
	for n in get_children():
		n.queue_free()
	if cual < 0:
		return
	var madera: Color = LISTA[cual].madera
	var alto := 1.35 + 0.1 * cual
	_vara(Vector3(0, alto / 2.0 - 0.62, 0), Efectos.cono(0.026, 0.036 + 0.005 * cual, alto), madera)
	var punta := alto - 0.62
	var n := cual + 1 if cual > 0 else 0  # la ramita termina en punta; los demás, en una horqueta
	for i in n:
		var a := TAU * i / n + PI / 2.0
		var fuera := Vector3(cos(a), 0, sin(a)) * (0.07 + 0.02 * n)
		var rama := _vara(Vector3(0, punta + 0.02, 0) + fuera * 0.6, Efectos.cono(0.02, 0.014, 0.2), madera.darkened(0.15))
		rama.rotation = Vector3(fuera.z, 0, -fuera.x) * 4.5


func _vara(donde: Vector3, malla: Mesh, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = Efectos.mate(color)
	m.position = donde
	add_child(m)
	return m
