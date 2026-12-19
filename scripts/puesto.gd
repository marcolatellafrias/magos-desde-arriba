class_name Puesto
extends Node3D
## Algo que se queda un rato en la arena: un doble, unas puertas, una pared. Está en todas las
## máquinas.

var quien := 1
var vida := 6.0


static func todos(que: StringName) -> Array[Node]:
	return Juego.actual.get_tree().get_nodes_in_group(que).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())


func terminar() -> void:
	queue_free()


func _physics_process(delta: float) -> void:
	vida -= delta
	if vida <= 0.0:
		terminar()
