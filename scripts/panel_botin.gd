class_name PanelBotin
extends PanelMochila
## Lo que hay adentro de un cofre o encima de un muerto, al lado del inventario. Un clic se lo lleva;
## la barra, todo. Lo que arrastrás desde el inventario hasta acá, queda adentro.

const ARRIBA := 46.0
const FILAS_ := 8

var clave := ""
var de: Usable


func _ready() -> void:
	super()
	hide()


func abrir(u: Usable, cual: String) -> void:
	de = u
	clave = cual
	show()


func cerrar() -> void:
	if visible:
		hide()
		Juego.actual.pedir("cierra", [clave])


func _process(_delta: float) -> void:
	if not visible:
		return
	var j := Juego.actual
	if not is_instance_valid(de) or j.mago.muerto or not j.mochila.visible or ((de.global_position - j.mago.global_position) * Vector3(1, 0, 1)).length() > de.alcance + 1.6:
		cerrar()
		return
	size = Vector2(ANCHO, ARRIBA + CELDA * FILAS_ + 44.0)
	position = Vector2(get_viewport_rect().size.x - ANCHO * 2.0 - 8.0, 0)
	queue_redraw()


func cosas() -> Array:
	return Juego.actual.botines.get(clave, [])


## Dónde va cada cosa: se acomodan solas.
func _lugares() -> Array[Rect2]:
	var res: Array[Rect2] = []
	var puestas: Array[Rect2i] = []
	for c: Dictionary in cosas():
		var tam := Items.tamano(c.t)
		var va := Rect2i(0, FILAS_, 0, 0)
		for k in Mochila.COLUMNAS * FILAS_:
			var r := Rect2i(Vector2i(k % Mochila.COLUMNAS, k / Mochila.COLUMNAS), tam)
			if r.end.x <= Mochila.COLUMNAS and r.end.y <= FILAS_ and puestas.all(func(p: Rect2i) -> bool: return not p.intersects(r)):
				va = r
				break
		puestas.append(va)
		res.append(Rect2(Vector2(MARGEN, ARRIBA) + Vector2(va.position) * CELDA, Vector2(va.size) * CELDA).grow(-1))
	return res


func _gui_input(e: InputEvent) -> void:
	if not e is InputEventMouseButton:
		return
	accept_event()
	if not e.pressed or e.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	if _todo().has_point(e.position):
		llevar_todo()
		return
	var l := _lugares()
	for i in l.size():
		if l[i].has_point(e.position):
			llevar(cosas()[i])
			return


func llevar(c: Dictionary) -> void:
	if Mochila.puedo_juntar(c):
		Juego.actual.pedir("saca", [clave, c])
	else:
		Juego.actual.mago.negar()


func llevar_todo() -> void:
	for c: Dictionary in cosas().duplicate():
		llevar(c)


func _todo() -> Rect2:
	return Rect2(MARGEN, ARRIBA + CELDA * FILAS_ + 8.0, ANCHO - MARGEN * 2.0, 28.0)


func _draw() -> void:
	if not is_instance_valid(de):
		return
	var raton: Vector2 = raton_forzado if raton_forzado != null else get_local_mouse_position()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.07, 0.12, 0.95))
	_texto(Vector2(MARGEN, 30), de.titulo, 20, Color(1, 0.85, 0.5))
	_grilla(ARRIBA, FILAS_)
	var l := _lugares()
	var mira := -1
	for i in l.size():
		var encima := l[i].has_point(raton)
		draw_rect(l[i], _fondo(cosas()[i]).lightened(0.12 if encima else 0.0))
		if encima:
			mira = i
		else:
			_icono(cosas()[i], l[i].grow(-1))
	if l.is_empty():
		_medio(Vector2(ANCHO / 2.0, ARRIBA + 90.0), "vacío", 15, Color(1, 1, 1, 0.35))
	else:
		draw_rect(_todo(), Color(1, 1, 1, 0.2 if _todo().has_point(raton) else 0.1))
		_medio(_todo().get_center() + Vector2(0, 5), "Llevar todo  (espacio)", 14, Color.WHITE)
	if mira != -1:
		_icono(cosas()[mira], l[mira].grow(-1), true)
		_tarjeta(cosas()[mira], l[mira])
	else:
		iconos.quieto()
