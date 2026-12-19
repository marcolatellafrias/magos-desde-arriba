class_name PanelVarita
extends PanelContainer
## La varita: los lugares (Q, W, E) y los elementos para ponerles, los ataques arriba y las ayudas
## abajo. Los que tiene otro jugador no se pueden elegir. Se abre y se cierra con Tab.

const ANCHO := 228.0
const ALTO := 100.0

var _lugar := 0  # cuál se está eligiendo
var _lugares: Array[Button] = []
var _cartas: Array[Button] = []


func _ready() -> void:
	add_theme_stylebox_override("panel", _caja(Color(0.07, 0.07, 0.12, 0.95), Color(0.75, 0.6, 0.3, 0.8), 18))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	var titulo := Label.new()
	titulo.text = "Tu varita: arriba los ataques, abajo las ayudas"
	titulo.add_theme_font_size_override("font_size", 24)
	v.add_child(titulo)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	v.add_child(fila)
	for i in 3:
		var b := Button.new()
		b.custom_minimum_size = Vector2(200, 48)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func() -> void:
			_lugar = i
			_mostrar())
		fila.add_child(b)
		_lugares.append(b)
	var grilla := GridContainer.new()
	grilla.columns = 5
	grilla.add_theme_constant_override("h_separation", 10)
	grilla.add_theme_constant_override("v_separation", 10)
	v.add_child(grilla)
	for p in Poderes.CANTIDAD:
		var b := Button.new()
		b.custom_minimum_size = Vector2(ANCHO, ALTO)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_poner.bind(p))
		b.draw.connect(_dibujar.bind(b, p))
		grilla.add_child(b)
		_cartas.append(b)
	var abajo := HBoxContainer.new()
	v.add_child(abajo)
	var nota := Label.new()
	nota.text = "Los ataques se mezclan entre ellos. Las ayudas, no: encadená la misma para que crezca."
	nota.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nota.modulate.a = 0.75
	abajo.add_child(nota)
	var listo := Button.new()
	listo.text = "Listo (Tab)"
	listo.custom_minimum_size = Vector2(150, 42)
	listo.focus_mode = Control.FOCUS_NONE
	listo.pressed.connect(hide)
	abajo.add_child(listo)
	Red.cambio.connect(_mostrar)
	_mostrar()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH


func _caja(fondo: Color, borde: Color, margen := 8) -> StyleBoxFlat:
	var f := StyleBoxFlat.new()
	f.bg_color = fondo
	f.border_color = borde
	f.set_border_width_all(2)
	f.set_content_margin_all(margen)
	return f


## Si ya estaba en otro lugar, se cambian.
func _poner(p: int) -> void:
	if Juego.actual.mago.conjuro.activo() or Red.duenio(p) != 0:
		return
	var v := Mago.varita.duplicate()
	var donde := v.find(p)
	if donde != -1:
		v[donde] = v[_lugar]
	v[_lugar] = p
	_lugar = (_lugar + 1) % v.size()
	Red.elegir(v)


func _mostrar() -> void:
	_lugar = mini(_lugar, Mago.varita.size() - 1)
	for i in 3:
		_lugares[i].visible = i < Mago.varita.size()
		if not _lugares[i].visible:
			continue
		var color: Color = Poderes.COLORES[Mago.varita[i]]
		_lugares[i].text = "%s   %s" % [Poderes.LETRAS[i], Poderes.NOMBRES[Mago.varita[i]]]
		for estado: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			_lugares[i].add_theme_color_override(estado, color)
		for estado: String in ["normal", "hover", "pressed"]:
			_lugares[i].add_theme_stylebox_override(estado, _caja(color.darkened(0.75), Color.WHITE if i == _lugar else color.darkened(0.3)))
	for p in Poderes.CANTIDAD:
		var color: Color = Poderes.COLORES[p]
		var puesto := p in Mago.varita
		_cartas[p].disabled = Red.duenio(p) != 0
		_cartas[p].add_theme_stylebox_override("disabled", _caja(Color(0.06, 0.06, 0.08), Color(0.2, 0.2, 0.24)))
		_cartas[p].add_theme_stylebox_override("normal", _caja(color.darkened(0.7 if puesto else 0.88), color if puesto else color.darkened(0.5)))
		_cartas[p].add_theme_stylebox_override("hover", _caja(color.darkened(0.65), color))
		_cartas[p].add_theme_stylebox_override("pressed", _caja(color.darkened(0.5), Color.WHITE))
		_cartas[p].queue_redraw()


func _dibujar(b: Button, p: int) -> void:
	var f := ThemeDB.fallback_font
	var hud := Juego.actual.hud
	b.draw_string(f, Vector2(12, 28), Poderes.NOMBRES[p], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Poderes.COLORES[p] if not b.disabled else Color(0.4, 0.4, 0.45))
	if b.disabled:
		b.draw_string(f, Vector2(12, 56), "La tiene " + str(Red.jugadores[Red.duenio(p)].nombre), HORIZONTAL_ALIGNMENT_LEFT, ANCHO - 20, 14, Color(1, 1, 1, 0.6))
		return
	var ayuda := Poderes.es_ayuda(p)
	b.draw_string(f, Vector2(12, 56), ("" if ayuda else "Primero: ") + Poderes.SOLO[p], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	b.draw_string(f, Vector2(12, 80), ("Encadenar: " if ayuda else "Después: ") + Poderes.SUMADO[p], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.8))
	hud.figura(b, Vector2(ANCHO - 14, 4), p, -1)
