class_name Tirado
extends Usable
## Un ítem en el piso, con cuerpo: cae, rueda, lo empuja el viento y lo agarra la telequinesis.
## Lo comparten todos: se lo lleva el primero que lo junta.

const GRAVEDAD := 19.6

var numero := 0
var item := {}
var pedido := false
var cuerpo: Cosa
var _desde := Vector3.ZERO
var _hasta := Vector3.ZERO
var _t := 0.0
var _brillo: StandardMaterial3D


## Lo que se mueve. Sólo lastima si alguien lo tiró a propósito.
class Cosa extends Objeto:
	func _al_chocar(otro: Node) -> void:
		if tirador != 0:
			super(otro)
		elif _velocidad_antes.length() > 2.5 and copia == null:
			Juego.actual.sonidos.tocar("chof", randf_range(1.1, 1.6), -16.0)

	func _physics_process(delta: float) -> void:
		super(delta)
		if tirador != 0 and linear_velocity.length() < 1.0:
			tirador = 0


func armar(cual: int, que: Dictionary, desde: Vector3, hasta: Vector3) -> void:
	numero = cual
	item = que
	_desde = desde
	_hasta = hasta
	titulo = Items.nombre(que) + (" x%d" % que.n if que.n > 1 else "")
	alcance = 1.7
	blanco = 0.8


func _ready() -> void:
	cuerpo = Cosa.new()
	var m := Items.modelo(item.t)
	var cosa := Node3D.new()
	cosa.add_child(m)
	var caja := Iconos.medir(cosa)
	var largo := maxf(caja.size.x, maxf(caja.size.y, caja.size.z))
	var talla: float = {Items.BASTON: 1.7, Items.TUNICA: 1.0, Items.BOTAS: 0.75, Items.CABEZA: 0.85}.get(Items.de(item).clase, 0.55) / largo
	cosa.scale = Vector3.ONE * talla
	m.position = -caja.get_center()
	cuerpo.add_child(cosa)
	_brillo = StandardMaterial3D.new()
	_brillo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_brillo.albedo_color = Color(1, 0.95, 0.8, 0.0)
	for malla: MeshInstance3D in cosa.find_children("*", "MeshInstance3D", true, false):
		malla.material_overlay = _brillo
	cuerpo.preparar((caja.size * talla).max(Vector3.ONE * 0.14), 0.6, 0.0)
	cuerpo.collision_layer = Objeto.RESTOS
	cuerpo.gravity_scale = GRAVEDAD / float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	cuerpo.linear_damp = 0.3
	cuerpo.angular_damp = 1.5
	cuerpo.rotation = Vector3(numero * 1.3, numero * 2.1, 0.4)
	Juego.actual.add_child(cuerpo)
	cuerpo.global_position = _desde
	for mago: Mago in Juego.actual.magos.values():  # no le rebota al que lo tira
		cuerpo.add_collision_exception_with(mago)
	Juego.actual.registrar(cuerpo, numero)
	volar(_hasta)
	cuerpo.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-3, 3), randf_range(-4, 4))
	global_position = _desde


func _exit_tree() -> void:
	if is_instance_valid(cuerpo):
		cuerpo.queue_free()


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(cuerpo):
		return
	global_position = cuerpo.global_position
	_brillo.albedo_color.a = move_toward(_brillo.albedo_color.a, 0.35 * marcado, delta * 3.0)


## Sale disparado para caer ahí. Lo mueve el que manda; los demás lo ven.
func volar(hasta: Vector3) -> void:
	pedido = false
	if not Red.manda() or not is_instance_valid(cuerpo):
		return
	var desde := cuerpo.global_position
	var t := clampf(desde.distance_to(hasta) / 8.0, 0.3, 0.9)
	cuerpo.sleeping = false
	cuerpo.linear_velocity = (hasta + Vector3.UP * 0.2 - desde) / t * (1.0 + cuerpo.linear_damp * t * 0.5) + Vector3.UP * 0.5 * GRAVEDAD * t


func se_puede() -> bool:
	return _t > 0.35 and not pedido and is_instance_valid(cuerpo)


func usar() -> void:
	if not Mochila.puedo_juntar(item):
		Juego.actual.mago.negar()
		return
	pedido = true
	Juego.actual.pedir("toma", [numero])
