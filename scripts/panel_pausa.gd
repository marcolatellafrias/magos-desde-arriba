class_name PanelPausa
extends ColorRect
## El menú de Escape: la partida con amigos y las opciones. Jugando solo frena el juego; con amigos el juego sigue.

var _nota := Label.new()
var _completa := CheckButton.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = Color(0, 0, 0.03, 0.6)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var caja := PanelContainer.new()
	var f := StyleBoxFlat.new()
	f.bg_color = Color(0.07, 0.07, 0.12, 0.97)
	f.set_content_margin_all(26)
	caja.add_theme_stylebox_override("panel", f)
	centro.add_child(caja)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	caja.add_child(v)
	_boton(v, "Seguir (Esc)", cerrar)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 44)
	v.add_child(fila)
	var amigos := _columna(fila, 290)
	_titulo(amigos, "Jugar con amigos")
	amigos.add_child(PanelRed.new())
	var opciones := _columna(fila, 440)
	_titulo(opciones, "Sonido")
	_barra(opciones, "General", "general", "nota")
	_barra(opciones, "Ritmo", "ritmo", "nota")
	_barra(opciones, "Hechizos y golpes", "hechizos", "explosion")
	_titulo(opciones, "Pantalla")
	_barra(opciones, "Temblor de la cámara", "temblor", "")
	_completa.text = "Pantalla completa"
	_completa.focus_mode = Control.FOCUS_NONE
	_completa.button_pressed = Opciones.completa
	_completa.toggled.connect(func(si: bool) -> void:
		Opciones.completa = si
		Opciones.poner_pantalla()
		Opciones.guardar())
	opciones.add_child(_completa)
	_boton(v, "Salir del juego", func() -> void:
		Red.salir()
		get_tree().quit())
	_nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nota.add_theme_font_size_override("font_size", 14)
	_nota.modulate.a = 0.7
	v.add_child(_nota)
	Red.cambio.connect(_frenar)
	hide()
	get_tree().paused = false  # la arena se rearma al salir de una partida desde acá


func abrir() -> void:
	show()
	_frenar()


func cerrar() -> void:
	hide()
	_frenar()
	Juego.actual.soltar_lo_que_no_aprieta()


func _frenar() -> void:
	get_tree().paused = visible and not Red.activa
	_nota.text = "Con amigos el juego no se frena." if Red.activa else "El juego está en pausa."


func _unhandled_input(evento: InputEvent) -> void:
	if not (evento is InputEventKey and evento.pressed and not evento.echo and evento.physical_keycode == KEY_ESCAPE):
		return
	get_viewport().set_input_as_handled()
	if visible:
		cerrar()
	elif Juego.actual.taller.visible:
		Juego.actual.taller.cerrar()
	elif Juego.actual.mochila.visible:
		Juego.actual.mochila.hide()  # y con ella, lo que esté abierto al lado
	elif Juego.actual.inventario.visible:
		Juego.actual.inventario.hide()
	else:
		abrir()


func _columna(donde: Control, ancho: float) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.custom_minimum_size.x = ancho
	c.add_theme_constant_override("separation", 12)
	donde.add_child(c)
	return c


func _titulo(donde: Control, texto: String) -> void:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", 20)
	l.modulate = Color(1, 0.85, 0.5)
	donde.add_child(l)


func _boton(donde: Control, texto: String, que: Callable) -> void:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 42
	b.pressed.connect(que)
	donde.add_child(b)


## Una barra de 0 a 100 para una de las Opciones. Al soltarla se guarda y suena una muestra.
func _barra(donde: Control, texto: String, cual: String, muestra: String) -> void:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	donde.add_child(fila)
	var l := Label.new()
	l.text = texto
	l.custom_minimum_size.x = 190
	fila.add_child(l)
	var b := HSlider.new()
	b.name = cual
	b.focus_mode = Control.FOCUS_NONE
	b.step = 5
	b.value = _leer(cual) * 100.0
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(b)
	var n := Label.new()
	n.text = "%d%%" % b.value
	n.custom_minimum_size.x = 52
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fila.add_child(n)
	b.value_changed.connect(func(x: float) -> void:
		n.text = "%d%%" % x
		_poner(cual, x / 100.0)
		Opciones.poner_sonido())
	b.drag_ended.connect(func(_cambio: bool) -> void:
		Opciones.guardar()
		if muestra != "":
			Juego.actual.sonidos.tocar(muestra, 1.0, -4.0))


func _leer(cual: String) -> float:
	match cual:
		"general": return Opciones.general
		"ritmo": return Opciones.ritmo
		"hechizos": return Opciones.hechizos
	return Opciones.temblor


func _poner(cual: String, cuanto: float) -> void:
	match cual:
		"general": Opciones.general = cuanto
		"ritmo": Opciones.ritmo = cuanto
		"hechizos": Opciones.hechizos = cuanto
		"temblor": Opciones.temblor = cuanto
