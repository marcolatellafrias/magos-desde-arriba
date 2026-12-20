class_name PanelTaller
extends Control
## La ventana del caldero y del yunque: la lista de lo que se puede hacer, y el minijuego. El aro
## que se cierra es el de los hechizos; en el medio está el ingrediente que toca.

const ANCHO := 640.0
const ALTO := 440.0
const FILA := 56.0
const LISTA := 300.0
const RADIO := 62.0
const PASO := 74.0  # cuánto se achica el aro por pulso
const DORADO := Color(1, 0.85, 0.5)
const COLORES := [Color(1, 0.35, 0.3), Color(0.55, 0.85, 1.0), Color(1, 0.9, 0.4)]  # mal, bien, perfecto

var estacion: Estacion
var faena: Faena
var _receta := {}
var _elegida := 0
var _golpe := 0.0
var _ultima := 0
var _aviso := ""
var _color_aviso := Color.WHITE
var _fuente := ThemeDB.fallback_font


func _ready() -> void:
	custom_minimum_size = Vector2(ANCHO, ALTO)
	size = custom_minimum_size
	hide()


func abrir(e: Estacion) -> void:
	estacion = e
	faena = null
	_elegida = 0
	for i in _recetas().size():
		if _se_puede(_recetas()[i]):
			_elegida = i
			break
	_aviso = ""
	show()


func cerrar() -> void:
	if faena != null:
		Juego.actual.hud.decir("Lo dejaste por la mitad", Color(1, 0.7, 0.4))
	faena = null
	hide()


func _recetas() -> Array:
	return Items.RECETAS[estacion.cual]


func _al_maximo(r: Dictionary) -> bool:
	return r.sale == "mejora" and Mochila.puesto.baston.get("m", 0) >= Items.MEJORA_MAXIMA


func _se_puede(r: Dictionary) -> bool:
	return Mochila.alcanza(r.lleva) and not _al_maximo(r)


func _nombre(r: Dictionary) -> String:
	return "Mejorar el bastón puesto" if r.sale == "mejora" else Items.TIPOS[r.sale].nombre


func empezar() -> void:
	if faena != null or not _se_puede(_recetas()[_elegida]):
		return
	_receta = _recetas()[_elegida]
	faena = Faena.new(estacion.cual, _receta.lleva)
	_aviso = ""
	faena.nota.connect(_al_tocar)
	faena.termino.connect(_al_terminar)
	faena.pulso.connect(func(fuerte: bool) -> void: Juego.actual.sonidos.tocar("latido", 1.0 if fuerte else 1.4, -3.0 if fuerte else -13.0))


func _al_tocar(calidad: int, cual: int) -> void:
	_golpe = 1.0
	_ultima = calidad
	var lugar: int = faena.notas[cual].cual
	estacion.latir(calidad, Items.TIPOS[faena.ingredientes[lugar]].get("color", Color.WHITE))
	var s := Juego.actual.sonidos
	if calidad == Conjuro.MAL:
		s.tocar("puf", 1.2, -8.0)
		return
	s.tocar("nota", [1.0, 1.2, 1.335, 1.5, 1.8, 2.0][lugar % 6], -5.0)
	if calidad == Conjuro.PERFECTO:
		s.tocar("perfecto", 1.2, -9.0)


func _al_terminar(calidad: int) -> void:
	faena = null
	if not Mochila.gastar(_receta.lleva):
		return
	var j := Juego.actual
	if calidad == 0:
		hide()
		# Al caldero lo arruina el tiempo: te deja bebé. Al yunque, el fuego.
		var con := Poderes.TIEMPO if estacion.cual == "caldero" else Poderes.FUEGO
		j.mago.conjuro.cortar()
		j.mago._al_pifiar([con, con, con], "Salió mal")
		return
	_color_aviso = [Color.WHITE, COLORES[1], COLORES[2]][calidad - 1]
	j.sonidos.tocar("perfecto", [0.8, 1.0, 1.35][calidad - 1], -2.0)
	if _receta.sale == "mejora":
		var b: Dictionary = Mochila.puesto.baston
		b["m"] = mini(Items.MEJORA_MAXIMA, b.get("m", 0) + calidad)
		_aviso = "Tu bastón quedó en +%d" % b.m
		return
	var item := Items.nuevo(_receta.sale)
	if Items.de(item).clase == Items.POCION:
		item["q"] = calidad
	elif Items.de(item).clase == Items.BASTON and calidad > 1:
		item["m"] = calidad - 1
	_aviso = "Salió: " + Items.nombre(item)
	if not Mochila.agregar(item):
		j.tirar_item(item)
		_aviso = "No te entró: quedó en el piso"


# --- Teclas y mouse ----------------------------------------------------------

func tecla(apretada: bool) -> void:
	if faena != null:
		if apretada:
			faena.apretar()
		else:
			faena.soltar()
	elif apretada:
		empezar()


func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	if faena != null:
		tecla(e.pressed)
	elif e.pressed:
		for i in _recetas().size():
			if _fila(i).has_point(e.position):
				_elegida = i
				_aviso = ""
				return
		if _boton().has_point(e.position):
			empezar()


func _fila(i: int) -> Rect2:
	return Rect2(16, 52 + i * (FILA + 4), LISTA, FILA)


func _boton() -> Rect2:
	return Rect2(LISTA + 70, ALTO - 78, 220, 46)


func _process(delta: float) -> void:
	if not visible:
		return
	var m := Juego.actual.mago
	if m.muerto or m.caido > 0.0 or m.global_position.distance_to(estacion.global_position) > estacion.alcance + 1.2:
		cerrar()
		return
	var pantalla := get_viewport_rect().size
	var desde := PanelMochila.ANCHO + 22.0 if Juego.actual.mochila.visible else 0.0
	position = Vector2(clampf((pantalla.x - ANCHO) / 2.0, desde, pantalla.x - ANCHO - 8.0), (pantalla.y - ALTO) / 2.0 - 46.0)
	_golpe = maxf(0.0, _golpe - delta * 4.0)
	if faena != null:
		faena.avanzar(delta)
	queue_redraw()


# --- Dibujar -----------------------------------------------------------------

func _draw() -> void:
	if estacion == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.07, 0.12, 0.95))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.6, 0.3, 0.8), false, 2.0)
	_texto(Vector2(18, 34), "Caldero" if estacion.cual == "caldero" else "Herrería", 22, DORADO)
	_texto(Vector2(ANCHO - 92, 26), "Esc: cerrar", 12, Color(1, 1, 1, 0.55))
	if faena != null:
		_jugar()
		return
	for i in _recetas().size():
		_una(i)
	_detalle()


func _una(i: int) -> void:
	var r := _fila(i)
	var receta: Dictionary = _recetas()[i]
	var puedo := _se_puede(receta)
	draw_rect(r, Color(0.2, 0.16, 0.1) if i == _elegida else Color(0.1, 0.1, 0.14))
	draw_rect(r, DORADO if i == _elegida else Color(0.3, 0.28, 0.3), false, 2.0)
	var tipo: String = Mochila.puesto.baston.t if receta.sale == "mejora" else receta.sale
	_foto(tipo, Rect2(r.position + Vector2(5, 4), Vector2(48, 48)), 1.0 if puedo else 0.35)
	_texto(r.position + Vector2(60, 25), _nombre(receta), 16, Color.WHITE if puedo else Color(1, 1, 1, 0.45))
	var como := "listo para hacer" if puedo else ("ya está al máximo" if _al_maximo(receta) else "te faltan cosas")
	_texto(r.position + Vector2(60, 44), como, 12, Color(0.6, 1, 0.5, 0.9) if puedo else Color(1, 1, 1, 0.35))


func _detalle() -> void:
	var receta: Dictionary = _recetas()[_elegida]
	var x := LISTA + 40.0
	var ancho := ANCHO - x - 20.0
	if _aviso != "":
		_medio(Vector2(x + ancho / 2.0, 48), _aviso, 16, _color_aviso)
	_medio(Vector2(x + ancho / 2.0, 78), _nombre(receta), 18, DORADO)
	var dice := "Más uno, dos o tres, según cómo salga. Cada punto pega un 8% más." if receta.sale == "mejora" else Items.que_hace(Items.nuevo(receta.sale, 1, 2))
	draw_multiline_string(_fuente, Vector2(x, 98), dice, HORIZONTAL_ALIGNMENT_CENTER, ancho, 13, 2, Color(1, 1, 1, 0.8))
	var y := 142.0
	for tipo: String in receta.lleva:
		var tengo := Mochila.cuantos(tipo)
		var falta: bool = tengo < receta.lleva[tipo]
		_foto(tipo, Rect2(x, y, 42, 42), 1.0)
		_texto(Vector2(x + 50, y + 18), Items.TIPOS[tipo].nombre, 14, Color.WHITE)
		_texto(Vector2(x + 50, y + 36), "tenés %d de %d" % [tengo, receta.lleva[tipo]], 13, Color(1, 0.45, 0.4) if falta else Color(0.6, 1, 0.5))
		PanelMochila.figura(self, Vector2(x + 200, y + 30), Items.TIPOS[tipo].ritmo)
		y += 50.0
	var b := _boton()
	var puedo := _se_puede(receta)
	draw_rect(b, Color(0.25, 0.2, 0.1) if puedo else Color(0.1, 0.1, 0.13))
	draw_rect(b, DORADO if puedo else Color(0.3, 0.3, 0.33), false, 2.0)
	_medio(b.get_center() + Vector2(0, 6), "Empezar (espacio)" if puedo else "No se puede", 17, Color.WHITE if puedo else Color(1, 1, 1, 0.4))
	_medio(Vector2(b.get_center().x, ALTO - 14), "Se toca con espacio o clic", 12, Color(1, 1, 1, 0.55))


## El minijuego: la zona quieta, los aros que entran, y abajo la partitura entera.
func _jugar() -> void:
	var c := Vector2(ANCHO / 2.0, 205)
	var ahora := faena.ahora()
	var i := mini(faena.va, faena.notas.size() - 1)
	var n: Dictionary = faena.notas[i]
	var tipo := faena.ingredientes[n.cual]
	var color: Color = Items.TIPOS[tipo].color
	color = DORADO if color.s < 0.25 else color.lightened(0.25)  # los grises no se separan del aro
	var cerca: bool = faena.va < faena.notas.size() and absf(n.t - ahora) <= Conjuro.MARGEN_BIEN
	draw_arc(c, RADIO, 0, TAU, 64, Color(color.darkened(0.3), 0.75 if cerca else 0.4), Conjuro.MARGEN_BIEN * PASO * 2.0, true)
	draw_arc(c, RADIO, 0, TAU, 64, Color(color.lightened(0.5), 0.95 if cerca else 0.5), Conjuro.MARGEN_PERFECTO * PASO * 2.0, true)
	if _golpe > 0.0:
		draw_arc(c, RADIO + (1.0 - _golpe) * 40.0, 0, TAU, 64, Color(COLORES[_ultima], _golpe), 10.0 * _golpe + 2.0, true)
	_foto(tipo, Rect2(c - Vector2.ONE * 36, Vector2.ONE * 72), 1.0)
	# Como mucho dos aros a la vez, con borde oscuro para que se separen del fondo.
	for k in range(mini(i + 1, faena.notas.size() - 1), i - 1, -1):
		var m: Dictionary = faena.notas[k]
		var f: float = m.t - ahora
		if m.fue != -1 or f > 2.4 or f < -Conjuro.MARGEN_BIEN:
			continue
		var r := RADIO + f * PASO
		var ve := clampf((2.4 - f) * 1.5, 0.0, 1.0) * (1.0 if k == i else 0.5)
		if m.que == Conjuro.SOLTAR:  # la cola de lo que se mantiene
			var desde := RADIO + maxf(-Conjuro.MARGEN_BIEN, faena.notas[k - 1].t - ahora) * PASO
			if r > desde:
				draw_arc(c, (r + desde) / 2.0, 0, TAU, 64, Color(color, 0.35 * ve), r - desde, true)
		draw_arc(c, r, 0, TAU, 64, Color(0, 0, 0, 0.7 * ve), 11.0, true)
		draw_arc(c, r, 0, TAU, 64, Color(1, 1, 1, ve) if m.que == Conjuro.TOCAR else Color(0.6, 1.0, 0.75, ve), 6.0, true)
	var que := ""
	if faena.va < faena.notas.size():
		if n.que == Conjuro.SOLTAR:
			que = "¡Soltá!" if cerca else "Mantené…"
		else:
			que = "¡Ya!" if cerca else "Esperá a que el aro entre"
	if _golpe > 0.4:
		que = ["¡Uy!", "Bien", "¡Perfecto!"][_ultima]
	_medio(Vector2(c.x, 345), que, 18, COLORES[_ultima] if _golpe > 0.4 else Color.WHITE)
	_medio(Vector2(c.x, 34), _nombre(_receta), 18, DORADO)
	_partitura()


func _partitura() -> void:
	var largo: float = faena.notas[-1].t - Faena.ENTRADA
	var paso := minf(34.0, (ANCHO - 80.0) / maxf(1.0, largo))
	var x0 := ANCHO / 2.0 - largo * paso / 2.0
	var y := 382.0
	var visto := -1
	for k in faena.notas.size():
		var n: Dictionary = faena.notas[k]
		var x: float = x0 + (n.t - Faena.ENTRADA) * paso
		var color: Color = Color(1, 1, 1, 0.35) if n.fue == -1 else COLORES[n.fue]
		if n.cual != visto:
			visto = n.cual
			_foto(faena.ingredientes[n.cual], Rect2(x - 12, y + 12, 24, 24), 0.9)
		if n.que == Conjuro.SOLTAR:
			draw_line(Vector2(x0 + (faena.notas[k - 1].t - Faena.ENTRADA) * paso, y), Vector2(x, y), color, 6.0)
		else:
			draw_circle(Vector2(x, y), 6.0, color)
	var va := x0 + (faena.ahora() - Faena.ENTRADA) * paso
	if va > x0 - 20.0:
		draw_line(Vector2(va, y - 14), Vector2(va, y + 10), DORADO, 2.0)


func _foto(tipo: String, r: Rect2, alfa: float) -> void:
	var tam := Vector2(Items.tamano(tipo))
	var k := minf(r.size.x / tam.x, r.size.y / tam.y)
	draw_texture_rect(Juego.actual.mochila.iconos.foto(tipo), Rect2(r.get_center() - tam * k / 2.0, tam * k), false, Color(1, 1, 1, alfa))


func _texto(donde: Vector2, texto: String, tam: int, color: Color) -> void:
	draw_string_outline(_fuente, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0, 0, 0, color.a * 0.8))
	draw_string(_fuente, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


func _medio(donde: Vector2, texto: String, tam: int, color: Color) -> void:
	_texto(donde - Vector2(_fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x / 2.0, 0), texto, tam, color)
