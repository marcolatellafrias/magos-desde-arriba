class_name PanelRed
extends PanelContainer
## Arriba a la derecha: abrir una partida, o entrar a la de un amigo con su código. F1 lo esconde.

var _estado := Label.new()
var _codigo := Label.new()
var _copiar := Button.new()
var _abrir := Button.new()
var _entrada := LineEdit.new()
var _unirse := Button.new()
var _fila := HBoxContainer.new()
var _fuego := Button.new()
var _salir := Button.new()
var _nota := Label.new()


func _ready() -> void:
	var f := StyleBoxFlat.new()
	f.bg_color = Color(0.07, 0.07, 0.12, 0.9)
	f.border_color = Color(0.75, 0.6, 0.3, 0.8)
	f.set_border_width_all(2)
	f.set_content_margin_all(14)
	add_theme_stylebox_override("panel", f)
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_left = -16
	offset_right = -16
	offset_top = 16
	custom_minimum_size.x = 270
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	_codigo.add_theme_font_size_override("font_size", 40)
	_codigo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_codigo.modulate = Color(1, 0.85, 0.35)
	_entrada.placeholder_text = "Código de tu amigo"
	_entrada.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entrada.text_submitted.connect(func(t: String) -> void: _entrar(t))
	_fila.add_child(_entrada)
	_fila.add_child(_unirse)
	_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nota.add_theme_font_size_override("font_size", 13)
	_nota.modulate.a = 0.7
	for b: Array in [[_copiar, "Copiar código"], [_abrir, "Abrir partida"], [_unirse, "Unirse"], [_fuego, ""], [_salir, "Salir de la partida"]]:
		b[0].text = b[1]
		b[0].focus_mode = Control.FOCUS_NONE  # que Q W E R no los toquen
	_copiar.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(Red.codigo)
		_copiar.text = "Copiado")
	_abrir.pressed.connect(func() -> void: Red.abrir())
	_unirse.pressed.connect(func() -> void: _entrar(_entrada.text))
	_fuego.pressed.connect(func() -> void:
		Red.fuego_amigo = not Red.fuego_amigo
		_mostrar())
	_salir.pressed.connect(func() -> void: Red.salir())
	for n: Control in [_estado, _codigo, _copiar, _abrir, _fila, _fuego, _salir, _nota]:
		v.add_child(n)
	Red.cambio.connect(_mostrar)
	_mostrar()


func _entrar(codigo: String) -> void:
	_entrada.release_focus()
	Red.unirse(codigo)


func _mostrar() -> void:
	_estado.text = Red.estado
	var hay := Red.activa and Red.abierta and Red.codigo != ""
	_codigo.visible = hay
	_codigo.text = Red.codigo
	_copiar.visible = hay
	_copiar.text = "Copiar código"
	_abrir.visible = not Red.activa
	_fila.visible = not Red.activa
	_salir.visible = Red.activa
	_fuego.visible = Red.activa and Red.abierta
	_fuego.text = "Fuego amigo: " + ("sí" if Red.fuego_amigo else "no")
	_nota.text = Red.nota_steam + ("\n" if Red.nota_steam != "" else "") + "F1: esconder esto"
	# Se achica a lo que tiene adentro, pegado a la derecha.
	offset_left = -16
	offset_right = -16
	offset_bottom = offset_top
