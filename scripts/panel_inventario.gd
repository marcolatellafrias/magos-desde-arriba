class_name PanelInventario
extends PanelContainer
## Los elementos (Tab): arriba, los que llevás (Q, W, E, R); abajo, todos. El que tiene otro jugador
## no se puede elegir. Son del mago, no del bastón.

const ANCHO := 162.0
const ALTO := 112.0

var _lugares: Array[Button] = []
var _cartas: Array[Button] = []
var _nota: Label


func _ready() -> void:
	add_theme_stylebox_override("panel", _caja(Color(0.07, 0.07, 0.12, 0.95), Color.TRANSPARENT, 18))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	_titulo(v, "Tus elementos (tocá uno para sacarlo)")
	var puestas := HBoxContainer.new()
	puestas.add_theme_constant_override("separation", 10)
	v.add_child(puestas)
	for i in Poderes.TECLAS.size():
		var b := _boton(puestas, Vector2(200, 46))
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(_sacar.bind(i))
		_lugares.append(b)
	_titulo(v, "Todos los elementos: arriba los ataques, abajo las ayudas y el espíritu")
	var grilla := GridContainer.new()
	grilla.columns = Poderes.ATAQUES.size()
	grilla.add_theme_constant_override("h_separation", 10)
	grilla.add_theme_constant_override("v_separation", 10)
	v.add_child(grilla)
	_cartas.resize(Poderes.CANTIDAD)
	for p: int in Poderes.ATAQUES + Poderes.AYUDAS + [Poderes.ESPIRITU]:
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
		_nota.text = "Ya llevás cuatro: sacá uno."
		return
	var g := Mago.gemas.duplicate()
	g[libre] = p
	Red.elegir(g, Mago.baston)


func _mostrar() -> void:
	_nota.text = "Los ataques se mezclan entre ellos. Las ayudas, no: encadená la misma para que crezca. Espíritu va primero, y le podés sumar ataques."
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


func _dibujar(b: Button, p: int) -> void:
	var f := ThemeDB.fallback_font
	b.draw_string(f, Vector2(10, 22), Poderes.NOMBRES[p], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Poderes.COLORES[p].lightened(0.15) if not b.disabled else Color(0.4, 0.4, 0.45))
	if b.disabled:
		b.draw_string(f, Vector2(10, 52), "Lo tiene " + str(Red.jugadores[Red.duenio(p)].nombre), HORIZONTAL_ALIGNMENT_LEFT, ANCHO - 16, 13, Color(1, 1, 1, 0.6))
		return
	var hud := Juego.actual.hud
	var suma: String = ("+ " if Poderes.es_ayuda(p) or p == Poderes.ESPIRITU else "sumado: ") + Poderes.SUMADO[p]
	b.draw_string(f, Vector2(10, 104), suma, HORIZONTAL_ALIGNMENT_LEFT, ANCHO - 14, 13, Color(1, 1, 1, 0.65))
	if Poderes.modos(p).size() > 3:  # no entran: están en su recuadro
		b.draw_string(f, Vector2(10, 44), "%d variantes" % Poderes.modos(p).size(), HORIZONTAL_ALIGNMENT_LEFT, ANCHO - 14, 13)
		b.draw_string(f, Vector2(10, 64), "Elegís en el recuadro de abajo", HORIZONTAL_ALIGNMENT_LEFT, ANCHO - 14, 12, Color(1, 1, 1, 0.65))
		return
	if Poderes.VARIANTES.has(p):  # se elige tocando su recuadro, abajo
		var modos := Poderes.modos(p)
		for k in modos.size():
			var y := 38.0 + (17.0 if modos.size() > 2 else 22.0) * k
			hud.escribir(b, Vector2(15, y), Conjuro.empieza(p, modos[k]), -1, 13.0)
			b.draw_string(f, Vector2(50, y + 4), Poderes.dice(p, modos[k]), HORIZONTAL_ALIGNMENT_LEFT, ANCHO - 52, 12)
		return
	hud.escribir(b, Vector2(15, 42), Conjuro.empieza(p, Poderes.TOQUE))
	b.draw_string(f, Vector2(10, 82), Poderes.SOLO[p], HORIZONTAL_ALIGNMENT_LEFT, ANCHO - 14, 13)
