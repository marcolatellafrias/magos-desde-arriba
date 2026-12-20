class_name Dardo
extends Node3D
## Lo que tira un brujo: va despacio y derecho. Lo frena una pared, lo cruzan las puertas y una
## ráfaga de viento lo devuelve. Vuela en todas las máquinas; lastima sólo la que manda.

const RAPIDEZ := 9.5
const DANO := 20.0  # justo lo que corta una cadena

var numero := 0
var direccion := Vector3.FORWARD
var quien := 0  # el mago que lo devolvió, o el que levantó al brujo; 0 = es de un bicho
var _vida := 3.2
var _esfera := SphereShape3D.new()


func _ready() -> void:
	add_to_group("dardo")
	_esfera.radius = 0.28
	add_child(Efectos.nucleo(Poderes.TELEQUINESIS, 0.2))
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.9, 0.3, 0.8)
	luz.light_energy = 1.5
	luz.omni_range = 3.5
	add_child(luz)


func rebotar(desde: Vector3, dir: Vector3, de: int) -> void:
	global_position = desde
	direccion = dir
	quien = de
	_vida = 2.0
	Juego.actual.efectos.chispas(desde, Poderes.COLORES[Poderes.VIENTO], 12, 9.0, 0.6, dir)


func _physics_process(delta: float) -> void:
	if Juego.actual.parado > 0.0:
		return
	_vida -= delta
	global_position += direccion * RAPIDEZ * (2.0 if quien != 0 else 1.0) * delta
	for p: Puertas in Puesto.todos("puertas"):
		var sale: Variant = p.cruzar(self, global_position)
		if sale != null:
			global_position = sale
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = _esfera
	consulta.transform = Transform3D(Basis(), global_position)
	var no: Array[RID] = []
	if quien == 0:
		for d in Juego.actual.dummies:
			if d.bando == 0:
				no.append(d.get_rid())
	else:
		for m: Mago in Juego.actual.magos.values():
			no.append(m.get_rid())
		for d in Juego.actual.dummies:
			if d.bando != 0:
				no.append(d.get_rid())
	consulta.exclude = no
	consulta.collision_mask = 1
	var toca := get_world_3d().direct_space_state.intersect_shape(consulta, 1)
	if toca.is_empty() and _vida > 0.0:
		return
	if Red.manda() and not toca.is_empty():
		if toca[0].collider is Mago:
			Juego.actual.hechizos.lastimar(toca[0].collider, DANO, direccion * 5.0, Poderes.TELEQUINESIS)
		elif toca[0].collider is Dummy:
			(toca[0].collider as Dummy).tirador = quien
			(toca[0].collider as Dummy).recibir(DANO * 2.0, direccion * 10.0, Poderes.TELEQUINESIS, 2.0)
	Juego.actual.efectos.brote(Poderes.TELEQUINESIS, global_position, 12, 5.0, 0.5, 0.35)
	queue_free()
