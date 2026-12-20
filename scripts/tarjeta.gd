class_name Tarjeta
## El cuadrito con datos que sale al pasar el mouse. Es el mismo en todos lados: inventario, botín,
## pociones y elementos. Mide lo que mide el texto, y va pegado arriba de la cosa o, si no entra, abajo.

const FONDO := Color(0, 0, 0, 0.93)
const TITULO := Color(1, 0.85, 0.5)


static func de_item(lienzo: CanvasItem, item: Dictionary, de: Rect2, limite: Rect2) -> void:
	var d := Items.de(item)
	dibujar(lienzo, de, limite, Items.nombre(item), Items.CLASES[d.clase], Items.que_hace(item), d.get("ritmo"))


## `ritmo`: las notas después de la primera, o null si no lleva.
static func dibujar(lienzo: CanvasItem, de: Rect2, limite: Rect2, titulo: String, clase: String, dice: String, ritmo: Variant = null) -> void:
	var f := ThemeDB.fallback_font
	var ancho := clampf(f.get_string_size(dice, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, 90.0, 190.0)
	ancho = ceilf(maxf(ancho, f.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x)) + 2.0
	var texto := f.get_multiline_string_size(dice, HORIZONTAL_ALIGNMENT_CENTER, ancho, 13).y
	var tam := Vector2(ancho + 20.0, 48.0 + texto + (24.0 if ritmo != null else 0.0))
	var y := de.position.y - tam.y - 2.0
	if y < limite.position.y:
		y = de.end.y + 2.0
	var x := clampf(de.get_center().x - tam.x / 2.0, limite.position.x + 4.0, maxf(limite.position.x + 4.0, limite.end.x - tam.x - 4.0))
	var r := Rect2(x, y, tam.x, tam.y)
	var medio := r.get_center().x
	lienzo.draw_rect(r, FONDO)
	_medio(lienzo, f, Vector2(medio, y + 20), titulo, 15, TITULO)
	_medio(lienzo, f, Vector2(medio, y + 35), clase, 11, Color(1, 1, 1, 0.55))
	lienzo.draw_multiline_string(f, Vector2(x + 10, y + 53), dice, HORIZONTAL_ALIGNMENT_CENTER, ancho, 13, -1, Color.WHITE)
	if ritmo != null:
		var notas: Array = ritmo
		var largo: float = 0.0 if notas.is_empty() else notas[-1][0] * 28.0
		PanelMochila.figura(lienzo, Vector2(medio - largo / 2.0, r.end.y - 13), notas)


static func _medio(lienzo: CanvasItem, f: Font, donde: Vector2, texto: String, tam: int, color: Color) -> void:
	donde.x -= f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x / 2.0
	lienzo.draw_string(f, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)
