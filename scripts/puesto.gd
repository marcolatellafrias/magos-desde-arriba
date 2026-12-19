class_name Puesto
extends Node3D
## Algo que se queda un rato en la arena: un doble, unas puertas, una pared. Sus modificadores
## les pasan a los que se acercan. Está en todas las máquinas; pega sólo la que manda.

var golpe: Golpe
var quien := 1
var vida := 6.0
var alcance := 1.9
var _latido := 0.3


static func todos(que: StringName) -> Array[Node]:
	return Juego.actual.get_tree().get_nodes_in_group(que)


## Los puntos alrededor de los que hace efecto.
func focos() -> Array[Vector3]:
	return [global_position]


func terminar() -> void:
	queue_free()


## Cada modificador cuelga su materia, para que se vea qué hace.
func adornar(donde: Node3D, radio: float) -> void:
	for p in Poderes.CANTIDAD:
		if golpe.mod(p) > 0 and p != Poderes.ECO:
			var e := Efectos.estela(p, radio, mini(30, 8 + golpe.mod(p) * 5))
			e.position.y = 0.9
			donde.add_child(e)


func _physics_process(delta: float) -> void:
	vida -= delta
	_latido -= delta
	if _latido <= 0.0:
		_latido = 0.5
		if Red.manda() and golpe.tiene_mods():
			for f in focos():
				Juego.actual.hechizos.aura(f, golpe, alcance, quien)
	if vida <= 0.0:
		terminar()
