class_name Hud
extends Control
## Abajo, los poderes con su tecla y su figura rítmica, y la cadena que vas armando. El ritmo no
## está acá: lo dibuja Circulo, en el piso.

const AZUL := Color(0.3, 0.6, 1.0)  # el maná
const VERDE := Color(0.55, 0.9, 0.5)
const ROJO := Color(1, 0.35, 0.3)
const AMARILLO := Color(1, 0.85, 0.35)

var ayuda := false
var _textos: Array[Dictionary] = []
var _movida := ""  # la última perilla que se tocó
var _movio := 0.0
var _seco := 0.0  # recién quiso castear sin maná
var _numeros: Array[Dictionary] = []
var _golpe_tecla: Array[float] = []
var _encandila := 0.0
var _abierta := -1  # el recuadro que está mostrando sus variantes
var _cierre := 0.0  # destello de la última cadena que se cerró
var _fogonazo := Color(0, 0, 0, 0)
var _fuente: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_golpe_tecla.resize(Poderes.CANTIDAD)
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
	for i in Poderes.CANTIDAD:
		_golpe_tecla[i] = maxf(0.0, _golpe_tecla[i] - delta * 5.0)
	_cierre = maxf(0.0, _cierre - delta * 3.0)
	_seco = maxf(0.0, _seco - delta)
	_movio = maxf(0.0, _movio - delta * 1.5)
	_fogonazo.a = maxf(0.0, _fogonazo.a - delta * 1.6)
	queue_redraw()


func _draw() -> void:
	var j := Juego.actual
	# Encandilado: todo blanco, menos las teclas.
	_encandila = lerpf(_encandila, clampf(j.mago.ciego, 0.0, 1.0) * 0.8, 0.12)
	if _encandila > 0.01:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0.98, 0.9, _encandila))
	if _fogonazo.a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), _fogonazo)
	var centro := j.camara.unproject_position(j.mago.global_position + Vector3.UP * 0.9)
	_poderes(j.mago.conjuro)
	_pociones(j)
	if j.apunta_frasco():
		_punteria(j)
	_nombres(j)
	for m: Mago in j.magos.values():
		if m.espera_vida:
			var alli := j.camara.unproject_position(m.global_position + Vector3.UP * 2.2)
			var mio := m == j.mago
			var que: String = {Muertes.DESMEMBRADO: "quedaste en pedazos: hace falta más Vida" if mio else "en pedazos: lanzale mucha Vida",
				Muertes.DESINTEGRADO: "no quedó nada: te tienen que llevar al altar" if mio else "no quedó nada: juntalo y llevalo al altar"}.get(m.nivel, "te tienen que revivir" if mio else "apuntale y lanzá Vida")
			if m.magos_portador() != null:
				que = "lo lleva " + m.magos_portador().nombre
			if m.junta > 0.0 and m.nivel != Muertes.DESINTEGRADO:
				draw_rect(Rect2(alli + Vector2(-41, 27), Vector2(82, 8)), Color(0, 0, 0, 0.6))
				draw_rect(Rect2(alli + Vector2(-40, 28), Vector2(80 * minf(1.0, m.junta / Mago.JUNTA), 6)), Poderes.COLORES[Poderes.VIDA])
			_centrado(alli, "Caíste" if mio else m.nombre + " cayó", 17, Poderes.COLORES[Poderes.VIDA])
			_centrado(alli + Vector2(0, 19), que, 13, Color(1, 1, 1, 0.8))
		if m.muerto:
			continue
		var alto := j.camara.unproject_position(m.global_position + Vector3.UP * (2.7 + m.altura))
		if m != j.mago:
			_centrado(alto, m.nombre, 15, Color(1, 1, 1, 0.8))
		if m.con_tiempo():
			_centrado(alto + Vector2(0, 28), "tiempo lento" + (" %d" % ceili(m.tiempo_extra) if m.es_mio else ""), 14, Poderes.COLORES[Poderes.TIEMPO])
		if m.vida < Mago.VIDA_MAX:  # sólo si está lastimado
			var queda := maxf(0.0, m.vida / Mago.VIDA_MAX)
			draw_rect(Rect2(alto + Vector2(-27, 5), Vector2(54, 7)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(alto + Vector2(-26, 6), Vector2(52 * queda, 5)), Color(0.85, 0.15, 0.12).lerp(Color(0.45, 0.85, 0.4), queda))
	var o := j.oleadas
	if o.activa:
		var que := "empieza en %d" % ceili(o.calma) if Red.manda() and o.calma > 0.0 else "quedan %d" % o.quedan
		_centrado(Vector2(size.x / 2.0, 66), "Ronda %d   ·   %s" % [o.ronda, que], 24, AMARILLO)
	else:
		_centrado(Vector2(size.x / 2.0, 66), "Enter: que vengan", 15, Color(1, 1, 1, 0.5))
	if Red.jugadores.size() > 1:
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
	_perillas(j)
	if ayuda:
		_ayuda()


const PERILLAS := {"C": Color(1.0, 0.6, 0.3), "V": Color(0.45, 0.8, 1.0), "B": Color(0.7, 1.0, 0.45), "T": Color(1.0, 0.85, 0.4), "L": Color(0.45, 0.6, 1.0)}

## Cambió una perilla: su renglón se enciende un momento.
func movio(letra: String) -> void:
	_movida = letra
	_movio = 1.0


## Una tecla dibujada. Devuelve dónde termina.
func _tecla(donde: Vector2, letra: String, color: Color) -> float:
	var w := maxf(22.0, _fuente.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 12.0)
	var r := Rect2(donde, Vector2(w, 21))
	draw_rect(r, Color(0.07, 0.07, 0.12, 0.9))
	draw_rect(r, color, false, 1.5)
	_centrado(r.get_center() + Vector2(0, 5), letra, 13, color.lerp(Color.WHITE, 0.4))
	return r.end.x


## Lo que se cambia con una tecla, y cómo está. Un renglón cada uno, siempre a la vista.
func _perillas(j: Juego) -> void:
	var circulo := j.mago.circulo.visible
	var filas := [["C", "Piso", Circulo.ESTILOS, Opciones.circulo], ["V", "Oído", Sonidos.SENIALES, Opciones.oido], ["B", "Cuerpo", MagoCuerpo.GESTOS, Opciones.gesto],
		["T", "Círculo", [["no"], ["sí"]], int(circulo)], ["L", "Maná", [["normal"], ["infinito"]], int(Mochila.sin_tope)]]
	var y := 14.0
	for f: Array in filas:
		var color: Color = PERILLAS[f[0]]
		var brilla := _movio if f[0] == _movida else 0.0
		draw_rect(Rect2(10, y - 3, 250, 27), Color(0.05, 0.05, 0.09, 0.55).lerp(Color(color, 0.6), brilla * 0.7))
		_tecla(Vector2(14, y), f[0], color)
		_texto(Vector2(46, y + 16), f[1], 14, Color(1, 1, 1, 0.6))
		var apagado: bool = f[0] == "C" and not circulo
		_texto(Vector2(108, y + 16), f[2][f[3]][0], 15, Color(1, 1, 1, 0.35) if apagado else color.lerp(Color.WHITE, 0.35 + 0.65 * brilla))
		# En qué posición está, de cuántas.
		var n: int = f[2].size()
		for i in n:
			draw_circle(Vector2(252 - (n - 1 - i) * 8.0, y + 11), 3.0 if i == f[3] else 1.8, color if i == f[3] else Color(1, 1, 1, 0.3))
		y += 29.0
	_tecla(Vector2(14, y), "H", Color(1, 1, 1, 0.5))
	_texto(Vector2(46, y + 16), "Ayuda", 14, Color(1, 1, 1, 0.5))


## La ayuda de la H: por grupos, cada renglón con su tecla o su dibujo, y pocas palabras.
func _ayuda() -> void:
	var grupos := [
		["Moverse y pelear", VERDE, [["Clic der.", "caminar"], ["Clic izq.", "lanzar; también usar cofres y estaciones"], ["Enter", "empezar o cortar las rondas"], ["Esc", "menú y jugar con amigos"]]],
		["Magia", Color(1.0, 0.6, 0.3), [["Q W E R", "tus elementos"], ["Tab", "cambiar de elementos"], ["Clic ▲", "en un recuadro: elegir su variante"], ["●", "tocar"], ["▬", "mantener, y soltar a tiempo"]]],
		["Cosas", Color(0.9, 0.5, 0.9), [["I", "inventario"], ["1 a 7", "tomar una poción"], ["1 a 7", "manteniendo: apuntar y tirarla"]]],
		["Mezclar", AMARILLO, [["Ataques", "el primero da la forma, el resto la cambia"], ["Ayudas", "no se mezclan: repetila para más"], ["Espíritu", "va primero; sumale ataques"]]],
		["El ritmo", Color(0.45, 0.8, 1.0), [["C", Circulo.ESTILOS[Opciones.circulo][1]], ["V", Sonidos.SENIALES[Opciones.oido][1]], ["B", MagoCuerpo.GESTOS[Opciones.gesto][1]], ["Shift", "con C, V o B: para atrás"]]],
		["Maná", AZUL, [["Gasta", "uno por poder; medio si sale perfecto"], ["Vuelve", "solo, cuando no casteás"], ["Sin maná", "no podés seguir la cadena"]]]]
	const ANCHO := 420.0
	const ALTO := 178.0
	var caja := Rect2(size / 2.0 - Vector2(ANCHO + 14.0, ALTO * 1.5 + 46.0), Vector2(ANCHO * 2.0 + 28.0, ALTO * 3.0 + 30.0))
	caja.position.y = maxf(8.0, caja.position.y)
	draw_rect(caja, Color(0.05, 0.05, 0.09, 0.94))
	draw_rect(caja, Color(1, 1, 1, 0.25), false, 2.0)
	for i in grupos.size():
		var g: Array = grupos[i]
		var color: Color = g[1]
		var aca: Vector2 = caja.position + Vector2(22.0 + (i % 2) * ANCHO, 16.0 + floorf(i / 2.0) * ALTO)
		_texto(aca + Vector2(0, 16), g[0], 18, color)
		draw_line(aca + Vector2(0, 24), aca + Vector2(ANCHO - 30.0, 24), Color(color, 0.4), 1.5)
		for k in g[2].size():
			var y: float = aca.y + 33.0 + k * 27.0
			_tecla(Vector2(aca.x, y), g[2][k][0], color)
			_texto(Vector2(aca.x + 86.0, y + 16), g[2][k][1], 14, Color(1, 1, 1, 0.85))
	_centrado(Vector2(caja.get_center().x, caja.end.y - 9), "H: cerrar", 13, Color(1, 1, 1, 0.5))


## Las que tengo, con su tecla, abajo a la izquierda. Arriba, las que me están haciendo efecto.
func _pociones(j: Juego) -> void:
	var abajo := size.y - 66.0  # en columna, para dejarles lugar a los poderes
	for i in Items.POCIONES.size():
		var g := Mochila.pocion(Items.POCIONES[i])
		if g.is_empty():
			continue
		var r := Rect2(16, abajo, 50, 52)
		draw_rect(r, Color(0.07, 0.07, 0.12, 0.85))
		draw_rect(r, Color(Items.TIPOS[g.item.t].color, 0.7), false, 2.0)
		draw_texture_rect(j.mochila.iconos.foto(g.item.t), r.grow(-5), false)
		_texto(r.position + Vector2(4, 15), str(i + 1), 14, Color.WHITE)
		var n := Mochila.cuantos(g.item.t)
		if n > 1:
			_texto(r.end - Vector2(14, 4), str(n), 13, Color(1, 1, 1, 0.9))
		abajo -= 58.0
	var y := abajo + 44.0
	for e: Array in [[j.mago.prisa, "prisa"], [j.mago.furia, "fuerza"]]:
		if e[0] > 0.0:
			_texto(Vector2(18, y), "%s %d" % [Items.TIPOS[e[1]].nombre.trim_prefix("Poción de "), ceili(e[0])], 15, Items.TIPOS[e[1]].color)
			y -= 20.0


## Por dónde va a volar el frasco, y a quiénes va a mojar.
func _punteria(j: Juego) -> void:
	var g := Mochila.pocion(j.frasco_en_mano)
	var color: Color = Items.TIPOS[g.item.t].color
	var desde := j.mago.mano_alta()
	var hasta := j.mago.hasta_donde(j.cursor())
	var v := Frasco.tiro(desde, hasta)
	var t := Frasco.vuelo(desde, hasta)
	var arco := PackedVector2Array()
	for i in 21:
		var s := t * i / 20.0
		arco.append(j.camara.unproject_position(desde + v * s + Vector3.DOWN * 0.5 * Frasco.GRAVEDAD * s * s))
	draw_polyline(arco, Color(color, 0.8), 2.5, true)
	var borde := PackedVector2Array()
	for i in 33:
		borde.append(j.camara.unproject_position(hasta + Vector3(cos(TAU * i / 32.0), 0, sin(TAU * i / 32.0)) * Frasco.radio(g.item.q)))
	draw_colored_polygon(borde.slice(0, 32), Color(color, 0.16))
	draw_polyline(borde, Color(color, 0.9), 2.5, true)


## Cómo se llama lo que tenés cerca en el piso, y lo que estás por tocar.
func _nombres(j: Juego) -> void:
	for t: Tirado in j.tirados.values():
		if t != j.mirado and t.se_puede() and t.global_position.distance_to(j.mago.global_position) < 5.0:
			_centrado(j.camara.unproject_position(t.global_position + Vector3.UP * 1.1), t.titulo, 13, Color(1, 1, 1, 0.75))
	if is_instance_valid(j.mirado):
		_centrado(j.camara.unproject_position(j.mirado.global_position + Vector3.UP * (1.2 if j.mirado is Tirado else 2.0)), j.mirado.titulo, 17, AMARILLO)


const CARTA := 218.0

## El recuadro de cada tecla.
func _carta(i: int) -> Rect2:
	var total := CARTA * Mago.gemas.size()
	var medio := size.x / 2.0
	if Juego.actual.mochila.visible:  # le deja lugar al inventario
		medio = minf(medio, size.x - PanelMochila.ANCHO - 8.0 - total / 2.0)
	return Rect2(medio - total / 2.0 + i * CARTA + 4, size.y - 92.0, CARTA - 8, 78)


## Los renglones del menú de variantes, de abajo para arriba.
func _opcion(i: int, k: int) -> Rect2:
	var c := _carta(i)
	return Rect2(c.position.x, c.position.y - 8.0 - 34.0 * (k + 1), 600.0 if Poderes.DETALLE.has(Mago.gemas[i]) else 236.0, 34)


## Un clic en la pantalla: abre el menú de un recuadro, o elige. Devuelve si lo usó.
func clic(donde: Vector2) -> bool:
	if _abierta != -1:
		var i := _abierta
		_abierta = -1
		var modos := Poderes.modos(Mago.gemas[i]) if Mago.gemas[i] != -1 else []
		for k in modos.size():
			if _opcion(i, k).has_point(donde):
				Mago.variantes[Mago.gemas[i]] = modos[k]
				_golpe_tecla[Mago.gemas[i]] = 1.0
				Juego.actual.sonidos.tocar("nota", 1.5, -10.0)
				return true
		if _carta(i).has_point(donde):
			return true
	for i in Mago.gemas.size():
		if Mago.gemas[i] != -1 and Poderes.VARIANTES.has(Mago.gemas[i]) and _carta(i).has_point(donde):
			_abierta = i
			return true
	return false


func _menu(c: Conjuro) -> void:
	if _abierta == -1:
		return
	var p: int = Mago.gemas[_abierta]
	if c.activo() or p == -1 or not Poderes.VARIANTES.has(p):
		_abierta = -1
		return
	var modos := Poderes.modos(p)
	var color: Color = Poderes.COLORES[p]
	var raton := get_local_mouse_position()
	for k in modos.size():
		var r := _opcion(_abierta, k)
		var puesta: bool = modos[k] == c.variante(p)
		draw_rect(r, Color(0.07, 0.07, 0.12, 0.95).lerp(color, 0.35 if puesta else 0.15 if r.has_point(raton) else 0.0))
		escribir(self, r.position + Vector2(16, 17), Conjuro.empieza(p, modos[k]), -1, 20.0, 1.0)
		_texto(r.position + Vector2(74, 22), Poderes.dice(p, modos[k]), 15, Color.WHITE if puesta else Color(1, 1, 1, 0.75))
		if Poderes.DETALLE.has(p):
			_texto(r.position + Vector2(218, 22), Poderes.DETALLE[p][modos[k]], 14, Color(1, 1, 1, 0.6))
	draw_rect(_opcion(_abierta, modos.size() - 1).merge(_opcion(_abierta, 0)), Color(color, 0.8), false, 2.0)


func _poderes(c: Conjuro) -> void:
	var ancho := CARTA
	var x0 := _carta(0).position.x - 4.0
	var medio := x0 + ancho * Mago.gemas.size() / 2.0
	var y := size.y - 92.0
	for i in Mago.gemas.size():
		var p: int = Mago.gemas[i]
		if p == -1:
			var vacia := Rect2(x0 + i * ancho + 4, y, ancho - 8, 78)
			draw_rect(vacia, Color(0.07, 0.07, 0.12, 0.5))
			draw_rect(vacia, Color(1, 1, 1, 0.15), false, 2.0)
			_texto(vacia.position + Vector2(12, 33), Poderes.LETRAS[i], 28, Color(1, 1, 1, 0.3))
			_texto(vacia.position + Vector2(46, 30), "vacío (Tab)", 16, Color(1, 1, 1, 0.4))
			continue
		var va := c.figura != -1 or (Poderes.se_mezcla(c.cadena, p) and (c.rayo > 0.0 or not c.completo()))
		var g := _golpe_tecla[p]
		var color: Color = Poderes.COLORES[p] if va else Color(0.35, 0.35, 0.4)
		var caja := Rect2(x0 + i * ancho + 4, y - g * 12, ancho - 8, 78).grow(g * 5)
		draw_rect(caja, Color(0.07, 0.07, 0.12, 0.85).lerp(color, g * 0.8))
		draw_rect(caja, Color(color, 0.8), false, 2.0)
		_texto(caja.position + Vector2(12, 33), Poderes.LETRAS[i], 28, color.lerp(Color.WHITE, g))
		_texto(caja.position + Vector2(46, 30), Poderes.NOMBRES[p], 18, Color.WHITE if va else Color(1, 1, 1, 0.4))
		var toca := c.indice if c.figura == p else -1
		var notas := [[0.0, Conjuro.TOCAR]] + c.notas_de(c.cadena.size(), p)
		if c.cadena.is_empty():
			notas = Conjuro.empieza(p, c.variante(p))
			if Poderes.VARIANTES.has(p):  # flechita: hay más para elegir
				var f := Vector2(caja.end.x - 16, caja.end.y - 14)
				draw_colored_polygon(PackedVector2Array([f + Vector2(-6, 4), f + Vector2(6, 4), f + Vector2(0, -4)]), Color(1, 1, 1, 0.6))
		elif c.rayo > 0.0 and p == c.cadena[0]:
			notas = [[0.0, Conjuro.TOCAR]]
		var largo := 0.0
		for n: Array in notas:
			largo = maxf(largo, n[0])
		escribir(self, caja.position + Vector2(ancho - 24 - largo * 26.0, 24), notas, toca)
		_texto(caja.position + Vector2(12, 62), _que_haria(c, p), 14, Color(1, 1, 1, 0.8))
	_mana(c, Vector2(medio, y - 19))
	if c.rayo > 0.0 and not c.con_frase():
		_prendido(c, Vector2(medio, y - 66))
	elif c.rayo > 0.0:
		_frase(c, Vector2(medio, y - 66))
	else:
		_cadenas(c, Vector2(medio, y - 66))
	_menu(c)
	if c.racha > 0:
		_texto(Vector2(x0 + ancho * Mago.gemas.size() + 14, y + 44), "racha x%d" % c.racha, 20, AMARILLO)


## Quiso castear y no le alcanza.
func sin_mana() -> void:
	if _seco <= 0.0:
		decir("Sin maná", AZUL)
	_seco = 0.5


## El maná: un círculo por punto. Cada eslabón gasta uno; el que se está llenando se ve a medias.
func _mana(c: Conjuro, centro: Vector2) -> void:
	if c.limite == 0:
		return
	const PASO := 24.0
	var n := c.limite
	var borde := Color(1, 1, 1, 0.45).lerp(ROJO, clampf(_seco * 2.0, 0.0, 1.0))
	for i in n:
		var p := centro + Vector2((i - (n - 1) / 2.0) * PASO, 0)
		var lleno := clampf(c.mana - i, 0.0, 1.0)
		draw_circle(p, 9.0, Color(0.05, 0.05, 0.09, 0.85))
		if lleno > 0.999:
			draw_circle(p, 7.0, AZUL)
			draw_circle(p + Vector2(-2, -2.5), 2.0, Color(1, 1, 1, 0.55))
		elif lleno > 0.02:
			draw_circle(p, 7.0 * sqrt(lleno), Color(AZUL, 0.45))
		draw_arc(p, 9.0, 0, TAU, 24, borde, 1.5, true)
	if Mochila.puesto.baston.is_empty():
		_texto(centro + Vector2(n * PASO / 2.0 + 10.0, 5), "sin bastón: más rápido", 14, Color(1, 0.6, 0.35))


## Lo que pasaría si tocás ese elemento ahora.
func _que_haria(c: Conjuro, p: int) -> String:
	var cadena := c.cadena
	if cadena.is_empty():
		return Poderes.dice(p, c.variante(p))
	if c.rayo > 0.0 and p == cadena[0]:
		return "a ritmo: lo calma" if c.modo == Poderes.RAYO_SALVAJE else "a ritmo: más fuerte"
	if not Poderes.se_mezcla(cadena, p):
		return "no se mezcla"
	if c.modo == Poderes.MANTENIDO and p == cadena[0]:
		return "otro latido, cura más"
	if Poderes.es_ayuda(p) or p != cadena[0]:
		return "+ " + (Poderes.AL_ESPIRITU[p] if cadena[0] == Poderes.ESPIRITU and p != cadena[0] else Poderes.SUMADO[p])
	return "más grande" if cadena[-1] == p else "otro golpe"


func _letra(p: int) -> String:
	var i := Mago.gemas.find(p)
	return Poderes.LETRAS[i] if i != -1 else Poderes.NOMBRES[p][0]


## La cadena que vas armando, golpe por golpe. Cada golpe va en su caja, con lo que va a hacer
## escrito arriba. Los eslabones de un elemento van unidos por una barra, y se cierran con un marco.
func _cadenas(c: Conjuro, medio: Vector2) -> void:
	var lista: Array = c.cadena.duplicate()
	if c.figura != -1:
		lista.append(c.figura)
	if lista.is_empty():
		return
	var modo := c.modo
	var fuerza := roundi(c.rayo)
	var golpes := Poderes.golpes(lista, modo)
	const PASO := 26.0
	const ENTRE := 14.0
	const APARTE := 34.0
	var anchos := []
	var largo := -APARTE
	var va := 0
	for g: Array in golpes:
		var w := -ENTRE
		for p: int in g:
			w += _notas(c, va, p) * PASO + 30.0 + ENTRE
			va += 1
		w = maxf(w, _fuente.get_string_size(Poderes.leer(g, modo, fuerza), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x)
		anchos.append(w)
		largo += w + APARTE
	# Si no entra, se corre: lo último siempre se ve.
	var x := medio.x - minf(largo, size.x - 120.0) / 2.0 - maxf(0.0, largo - (size.x - 120.0))
	var y := medio.y
	var k := 0
	for gi in golpes.size():
		var g: Array = golpes[gi]
		var fondo := Rect2(x - 12, y - 46, anchos[gi] + 24, 72)
		var tono: Color = Poderes.COLORES[g[0]]
		draw_rect(fondo, Color(0.05, 0.05, 0.09, 0.78))
		draw_rect(fondo, Color(tono, 0.85 if gi == golpes.size() - 1 else 0.45), false, 2.0)
		_texto(Vector2(x, y - 28), Poderes.leer(g, modo, fuerza), 14, Color(1, 1, 1, 0.95))
		if gi > 0:
			_texto(Vector2(x - 12 - APARTE / 2.0 - 1, y + 5), "›", 22, Color(1, 1, 1, 0.8))
		var cx := x + 15.0
		for p: int in g:
			var color: Color = Poderes.COLORES[p]
			var total: int = _notas(c, k, p) + 1
			var cerrada := k < c.cadena.size()
			var hechas: int = total if cerrada else c.indice + 1
			var fin := cx + (total - 1) * PASO
			if cerrada:
				var brilla := _cierre if k == c.cadena.size() - 1 and c.figura == -1 else 0.0
				_marco(cx, fin, y, 14.5 + brilla * 5.0, Color(color.lerp(Color.WHITE, 0.15 + brilla * 0.85), 1.0), 2.5)
				if c.calidades[k] == Conjuro.PERFECTO:
					_marco(cx, fin, y, 18.0, Color(1, 1, 1, 0.8), 1.5)
			for i in total - 1:
				var hecha: bool = i + 1 < hechas
				draw_line(Vector2(cx + i * PASO, y), Vector2(cx + (i + 1) * PASO, y), color if hecha else Color(color, 0.3), 8.0 if hecha else 3.0)
			for i in total:
				var donde := Vector2(cx + i * PASO, y)
				draw_circle(donde, 10.0, color if i < hechas else Color(0.07, 0.07, 0.12, 0.9))
				if i >= hechas:  # eslabón que falta
					draw_arc(donde, 9.0, 0, TAU, 24, Color(color, 0.7), 2.0, true)
				_centrado(donde + Vector2(0, 5), _letra(p), 13, Color(1, 1, 1, 1.0 if i < hechas else 0.45))
			cx = fin + 30.0 + ENTRE
			k += 1
		x += anchos[gi] + APARTE


## Un rayo o una zona prendidos: cuánta fuerza tienen y, abajo, qué tan cerca están de explotar.
func _prendido(c: Conjuro, medio: Vector2) -> void:
	var color: Color = Poderes.COLORES[c.cadena[0]]
	var fondo := Rect2(medio.x - 150, medio.y - 46, 300, 72)
	draw_rect(fondo, Color(0.05, 0.05, 0.09, 0.78))
	draw_rect(fondo, color.lerp(ROJO, c.calor()), false, 2.0)
	_texto(fondo.position + Vector2(12, 20), Poderes.leer(c.cadena, c.modo, roundi(c.rayo)), 14, Color(1, 1, 1, 0.95))
	_texto(Vector2(fondo.end.x - 82, fondo.position.y + 20), "clic: cortar", 13, Color(1, 1, 1, 0.6))
	var barra := Rect2(fondo.position + Vector2(12, 32), Vector2(276, 12))
	draw_rect(barra, Color(1, 1, 1, 0.12))
	draw_rect(Rect2(barra.position, Vector2(barra.size.x * c.rayo / Conjuro.RAYO_TOPE, 12)), color)
	var reglas: Dictionary = Poderes.SOSTENIDOS[c.modo]
	if reglas.has("limite") or reglas.has("salto"):
		_texto(barra.position + Vector2(0, 29), "inestable", 12, Color(1, 1, 1, 0.6))
		var riesgo := Rect2(barra.position + Vector2(62, 21), Vector2(214, 7))
		draw_rect(riesgo, Color(1, 1, 1, 0.12))
		draw_rect(Rect2(riesgo.position, Vector2(riesgo.size.x * c.calor(), 7)), AMARILLO.lerp(ROJO, c.calor()))


## La frase que pide el rayo, entera, con una línea que la recorre. Lo tocado queda lleno.
func _frase(c: Conjuro, medio: Vector2) -> void:
	const PASO := 62.0
	var color: Color = Poderes.COLORES[c.cadena[0]]
	var fondo := Rect2(medio.x - PASO * 2.0 - 8, medio.y - 46, PASO * 4.0 + 16, 72)
	draw_rect(fondo, Color(0.05, 0.05, 0.09, 0.78))
	draw_rect(fondo, color.lerp(ROJO, c.calor()), false, 2.0)
	_texto(fondo.position + Vector2(12, 18), Poderes.leer(c.cadena, c.modo, roundi(c.rayo)), 14, Color(1, 1, 1, 0.95))
	_texto(Vector2(fondo.end.x - 104, fondo.position.y + 18), "clic: descargar", 13, Color(1, 1, 1, 0.6))
	var x0 := fondo.position.x + 30.0
	var notas := c.la_frase()
	for i in notas.size():
		var p := Vector2(x0 + notas[i][0] * PASO, medio.y + 2)
		var lleno := i < c.indice
		if notas[i][1] == Conjuro.SOLTAR:
			draw_line(Vector2(x0 + notas[i - 1][0] * PASO, p.y), p, color if lleno else Color(color, 0.55), 8.0)
		if notas[i][1] == Conjuro.TOCAR:
			draw_circle(p, 9.0, color if lleno else Color(0.07, 0.07, 0.12))
			draw_arc(p, 9.0, 0, TAU, 24, Color(color.lightened(0.2), 1.0 if i == c.indice else 0.7), 2.5, true)
	var va := clampf(c.tiempo / c.periodo(), -0.3, 3.6)
	draw_line(Vector2(x0 + va * PASO, medio.y - 14), Vector2(x0 + va * PASO, medio.y + 18), Color.WHITE, 2.0)


## Cuántas notas después de la primera tiene ese eslabón.
func _notas(c: Conjuro, k: int, p: int) -> int:
	return c.notas_de(k, p).size()


## Contorno de píldora alrededor de los eslabones.
func _marco(x0: float, x1: float, y: float, r: float, color: Color, grueso: float) -> void:
	draw_arc(Vector2(x0, y), r, PI / 2, PI * 1.5, 24, color, grueso, true)
	draw_arc(Vector2(x1, y), r, -PI / 2, PI / 2, 24, color, grueso, true)
	if x1 > x0:
		draw_line(Vector2(x0, y - r), Vector2(x1, y - r), color, grueso, true)
		draw_line(Vector2(x0, y + r), Vector2(x1, y + r), color, grueso, true)


## Un ritmo escrito en `lienzo`, desde `inicio`: punto = tocar, barra = mantener.
func escribir(lienzo: CanvasItem, inicio: Vector2, notas: Array, va := -1, paso := 26.0, claro := 1.0) -> void:
	for i in notas.size():
		var donde := inicio + Vector2(notas[i][0] * paso, 0)
		var color := Color(1, 1, 1, claro * (1.0 if i <= va else 0.7))
		if notas[i][1] == Conjuro.SOLTAR:
			lienzo.draw_line(inicio + Vector2(notas[i - 1][0] * paso, 0), donde, color, 6.0)
		elif i + 1 == notas.size() or notas[i + 1][1] == Conjuro.TOCAR:  # la que se mantiene es sólo barra
			lienzo.draw_circle(donde, 4.5, color)


func _texto(donde: Vector2, texto: String, tam: int, color: Color) -> void:
	draw_string_outline(_fuente, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0, 0, 0, color.a * 0.8))
	draw_string(_fuente, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


func _centrado(donde: Vector2, texto: String, tam: int, color: Color) -> void:
	var w := _fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	_texto(donde - Vector2(w / 2.0, 0), texto, tam, color)
