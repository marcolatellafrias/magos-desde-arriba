class_name Tirado
extends Usable
## Un ítem en el piso. Lo comparten todos: se lo lleva el primero que lo junta.

var numero := 0
var item := {}
var pedido := false
var _desde := Vector3.ZERO
var _hasta := Vector3.ZERO
var _t := 0.0
var _cosa := Node3D.new()


func armar(cual: int, que: Dictionary, desde: Vector3, hasta: Vector3) -> void:
	numero = cual
	item = que
	_desde = desde
	_hasta = hasta
	titulo = Items.nombre(que) + (" x%d" % que.n if que.n > 1 else "")
	alcance = 1.5
	blanco = 0.8


func _ready() -> void:
	var m := Items.modelo(item.t)
	_cosa.add_child(m)
	var caja := Iconos.medir(_cosa)
	var largo := maxf(caja.size.x, maxf(caja.size.y, caja.size.z))
	_cosa.scale = Vector3.ONE * (0.75 if Items.tamano(item.t) == Vector2i.ONE else 1.1) / largo
	m.position = -caja.get_center()
	add_child(_cosa)
	if Items.de(item).clase != Items.INGREDIENTE:  # lo bueno se ve de lejos
		var luz := OmniLight3D.new()
		luz.light_color = Color(1, 0.85, 0.5)
		luz.light_energy = 0.7
		luz.omni_range = 2.2
		luz.position.y = 0.6
		add_child(luz)
	global_position = _desde


func _process(delta: float) -> void:
	if _t < 1.0:
		_t = minf(1.0, _t + delta * 2.0)
		global_position = _desde.lerp(_hasta, _t) + Vector3.UP * sin(_t * PI) * 1.6
		if _t >= 1.0:
			Juego.actual.sonidos.tocar("chof", 1.5, -16.0)
	_cosa.position.y = 0.5 + sin(Time.get_ticks_msec() * 0.003 + numero) * 0.06 + marcado * 0.12
	_cosa.rotation.y += delta * (1.2 + marcado * 3.0)


## Sale volando de donde está hasta otro lado.
func volar(hasta: Vector3) -> void:
	_desde = global_position
	_hasta = hasta
	_t = 0.0
	pedido = false


func se_puede() -> bool:
	return _t >= 1.0 and not pedido


func usar() -> void:
	if not Mochila.puedo_juntar(item):
		Juego.actual.hud.decir("No te entra", Color(1, 0.6, 0.35))
		return
	pedido = true
	Juego.actual.pedir("toma", [numero])
