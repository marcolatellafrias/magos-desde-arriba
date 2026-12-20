class_name PanelMochila
extends Control
## El inventario (I): arriba lo puesto, abajo la cuadrícula. Las cosas se arrastran; si las soltás
## afuera, caen al piso. Al pasar por arriba sale su tarjeta, con la cosa girando.

const CELDA := 44.0
const MARGEN := 18.0
const ANCHO := CELDA * Mochila.COLUMNAS + MARGEN * 2.0
const Y_PUESTO := 46.0
const Y_GRILLA := Y_PUESTO + 202.0
const ALTO := Y_GRILLA + CELDA * Mochila.FILAS + 46.0
const LUGARES := {
	"baston": Rect2(18, 0, 62, 188), "tunica": Rect2(124, 0, 104, 106), "botas": Rect2(130, 114, 92, 74),
	"collar": Rect2(272, 8, 62, 62), "anillo": Rect2(272, 88, 62, 62)}
const VACIOS := {"baston": "bastón", "tunica": "túnica", "botas": "botas", "collar": "collar", "anillo": "anillo"}
const AVISO := Color(1, 0.7, 0.4)

var iconos := Iconos.new()
var raton_forzado: Variant = null  # para las pruebas
var _llevo := {}  # lo que tengo agarrado con el mouse
var _de_donde := {}  # para devolverlo: {"lugar"} o {"x", "y"}
var _toma := Vector2.ZERO  # de qué parte lo agarré
var _fuente := ThemeDB.fallback_font


func _ready() -> void:
	add_child(iconos)
	custom_minimum_size = Vector2(ANCHO, ALTO)
	size = custom_minimum_size
	visibility_changed.connect(func() -> void:
		if not visible:
			_devolver())


func _process(_delta: float) -> void:
	if visible:
		position = Vector2(14, (get_viewport_rect().size.y - ALTO) / 2.0)
		queue_redraw()


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_devolver()


# --- Arrastrar ---------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	if not e is InputEventMouseButton:
		return
	accept_event()
	if e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_agarrar(e.position)
		else:
			_soltar(e.position)
	elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed and _llevo.is_empty():
		_usar(e.position)


func _celda(p: Vector2) -> Vector2i:
	return Vector2i(((p - Vector2(MARGEN, Y_GRILLA)) / CELDA).floor())


func _lugar(p: Vector2) -> String:
	for l: String in LUGARES:
		if _caja(l).has_point(p):
			return l
	return ""


func _caja(lugar: String) -> Rect2:
	return Rect2(LUGARES[lugar].position + Vector2(MARGEN, Y_PUESTO), LUGARES[lugar].size)


func _agarrar(p: Vector2) -> void:
	_devolver()
	var l := _lugar(p)
	if l != "" and not Mochila.puesto[l].is_empty():
		_llevo = Mochila.puesto[l]
		_de_donde = {"lugar": l}
		_toma = Vector2(Items.tamano(_llevo.t)) * CELDA / 2.0
		return
	var c := _celda(p)
	var g := Mochila.en(c.x, c.y)
	if g.is_empty():
		return
	_llevo = g.item
	_de_donde = {"x": g.x, "y": g.y}
	_toma = p - Vector2(MARGEN + g.x * CELDA, Y_GRILLA + g.y * CELDA)
	Mochila.sacar(g)


## Vuelve a donde estaba.
func _devolver() -> void:
	if _llevo.is_empty():
		return
	var item := _llevo
	_llevo = {}
	if _de_donde.has("x"):
		_guardar(item, _de_donde)


## En ese casillero, o donde entre, o al piso.
func _guardar(item: Dictionary, en: Dictionary) -> void:
	if not Mochila.poner_en(item, en.x, en.y) and not Mochila.agregar(item):
		Juego.actual.tirar_item(item)


func _soltar(p: Vector2) -> void:
	if _llevo.is_empty():
		return
	var j := Juego.actual
	var item := _llevo
	var puesto: bool = _de_donde.has("lugar")
	var afuera := not Rect2(Vector2.ZERO, size).has_point(p)
	var c := _destino(p)
	if puesto:
		if not afuera and not Mochila.entra(item.t, c.x, c.y):
			_devolver()
		elif _de_donde.lugar == "baston":
			j.hud.decir("Sin bastón no hay magia: ponete otro encima", AVISO)
			_devolver()
		else:
			_llevo = {}
			_sacarse(_de_donde.lugar)
			if afuera:
				j.tirar_item(item, j.cursor())
			else:
				Mochila.poner_en(item, c.x, c.y)
	elif afuera:
		_llevo = {}
		j.tirar_item(item, j.cursor())
	elif _lugar(p) != "":
		if Items.LUGARES.get(Items.de(item).clase, "") == _lugar(p):
			_llevo = {}
			_ponerse(item, _de_donde)
		else:
			j.hud.decir("Eso no va ahí", AVISO)
			_devolver()
	elif Mochila.poner_en(item, c.x, c.y):
		_llevo = {}
		j.sonidos.tocar("chof", 1.6, -16.0)
	else:
		_devolver()


## En qué casillero cae la esquina de lo que llevo.
func _destino(p: Vector2) -> Vector2i:
	return Vector2i(((p - _toma - Vector2(MARGEN, Y_GRILLA)) / CELDA).round())


func _sacarse(lugar: String) -> void:
	Mochila.puesto[lugar] = {}
	Mochila.avisar()


## `item` ya no está en la cuadrícula; lo que tenía puesto va a su lugar.
func _ponerse(item: Dictionary, en: Dictionary) -> void:
	if Juego.actual.mago.conjuro.activo():
		Juego.actual.hud.decir("Terminá el hechizo primero", AVISO)
		_guardar(item, en)
		return
	var antes := Mochila.vestir(item)
	if not antes.is_empty():
		_guardar(antes, en)
	Juego.actual.sonidos.tocar("chof", 1.2, -8.0)


## Clic derecho: lo tomo, me lo pongo o me lo saco.
func _usar(p: Vector2) -> void:
	var l := _lugar(p)
	if l != "":
		if l != "baston" and not Mochila.puesto[l].is_empty() and Mochila.agregar(Mochila.puesto[l]):
			_sacarse(l)
		return
	var c := _celda(p)
	var g := Mochila.en(c.x, c.y)
	if g.is_empty():
		return
	match Items.de(g.item).clase:
		Items.INGREDIENTE:
			Juego.actual.hud.decir("Eso va al caldero o al yunque", Color.WHITE)
		Items.POCION:
			Juego.actual.mago.tomar(g)
		_:
			Mochila.sacar(g)
			_ponerse(g.item, {"x": g.x, "y": g.y})


# --- Dibujar -----------------------------------------------------------------

func _draw() -> void:
	var raton: Vector2 = raton_forzado if raton_forzado != null else get_local_mouse_position()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.07, 0.12, 0.95))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.6, 0.3, 0.8), false, 2.0)
	_texto(Vector2(MARGEN, 30), "Inventario", 20, Color(1, 0.85, 0.5))
	_texto(Vector2(ANCHO - 128, 28), "Tab: cambiar gemas", 12, Color(1, 1, 1, 0.55))
	var mira := {}
	for l: String in LUGARES:
		var r := _caja(l)
		var item: Dictionary = Mochila.puesto[l]
		var lo_llevo: bool = not _llevo.is_empty() and _de_donde.get("lugar", "") == l
		var va: bool = not _llevo.is_empty() and Items.LUGARES.get(Items.de(_llevo).clase, "") == l
		draw_rect(r, Color(0.15, 0.25, 0.14) if va else Color(0.12, 0.1, 0.1))
		draw_rect(r, Color(0.5, 0.9, 0.4) if va else Color(0.5, 0.42, 0.28), false, 2.0)
		if item.is_empty() or lo_llevo:
			_medio(r.get_center() + Vector2(0, 5), VACIOS[l], 13, Color(1, 1, 1, 0.3))
		else:
			_icono(item, r.grow(-5))
			if r.has_point(raton):
				mira = item
	var grilla := Rect2(MARGEN, Y_GRILLA, CELDA * Mochila.COLUMNAS, CELDA * Mochila.FILAS)
	draw_rect(grilla, Color(0.04, 0.04, 0.07))
	for x in Mochila.COLUMNAS + 1:
		draw_line(grilla.position + Vector2(x * CELDA, 0), grilla.position + Vector2(x * CELDA, grilla.size.y), Color(1, 1, 1, 0.1))
	for y in Mochila.FILAS + 1:
		draw_line(grilla.position + Vector2(0, y * CELDA), grilla.position + Vector2(grilla.size.x, y * CELDA), Color(1, 1, 1, 0.1))
	for g in Mochila.guardado:
		var r := _en_grilla(g.x, g.y, g.item.t)
		var encima := r.has_point(raton) and _llevo.is_empty()
		draw_rect(r, _fondo(g.item).lightened(0.12 if encima else 0.0))
		_icono(g.item, r.grow(-1))
		if encima:
			mira = g.item
	draw_rect(grilla, Color(0.5, 0.42, 0.28), false, 2.0)
	_texto(Vector2(MARGEN, ALTO - 26), "Arrastrá para mover; soltá afuera para tirar.", 12, Color(1, 1, 1, 0.6))
	_texto(Vector2(MARGEN, ALTO - 10), "Clic derecho: ponerse o tomar.", 12, Color(1, 1, 1, 0.6))
	if not _llevo.is_empty():
		var c := _destino(raton)
		var tam := Vector2(Items.tamano(_llevo.t)) * CELDA
		if grilla.has_point(raton):
			var hay := Mochila.en(c.x, c.y)
			var va := Mochila.entra(_llevo.t, c.x, c.y) or (not hay.is_empty() and Items.se_apila(hay.item, _llevo))
			draw_rect(Rect2(grilla.position + Vector2(c) * CELDA, tam).intersection(grilla), Color(0.3, 0.9, 0.3, 0.3) if va else Color(0.9, 0.2, 0.2, 0.3))
		_icono(_llevo, Rect2(raton - _toma, tam))
	elif not mira.is_empty():
		_tarjeta(mira, Vector2(ANCHO + 10, clampf(raton.y - 150, 0, ALTO - 320)))


func _en_grilla(x: int, y: int, tipo: String) -> Rect2:
	return Rect2(Vector2(MARGEN + x * CELDA, Y_GRILLA + y * CELDA), Vector2(Items.tamano(tipo)) * CELDA).grow(-1)


func _fondo(item: Dictionary) -> Color:
	match Items.de(item).clase:
		Items.INGREDIENTE: return Color(0.1, 0.12, 0.12)
		Items.POCION: return Color(0.1, 0.12, 0.22)
	return Color(0.2, 0.15, 0.08)


## El dibujo de un ítem, centrado y sin deformar.
func _icono(item: Dictionary, r: Rect2) -> void:
	var tam := Vector2(Items.tamano(item.t))
	var k := minf(r.size.x / tam.x, r.size.y / tam.y)
	draw_texture_rect(iconos.foto(item.t), Rect2(r.get_center() - tam * k / 2.0, tam * k), false)
	if item.n > 1:
		_texto(r.end - Vector2(8.0 * str(item.n).length() + 4, 3), str(item.n), 14, Color.WHITE)
	for i in item.get("q", 0):  # una marca por cada punto de calidad
		draw_circle(r.position + Vector2(6 + i * 8, 6), 3.5, Color(0, 0, 0, 0.8))
		draw_circle(r.position + Vector2(6 + i * 8, 6), 2.5, Color(1, 0.85, 0.35))
	if item.get("m", 0) > 0:
		_texto(r.position + Vector2(2, 14), "+%d" % item.m, 13, Color(1, 0.85, 0.35))


func _tarjeta(item: Dictionary, donde: Vector2) -> void:
	var d := Items.de(item)
	var r := Rect2(donde, Vector2(250, 320))
	draw_rect(r, Color(0.05, 0.05, 0.09, 0.96))
	draw_rect(r, Color(0.75, 0.6, 0.3, 0.8), false, 2.0)
	_medio(Vector2(r.get_center().x, donde.y + 28), Items.nombre(item), 17, Color(1, 0.85, 0.5))
	_medio(Vector2(r.get_center().x, donde.y + 46), Items.CLASES[d.clase], 12, Color(1, 1, 1, 0.55))
	draw_texture_rect(iconos.girando(item.t), Rect2(donde + Vector2(45, 54), Vector2(160, 160)), false)
	draw_multiline_string(_fuente, donde + Vector2(14, 236), Items.que_hace(item), HORIZONTAL_ALIGNMENT_CENTER, 222, 14, 3, Color.WHITE)
	if d.has("ritmo"):
		_medio(Vector2(donde.x + 70, donde.y + 304), "su ritmo", 12, Color(1, 1, 1, 0.55))
		PanelMochila.figura(self, Vector2(donde.x + 130, donde.y + 300), d.ritmo)


## Punto es tocar, barra es mantener.
static func figura(lienzo: CanvasItem, desde: Vector2, ritmo: Array) -> void:
	var antes := desde
	lienzo.draw_circle(desde, 5.0, Color.WHITE)
	for n: Array in ritmo:
		var p := desde + Vector2(n[0] * 28.0, 0)
		if n[1] == Conjuro.SOLTAR:
			lienzo.draw_line(antes, p, Color.WHITE, 7.0)
		else:
			lienzo.draw_circle(p, 5.0, Color.WHITE)
		antes = p


func _texto(donde: Vector2, texto: String, tam: int, color: Color) -> void:
	draw_string_outline(_fuente, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0, 0, 0, color.a * 0.8))
	draw_string(_fuente, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


func _medio(donde: Vector2, texto: String, tam: int, color: Color) -> void:
	_texto(donde - Vector2(_fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x / 2.0, 0), texto, tam, color)
