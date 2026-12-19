class_name Orbe
extends Node3D
## Bola de magia que vuela y estalla. Con telequinesis en la cadena, sigue al cursor.

var cadena: Array = []
var potencia := 1.0
var mago: Mago
var quien := 1
var hechizo := 0  # con qué número lo conocen todos
var direccion := Vector3.FORWARD
var _guiada := false
var _vida := 1.6
var _rapidez := 17.0


func _ready() -> void:
	add_to_group("orbe")
	_guiada = Poderes.TELEQUINESIS in cadena
	if _guiada:
		_vida = 3.5
		_rapidez = 13.0
	var r := 0.18 + 0.055 * minf(potencia, 16.0)
	var puestos := []
	for p: int in cadena:
		if p in puestos:
			continue
		var n := Efectos.nucleo(p, r * (1.0 if puestos.is_empty() else 0.7))
		add_child(n)
		n.add_child(Efectos.estela(p, r * 1.2, 26))
		if not puestos.is_empty():  # los que se suman giran alrededor
			n.position = Vector3.RIGHT.rotated(Vector3.UP, puestos.size() * 2.1) * r * 1.3
		puestos.append(p)
	var luz := OmniLight3D.new()
	luz.light_color = Poderes.COLORES[cadena[0]]
	luz.light_energy = 2.0 + potencia * 0.5
	luz.omni_range = 5.0 + potencia
	add_child(luz)


func _physics_process(delta: float) -> void:
	_vida -= delta
	if _guiada and is_instance_valid(mago):
		var hacia := mago.mira + Vector3.UP - global_position
		if hacia.length() > 0.4:
			direccion = direccion.slerp(hacia.normalized(), minf(1.0, 7.0 * delta)).normalized()
	rotate_y(9.0 * delta)
	var paso := direccion * _rapidez * delta
	var consulta := PhysicsShapeQueryParameters3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = 0.35
	consulta.shape = esfera
	consulta.transform = Transform3D(Basis(), global_position + paso)
	var magos: Array[RID] = []
	for m: Mago in Juego.actual.magos.values():
		if m.quien == quien or not Red.fuego_amigo:
			magos.append(m.get_rid())
	consulta.exclude = magos
	var toco := not get_world_3d().direct_space_state.intersect_shape(consulta, 1).is_empty()
	global_position += paso
	if not _guiada:  # si la tiró desde lo alto, baja a la altura del pecho
		global_position.y = lerpf(global_position.y, 1.2, minf(1.0, 7.0 * delta))
	if Red.manda():
		if toco or _vida <= 0.0:
			Juego.actual.hechizos.impacto(global_position, cadena, potencia, quien, false, hechizo)
			queue_free()
	elif toco or _vida < -0.6:
		# Acá ya chocó: se esconde hasta que el que manda diga dónde estalla.
		visible = false
		set_physics_process(false)
		get_tree().create_timer(2.0).timeout.connect(queue_free)
