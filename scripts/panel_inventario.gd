class_name PanelInventario
extends PanelContainer
## El inventario: arriba, qué bastón llevás; en el medio, las gemas que le pusiste (Q, W, E, R); abajo,
## todas las gemas. Hay una sola de cada una: la que tiene otro no se puede elegir. Tab lo abre y lo cierra.

const ANCHO := 162.0
const ALTO := 112.0

var _bastones: Array[Button] = []
var _lugares: Array[Button] = []
var _cartas: Array[Button] = []
var _nota: Label


func _ready() -> void:
	add_theme_stylebox_override("panel", _caja(Color(0.07, 0.07, 0.12, 0.95), Color(0.75, 0.6, 0.3, 0.8), 18))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	_titulo(v, "Bastón")
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	v.add_child(fila)
	for i in Baston.LISTA.size():
		var b := _boton(fila, Vector2(287, 62))
		b.pressed.connect(_empunar.bind(i))
		b.draw.connect(_dibujar_baston.bind(b, i))
		_bastones.append(b)
	_titulo(v, "Gemas puestas (tocá una para sacarla)")
	var puestas := HBoxContainer.new()
	puestas.add_theme_constant_override("separation", 10)
	v.add_child(puestas)
	for i in Poderes.TECLAS.size():
		var b := _boton(puestas, Vector2(200, 46))
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(_sacar.bind(i))
		_lugares.append(b)
	_titulo(v, "Todas las gemas: arriba los ataques, abajo las ayudas")
	var grilla := GridContainer.new()
	grilla.columns = Poderes.ATAQUES.size()
	grilla.add_theme_constant_override("h_separation", 10)
	grilla.add_theme_constant_override("v_separation", 10)
	v.add_child(grilla)
	_cartas.resize(Poderes.CANTIDAD)
	for p: int in Poderes.ATAQUES + Poderes.AYUDAS:
		var b := _boton(grilla, Vector2(ANCHO, ALTO))
		b.pressed.connect(_poner.bind(p))
		b.draw.connect(_dibujar.bind(b, p))
		_cartas[p] = b
	var abajo := HBoxContainer.new()
	v.add_child(abajo)
	_nota = Label.new()
	_nota.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nota.modulate.a = 0.8
	abajo.add_child(_nota)
	var listo := _boton(abajo, Vector2(150, 42))
	listo.text = "Listo (Tab)"
	listo.pressed.connect(hide)
	Red.cambio.connect(_mostrar)
	_mostrar()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH


func _titulo(donde: Control, texto: String) -> void:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", 18)
	donde.add_child(l)


func _boton(donde: Control, tamano: Vector2) -> Button:
	var b := Button.new()
	b.custom_minimum_size = tamano
	b.focus_mode = Control.FOCUS_NONE
	donde.add_child(b)
	return b


func _caja(fondo: Color, borde: Color, margen := 8) -> StyleBoxFlat:
	var f := StyleBoxFlat.new()
	f.bg_color = fondo
	f.border_color = borde
	f.set_border_width_all(2)
	f.set_content_margin_all(margen)
	return f


func _pintar(b: Button, fondo: Color, borde: Color) -> void:
	for estado: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(estado, _caja(fondo if estado != "hover" else fondo.lightened(0.08), borde))
	b.queue_redraw()


func _puedo() -> bool:
	return not Juego.actual.mago.conjuro.activo()


func _empunar(cual: int) -> void:
	if not _puedo():
		return
	var entran := Baston.entran(cual)
	var g := Mago.gemas.duplicate()
	if g.size() > entran:  # las que no entran vuelven a la bolsa
		g = g.filter(func(p: int) -> bool: return p != -1).slice(0, entran)
	while g.size() < entran:
		g.append(-1)
	Red.elegir(g, cual)


func _sacar(lugar: int) -> void:
	if _puedo() and lugar < Mago.gemas.size():
		var g := Mago.gemas.duplicate()
		g[lugar] = -1
		Red.elegir(g, Mago.baston)


func _poner(p: int) -> void:
	if not _puedo() or Red.duenio(p) != 0:
		return
	if p in Mago.gemas:
		_sacar(Mago.gemas.find(p))
		return
	var libre := Mago.gemas.find(-1)
	if libre == -1:
		_nota.text = "No entran más gemas en este bastón: sacá una, o agarrá uno más grande."
		return
	var g := Mago.gemas.duplicate()
	g[libre] = p
	Red.elegir(g, Mago.baston)


func _mostrar() -> void:
	_nota.text = "Los ataques se mezclan entre ellos. Las ayudas, no: encadená la misma para que crezca."
	for i in _bastones.size():
		var mio := i == Mago.baston
		_pintar(_bastones[i], Color(0.2, 0.16, 0.1) if mio else Color(0.09, 0.09, 0.13), Color(0.95, 0.78, 0.4) if mio else Color(0.3, 0.28, 0.3))
	for i in _lugares.size():
		_lugares[i].visible = i < Mago.gemas.size()
		if not _lugares[i].visible:
			continue
		var p := Mago.gemas[i]
		var color: Color = Poderes.COLORES[p] if p != -1 else Color(0.5, 0.5, 0.55)
		_lugares[i].text = "%s   %s" % [Poderes.LETRAS[i], Poderes.NOMBRES[p] if p != -1 else "vacío"]
		for estado: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			_lugares[i].add_theme_color_override(estado, color)
		_pintar(_lugares[i], color.darkened(0.78), color.darkened(0.2))
	for p in Poderes.CANTIDAD:
		var color: Color = Poderes.COLORES[p]
		var puesta := p in Mago.gemas
		_cartas[p].disabled = Red.duenio(p) != 0
		if _cartas[p].disabled:
			_pintar(_cartas[p], Color(0.06, 0.06, 0.08), Color(0.2, 0.2, 0.24))
		else:
			_pintar(_cartas[p], color.darkened(0.7 if puesta else 0.88), color if puesta else color.darkened(0.5))


func _dibujar_baston(b: Button, i: int) -> void:
	var f := ThemeDB.fallback_font
	b.draw_string(f, Vector2(14, 25), Baston.LISTA[i].nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	var n := Baston.entran(i)
	b.draw_line(Vector2(14, 44), Vector2(20 + 26 * n, 44), (Baston.LISTA[i].madera as Color).lightened(0.15), 5.0)
	for k in n:
		var p := Mago.gemas[k] if i == Mago.baston and k < Mago.gemas.size() else -1
		var donde := Vector2(28 + 26 * k, 44)
		b.draw_circle(donde, 8.0, Poderes.COLORES[p] if p != -1 else Color(0.05, 0.05, 0.08))
		b.draw_arc(donde, 8.5, 0, TAU, 20, Color(0.8, 0.75, 0.65), 1.5, true)


func _dibujar(b: Button, p: int) -> void:
	var f := ThemeDB.fallback_font
	b.draw_string(f, Vector2(10, 22), Poderes.NOMBRES[p], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Poderes.COLORES[p].lightened(0.15) if not b.disabled else Color(0.4, 0.4, 0.45))
	if b.disabled:
		b.draw_string(f, Vector2(10, 52), "La tiene " + str(Red.jugadores[Red.duenio(p)].nombre), HORIZONTAL_ALIGNMENT_LEFT, ANCHO - 16, 13, Color(1, 1, 1, 0.6))
		return
	var lineas := [[Poderes.SOLO[p], 1.0]]
	if Poderes.AL_MANTENER.has(p):
		lineas.append(["▬ " + Poderes.AL_MANTENER[p], 1.0])
	lineas.append([("+ " if Poderes.es_ayuda(p) else "sumado: ") + Poderes.SUMADO[p], 0.65])
	for i in lineas.size():
		b.draw_string(f, Vector2(10, 104 - 18 * (lineas.size() - 1 - i)), lineas[i][0], HORIZONTAL_ALIGNMENT_LEFT, ANCHO - 14, 13, Color(1, 1, 1, lineas[i][1]))
	var notas: Array = Conjuro.FIGURAS[p]
	Juego.actual.hud.figura(b, Vector2(14.0 + (0.0 if notas.is_empty() else notas[-1][0] * 26.0), 20), p, -1)
