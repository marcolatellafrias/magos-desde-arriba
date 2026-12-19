class_name Hud
extends Control
## Abajo, los poderes con su tecla y su figura rítmica, y la cadena que vas armando. El ritmo no
## está acá: lo dibuja Circulo, en el piso.

const ROJO := Color(1, 0.35, 0.3)
const AMARILLO := Color(1, 0.85, 0.35)

var ayuda := true
var _textos: Array[Dictionary] = []
var _numeros: Array[Dictionary] = []
var _golpe_tecla: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _cierre := 0.0  # destello de la última cadena que se cerró
var _fogonazo := Color(0, 0, 0, 0)
var _fuente: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fuente = ThemeDB.fallback_font
	var c := Juego.actual.mago.conjuro
	c.cerrada.connect(func(_p: int, _calidad: int) -> void: _cierre = 1.0)
	c.nota.connect(func(p: int, _calidad: int, _i: int) -> void: _golpe_tecla[p] = 1.0)


func decir(texto: String, color: Color, fuerza := 1) -> void:
	_textos.append({"texto": texto, "color": color, "t": 0.0, "tam": 20 + fuerza * 5})
	if _textos.size() > 4:
		_textos.pop_front()


func numero(donde: Vector3, n: int) -> void:
	_numeros.append({"donde": donde + Vector3(randf_range(-0.4, 0.4), 0, 0), "n": n, "t": 0.0})


func fogonazo(color: Color, cuanto: float) -> void:
	_fogonazo = Color(color, minf(0.5, cuanto))


func _process(delta: float) -> void:
	for lista in [_textos, _numeros]:
		for d in lista:
			d.t += delta
	_textos = _textos.filter(func(d: Dictionary) -> bool: return d.t < 1.3)
	_numeros = _numeros.filter(func(d: Dictionary) -> bool: return d.t < 0.9)
	for i in 5:
		_golpe_tecla[i] = maxf(0.0, _golpe_tecla[i] - delta * 5.0)
	_cierre = maxf(0.0, _cierre - delta * 3.0)
	_fogonazo.a = maxf(0.0, _fogonazo.a - delta * 1.6)
	queue_redraw()


func _draw() -> void:
	var j := Juego.actual
	if _fogonazo.a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), _fogonazo)
	var centro := j.camara.unproject_position(j.mago.global_position + Vector3.UP * 0.9)
	_poderes(j.mago.conjuro)
	for m: Mago in j.magos.values():
		if m.muerto:
			continue
		var alto := j.camara.unproject_position(m.global_position + Vector3.UP * (2.7 + m.altura))
		if not m.es_mio:
			_centrado(alto, m.nombre, 15, Color(1, 1, 1, 0.8))
		if m.vida < Mago.VIDA_MAX:  # sólo si está lastimado
			var queda := maxf(0.0, m.vida / Mago.VIDA_MAX)
			draw_rect(Rect2(alto + Vector2(-27, 5), Vector2(54, 7)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(alto + Vector2(-26, 6), Vector2(52 * queda, 5)), Color(0.85, 0.15, 0.12).lerp(Color(0.45, 0.85, 0.4), queda))
	if j.magos.size() > 1:
		var tabla := PackedStringArray()
		for m: Mago in j.magos.values():
			tabla.append("%s  %d" % [m.nombre, j.bajas.get(m.quien, 0)])
		_centrado(Vector2(size.x / 2.0, 34), "     ".join(tabla), 20, Color(1, 1, 1, 0.85))
	for d in _numeros:
		var p := j.camara.unproject_position(d.donde + Vector3.UP * d.t * 1.5)
		_centrado(p, str(d.n), 16 + mini(26, int(d.n / 5.0)), Color(1, 0.95, 0.6, 1.0 - d.t))
	for i in _textos.size():
		var d := _textos[i]
		var salto: float = 1.0 + maxf(0.0, 0.15 - d.t) * 3.0
		var y: float = centro.y - 130 - d.t * 25 - (_textos.size() - 1 - i) * 30
		_centrado(Vector2(centro.x, y), d.texto, int(d.tam * salto), Color(d.color, clampf((1.3 - d.t) * 3.0, 0, 1)))
	if ayuda:
		var lineas := ["Clic derecho: caminar", "Q W E R F: tocar un poder. Cada uno tiene su ritmo: ● tocar, ▬ mantener y soltar",
			"Apretá cuando la línea entra en la franja de runas; si trae cola, mantené y soltá al final",
			"Clic izquierdo: lanzar al cursor (a ritmo pega más)", "Cada poder es una cadena: cerrala antes de lanzar, o sale a medias",
			"El primero dice cómo sale el hechizo; los otros se le suman",
			"Telequinesis: dejá apretado el clic, revoleá y soltá", "L: hasta 3 cadenas o sin límite   ·   T: con o sin círculo   ·   H: esconder esto"]
		for i in lineas.size():
			_texto(Vector2(18, 30 + i * 21), lineas[i], 15, Color(1, 1, 1, 0.75))


func _poderes(c: Conjuro) -> void:
	var ancho := 148.0
	var x0 := size.x / 2.0 - ancho * 2.5
	var y := size.y - 92.0
	for p in Poderes.CANTIDAD:
		var g := _golpe_tecla[p]
		var color: Color = Poderes.COLORES[p]
		var caja := Rect2(x0 + p * ancho + 4, y - g * 12, ancho - 8, 78).grow(g * 5)
		draw_rect(caja, Color(0.07, 0.07, 0.12, 0.85).lerp(color, g * 0.8))
		draw_rect(caja, Color(color, 0.8), false, 2.0)
		_texto(caja.position + Vector2(10, 30), Poderes.LETRAS[p], 26, color.lerp(Color.WHITE, g))
		_texto(caja.position + Vector2(38, 25), Poderes.NOMBRES[p], 15, Color.WHITE)
		# Con la cadena abierta, lo que muestra es lo que suma.
		_figura(caja.position + Vector2(ancho - 22, 22), p, c.indice if c.figura == p else -1)
		var detalle: String = Poderes.SOLO[p] if c.cadena.is_empty() else Poderes.SUMADO[p]
		_texto(caja.position + Vector2(10, 58), detalle, 12, Color(1, 1, 1, 0.75))

	_cadenas(c, Vector2(size.x / 2.0, y - 44))
	if c.racha > 0:
		_texto(Vector2(x0 + ancho * 5 + 14, y + 44), "racha x%d" % c.racha, 20, AMARILLO)


## Las cadenas que vas armando. Los eslabones de un mismo poder van unidos por una barra; cuando
## están todos, la cadena se cierra: un marco la abraza y se engancha con la siguiente.
func _cadenas(c: Conjuro, medio: Vector2) -> void:
	var grupos := []  # [poder, eslabones hechos, calidad]
	for i in c.cadena.size():
		grupos.append([c.cadena[i], Conjuro.FIGURAS[c.cadena[i]].size() + 1, c.calidades[i]])
	if c.figura != -1:
		grupos.append([c.figura, c.indice + 1, Conjuro.BIEN])
	if grupos.is_empty():
		return
	const PASO := 34.0
	const ENTRE := 30.0
	var largo := -ENTRE
	for g: Array in grupos:
		largo += Conjuro.FIGURAS[g[0]].size() * PASO + 34.0 + ENTRE
	# Si no entra, se corre: lo último siempre se ve.
	var x := medio.x - minf(largo, size.x - 120.0) / 2.0 - maxf(0.0, largo - (size.x - 120.0)) + 17.0
	for k in grupos.size():
		var g: Array = grupos[k]
		var color: Color = Poderes.COLORES[g[0]]
		var total: int = Conjuro.FIGURAS[g[0]].size() + 1
		var lista: bool = g[1] >= total
		var fin := x + (total - 1) * PASO
		var y := medio.y
		if k > 0:  # el enganche con la anterior
			draw_line(Vector2(x - ENTRE - 14, y), Vector2(x - 20, y), Color(0.85, 0.85, 0.9, 0.9 if lista else 0.35), 5.0)
		if lista:
			var brilla := _cierre if k == grupos.size() - 1 and c.figura == -1 else 0.0
			_marco(x, fin, y, 20.0 + brilla * 6.0, Color(color.lerp(Color.WHITE, 0.15 + brilla * 0.85), 1.0), 3.0)
			if g[2] == Conjuro.PERFECTO:
				_marco(x, fin, y, 25.0, Color(1, 1, 1, 0.8), 1.5)
		for i in total - 1:
			var hecha: bool = i + 1 < g[1]
			draw_line(Vector2(x + i * PASO, y), Vector2(x + (i + 1) * PASO, y), color if hecha else Color(color, 0.3), 9.0 if hecha else 3.0)
		for i in total:
			var p := Vector2(x + i * PASO, y)
			if i < g[1]:
				draw_circle(p, 13.0, color)
			else:  # eslabón que falta
				draw_circle(p, 13.0, Color(0.07, 0.07, 0.12, 0.9))
				draw_arc(p, 12.0, 0, TAU, 28, Color(color, 0.7), 2.0, true)
			_centrado(p + Vector2(0, 6), Poderes.LETRAS[g[0]], 15, Color(1, 1, 1, 1.0 if i < g[1] else 0.45))
		x = fin + 34.0 + ENTRE


## Contorno de píldora alrededor de los eslabones.
func _marco(x0: float, x1: float, y: float, r: float, color: Color, grueso: float) -> void:
	draw_arc(Vector2(x0, y), r, PI / 2, PI * 1.5, 24, color, grueso, true)
	draw_arc(Vector2(x1, y), r, -PI / 2, PI / 2, 24, color, grueso, true)
	if x1 > x0:
		draw_line(Vector2(x0, y - r), Vector2(x1, y - r), color, grueso, true)
		draw_line(Vector2(x0, y + r), Vector2(x1, y + r), color, grueso, true)


## La figura escrita, de derecha a izquierda desde `fin`: punto = tocar, barra = mantener.
func _figura(fin: Vector2, poder: int, va: int) -> void:
	var notas: Array = [[0.0, Conjuro.TOCAR]] + Conjuro.FIGURAS[poder]
	var largo: float = notas[-1][0] * 26.0
	var x0 := fin.x - largo
	var y := fin.y + 18.0
	for i in notas.size():
		var x: float = x0 + notas[i][0] * 26.0
		var color := Color.WHITE if i <= va else Color(1, 1, 1, 0.6)
		if notas[i][1] == Conjuro.SOLTAR:
			draw_line(Vector2(x0 + notas[i - 1][0] * 26.0, y), Vector2(x, y), color, 6.0)
		else:
			draw_circle(Vector2(x, y), 4.5, color)


func _texto(donde: Vector2, texto: String, tam: int, color: Color) -> void:
	draw_string_outline(_fuente, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0, 0, 0, color.a * 0.8))
	draw_string(_fuente, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


func _centrado(donde: Vector2, texto: String, tam: int, color: Color) -> void:
	var w := _fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	_texto(donde - Vector2(w / 2.0, 0), texto, tam, color)
