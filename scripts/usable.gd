class_name Usable
extends Node3D
## Algo de la arena en lo que se hace clic: el mago camina hasta ahí y lo usa.

var titulo := ""
var alcance := 2.3  # desde qué tan cerca se usa
var blanco := 1.2  # cuánto mide para el cursor
var marcado := 0.0  # lo está mirando el cursor


func _enter_tree() -> void:
	add_to_group("usable")


func se_puede() -> bool:
	return true


func usar() -> void:
	pass


func _chocar(radio: float, alto: float) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var f := CylinderShape3D.new()
	f.radius = radio
	f.height = alto
	c.shape = f
	c.position.y = alto / 2.0
	b.add_child(c)
	add_child(b)


func _pieza(malla: Mesh, color: Color, donde: Vector3, textura := "", padre: Node3D = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = Efectos.mate(color, textura)
	m.position = donde
	padre.add_child(m)
	return m
