class_name Hud
extends Control
## Abajo, los elementos que tenés (ver Barra) y la cadena que vas armando. El ritmo no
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
var raton_forzado: Variant = null  # en las pruebas
var _encima := ""  # sobre qué está el mouse, de lo que tiene tarjeta
var _hace := 0.0  # desde cuándo
var _abierta := -1  # el recuadro que está mostrando sus variantes
var _largo_fila := 0.0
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


func _raton() -> Vector2:
	return raton_forzado if raton_forzado != null else get_local_mouse_position()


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
	# Si me meto en la cadena de otro, se ve la suya.
	var ayudo := j.mago.a_quien_ayudo()
	_poderes(ayudo.conjuro if ayudo != null else j.mago.conjuro)
	_pociones(j)
	if j.apunta_frasco():
		_punteria(j)
	if j.muestrario != null:
		j.muestrario.dibujar(self)
	if j.olla != null:
		j.olla.dibujar(self)
	Compas.dibujar(self, j, get_process_delta_time())
	_nombres(j)
	_lo_que_vuelve(j)
	for m: Mago in j.magos.values():
		if m.espera_vida:
			var alli := j.camara.unproject_position(m.global_position + Vector3.UP * 2.2)
			var mio := m == j.mago
			var que: String = {Muertes.DESMEMBRADO: "quedaste en pedazos: hace falta más Vida" if mio else "en pedazos: lanzale mucha Vida",
				Muertes.DESINTEGRADO: "no quedó nada: te tienen que llevar al altar" if mio else "no quedó nada: juntalo y llevalo al altar"}.get(m.nivel, "te tienen que revivir" if mio else "apuntale y lanzá Vida")
			if Experimentos.puesto == Experimentos.REVIVIR:
				que = "te tienen que traer en un altar" if mio else "traelo en un altar; clic en el cuerpo: sus cosas"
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
		_vida(alto + Vector2(0, 5), m)
	var o := j.oleadas
	if o.activa:
		var que := "empieza en %d" % ceili(o.calma) if Red.manda() and o.calma > 0.0 else "quedan %d" % o.quedan
		_centrado(Vector2(size.x / 2.0, 66), "Ronda %d   ·   %s" % [o.ronda, que], 24, AMARILLO)
	elif j.olla == null and j.muestrario == null and not j.ruinas.any(func(r: Ruina) -> bool: return r is RuinaVida and (r as RuinaVida).de_frente()):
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
	if not j.mochila.visible:
		Mapa.dibujar(self, j, size)
	_tarjetas(j)
	_perillas()
	if ayuda:
		_ayuda()


const PERILLAS := {"C": Color(1.0, 0.6, 0.3), "V": Color(0.45, 0.8, 1.0), "B": Color(0.7, 1.0, 0.45), "N": Color(1.0, 0.85, 0.4), "M": Color(0.9, 0.55, 1.0), "T": Color(1.0, 1.0, 1.0), "L": Color(0.45, 0.6, 1.0), "J": Color(0.45, 0.6, 1.0), "G": Color(1.0, 0.5, 0.5), "K": Color(1.0, 0.5, 0.5)}

## La barra de vida, siempre. Mide según cuánta vida tiene en total: el que volvió peor la tiene más corta.
func _vida(alto: Vector2, m: Mago) -> void:
	var largo := 56.0 * m.vida_max / Mago.VIDA_MAX
	var queda := clampf(m.vida / m.vida_max, 0.0, 1.0)
	var r := Rect2(alto - Vector2(largo / 2.0, 0), Vector2(largo, 6))
	if m.vida_max < Mago.VIDA_MAX:  # lo que le falta para ser el que era
		draw_rect(Rect2(alto - Vector2(28, 0), Vector2(56, 6)), Color(0.5, 0.1, 0.1, 0.45))
	draw_rect(r.grow(1.5), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(r.position, Vector2(largo * queda, 6)), Color(0.85, 0.15, 0.12).lerp(Color(0.45, 0.85, 0.4), queda))
	for k in range(1, ceili(m.vida_max / 25.0)):
		draw_line(r.position + Vector2(k * 14.0, 0), r.position + Vector2(k * 14.0, 6), Color(0, 0, 0, 0.5), 1.0)


## Mientras suena un altar: cómo volvería si lo cortaras ahora.
func _lo_que_vuelve(j: Juego) -> void:
	for r: Ruina in j.ruinas:
		if not r is RuinaVida or r.estado != Ruina.SUENA or (r as RuinaVida).caido() == null:
			continue
		var m := (r as RuinaVida).caido()
		var va := (r as RuinaVida).avance()
		var donde := j.camara.unproject_position((r as RuinaVida).donde_texto())
		var asi := m.puntos_al_volver(va)
		var i := 0
		for p: String in ["vida", "mana", "paso"]:
			var todo: float = Mago.NACE[p] + maxi(0, m.puntos[p])
			var fila := donde + Vector2(-70, -44 + i * 15)
			_texto(fila + Vector2(0, 10), {"vida": "Vida", "mana": "Maná", "paso": "Paso"}[p], 13, Color(1, 1, 1, 0.9))
			draw_rect(Rect2(fila + Vector2(44, 2), Vector2(100, 8)), Color(0, 0, 0, 0.7))
			var color: Color = {"vida": VERDE, "mana": Color(0.4, 0.6, 1.0), "paso": AMARILLO}[p]
			draw_rect(Rect2(fila + Vector2(44, 2), Vector2(100.0 * clampf((Mago.NACE[p] + asi[p]) / todo, 0.0, 1.0), 8)), color)
			draw_line(fila + Vector2(44 + 100.0 * Mago.NACE[p] / todo, 0), fila + Vector2(44 + 100.0 * Mago.NACE[p] / todo, 12), Color.WHITE, 1.5)  # como se nace
			i += 1
		if (r as RuinaVida).se_puede_cortar():
			_centrado(donde + Vector2(0, 16), (r as RuinaVida).como_cortar(), 14, Color(1, 1, 1, 0.85))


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


var ramas := false  # el panel de la X
var _zonas := []  # [dónde, letra]: lo que se puede tocar con el mouse
var _caja := Rect2()  # el panel abierto

## A la izquierda, la rama y sus perillas; con la X se abre para elegir otra.
func _perillas() -> void:
	_zonas.clear()
	_caja = Rect2()
	_universales()
	if ramas:
		_panel_ramas()
		return
	draw_rect(Rect2(10, 11, 250, 27), Color(0.05, 0.05, 0.09, 0.7))
	_tecla(Vector2(14, 14), "X", Color(1, 1, 1, 0.9))
	_texto(Vector2(44, 30), Experimentos.LISTA[Experimentos.puesto].nombre, 16, Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(240, 21), Vector2(252, 21), Vector2(246, 29)]), Color(1, 1, 1, 0.6))
	_zonas.append([Rect2(10, 11, 250, 27), "X"])
	var y := _de_la_rama(Vector2(10, 43), false) + 3.0
	_tecla(Vector2(14, y), "H", Color(1, 1, 1, 0.5))
	_texto(Vector2(44, y + 16), "Ayuda", 14, Color(1, 1, 1, 0.5))


func _de_la_rama(donde: Vector2, explica: bool) -> float:
	var suyas: Array = Experimentos.LISTA[Experimentos.puesto].perillas
	for i in suyas.size():
		_renglon(donde, "F%d" % (i + 1), suyas[i][0], suyas[i][1], Experimentos.valor(Experimentos.puesto, i), Color(1.0, 0.85, 0.45), explica)
		donde.y += 29.0
	return donde.y


## Una perilla: su tecla, qué es, cómo está y en qué posición de cuántas.
func _renglon(donde: Vector2, letra: String, nombre: String, lista: Array, va: int, color: Color, explica := false) -> void:
	var brilla := _movio if letra == _movida else 0.0
	var r := Rect2(donde, Vector2(250, 27))
	if r.has_point(_raton()):
		brilla = maxf(brilla, 0.35)
	draw_rect(r, Color(0.05, 0.05, 0.09, 0.55).lerp(Color(color, 0.6), brilla * 0.7))
	_tecla(donde + Vector2(4, 3), letra, color)
	_texto(donde + Vector2(34, 19), nombre, 14, Color(1, 1, 1, 0.6))
	var apagado: bool = lista[va][0] in ["Nada", "Sin señal"]
	_texto(donde + Vector2(98, 19), lista[va][0], 14, Color(1, 1, 1, 0.35) if apagado else color.lerp(Color.WHITE, 0.35 + 0.65 * brilla))
	var n := lista.size()
	for i in n if n > 1 else 0:
		draw_circle(donde + Vector2(243 - (n - 1 - i) * 7.0, 14), 2.8 if i == va else 1.6, color if i == va else Color(1, 1, 1, 0.3))
	if explica:
		_texto(donde + Vector2(262, 19), lista[va][1], 14, Color(1, 1, 1, 0.6))
	_zonas.append([r, letra])


func _panel_ramas() -> void:
	_caja = Rect2(10, 11, 800, 60 + 32 * Experimentos.LISTA.size())
	_zonas.append([Rect2(10, 11, 800, 35), "X"])  # el mismo lugar la abre y la cierra
	draw_rect(_caja, Color(0.05, 0.05, 0.09, 0.95))
	draw_rect(_caja, Color(1, 1, 1, 0.25), false, 2.0)
	_tecla(Vector2(14, 20), "X", Color(1, 1, 1, 0.9))
	_texto(Vector2(52, 37), "Ramas", 18, Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(786, 34), Vector2(798, 34), Vector2(792, 26)]), Color(1, 1, 1, 0.6))
	if not Red.manda():
		_texto(Vector2(120, 36), "la elige el que abrió la partida", 14, Color(1, 1, 1, 0.6))
	for i in Experimentos.LISTA.size():
		var r := Rect2(20, 52 + i * 32, 150, 29)
		var puesta := i == Experimentos.puesto
		draw_rect(r, Color(1.0, 0.85, 0.45, 0.35) if puesta else Color(1, 1, 1, 0.14 if r.has_point(_raton()) else 0.06))
		_texto(r.position + Vector2(12, 20), Experimentos.LISTA[i].nombre, 16, Color.WHITE if puesta else Color(1, 1, 1, 0.7))
		_zonas.append([r, "R%d" % i])
	_texto(Vector2(190, 70), Experimentos.LISTA[Experimentos.puesto].que, 15, Color(1, 1, 1, 0.85))
	_de_la_rama(Vector2(184, 84), true)


## Arriba a la derecha, siempre: lo que vale para todas las ramas. El inventario, abierto, lo tapa.
func _universales() -> void:
	if Juego.actual.mochila.visible:
		return
	var donde := Vector2(size.x - 260.0, 11.0)
	for f: Array in [["C", "Piso", Circulo.ESTILOS, Opciones.circulo], ["V", "Oído", Sonidos.SENIALES, Opciones.oido], ["B", "Cuerpo", MagoCuerpo.GESTOS, Opciones.gesto],
		["N", "Etapas", Ascenso.FORMAS, Opciones.etapas], ["M", "Carga", Mago.CARGAS, Opciones.carga], [],
		["L", "Recarga", [["normal"], ["instantánea"]], int(Mochila.al_toque)], ["J", "Maná", [["con tope"], ["infinito"]], int(Mochila.sin_tope)],
		["G", "Ritmo", [["normal"], ["no podés fallar"]], int(Opciones.no_falla)], ["K", "Fallar", [["castiga"], ["no pasa nada"]], int(not Opciones.castiga)], [], ["T", "Reiniciar", [["el nivel"]], 0]]:
		if f.is_empty():
			donde.y += 8.0
		elif f[0] == "T" and not Red.manda():  # lo reinicia el que abrió
			continue
		elif f[0] != "M" or not Experimentos.de_bolas():  # ahí son siempre las bolas que vas a tirar
			_renglon(donde, f[0], f[1], f[2], f[3], PERILLAS[f[0]])
			donde.y += 29.0


## La ayuda de la H: por grupos, cada renglón con su tecla o su dibujo, y pocas palabras.
func _ayuda() -> void:
	var grupos := [
		["Moverse y pelear", VERDE, [["Clic der.", "caminar"], ["Clic izq.", "lanzar; también usar cofres y estaciones"], ["Enter", "empezar o cortar las rondas"], ["Esc", "menú y jugar con amigos"]]],
		["Magia", Color(1.0, 0.6, 0.3), [["Q W E R", "tus elementos"], ["Tab", "cambiar de elementos"], ["Clic ▲", "en un elemento: elegir su variante"], ["●", "tocar"], ["▬", "mantener, y soltar a tiempo"]]],
		["Cosas", Color(0.9, 0.5, 0.9), [["I", "inventario"], ["1 a 7", "tomar una poción"], ["1 a 7", "manteniendo: apuntar y tirarla"], ["Altar", "revive al que no dejó cuerpo: llevalo ahí"]]],
		["Mezclar", AMARILLO, [["Fuego", "una bola; otro seguido la agranda"], ["Viento", "acelera la última; primero, bola de aire"], ["Q W Q W", "dos bolas rápidas, una atrás de la otra"], ["X", "elegir rama y opciones"]]] if Experimentos.de_bolas() else
		["Mezclar", AMARILLO, [["Ataques", "el primero da la forma, el resto la cambia"], ["Ayudas", "no se mezclan: repetila para más"], ["Espíritu", "va primero; sumale ataques"], ["X", "elegir rama y opciones"]]],
		["El ritmo", Color(0.45, 0.8, 1.0), [["C", Circulo.ESTILOS[Opciones.circulo][1]], ["V", Sonidos.SENIALES[Opciones.oido][1]], ["B", MagoCuerpo.GESTOS[Opciones.gesto][1]], ["Shift", "con cualquiera de éstas: para atrás"]]],
		["Lo que cargás", Color(0.9, 0.55, 1.0), [["M", Mago.CARGAS[Opciones.carga][1]], ["N", "4 y 5: " + Ascenso.FORMAS[Opciones.etapas][1]], ["Maná", "un círculo por poder; medio si sale perfecto"], ["Vuelve", "solo, cuando no casteás"]]]]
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
var _frascos := []  # [dónde, qué poción]

func _pociones(j: Juego) -> void:
	_frascos.clear()
	var abajo := size.y - 66.0  # en columna, para dejarles lugar a los poderes
	if Experimentos.puesto == Experimentos.EFECTOS:  # los elementos para tirar
		for i in Estados.ELEMENTOS.size():
			var p: int = Estados.ELEMENTOS[i]
			var r := Rect2(16, abajo, 50, 52)
			draw_rect(r, Color(0.07, 0.07, 0.12, 0.85))
			draw_rect(r, Color(Poderes.COLORES[p], 0.7), false, 2.0)
			Barra.signo(self, r.get_center() + Vector2(3, 3), 13.0, p, Poderes.COLORES[p], 2.5)
			_texto(r.position + Vector2(4, 15), str(i + 1), 14, Color.WHITE)
			abajo -= 56.0
		return
	var rollos := Experimentos.puesto == Experimentos.PERGAMINOS
	var cuales: Array = Items.PERGAMINOS if rollos else Items.POCIONES
	for i in cuales.size():
		var g := {"item": Items.nuevo(cuales[i])} if rollos else Mochila.pocion(cuales[i])
		if g.is_empty():
			continue
		var r := Rect2(16, abajo, 50, 52)
		_frascos.append([r, g.item])
		draw_rect(r, Color(0.07, 0.07, 0.12, 0.85))
		draw_rect(r, Color(Items.TIPOS[g.item.t].color, 0.7), false, 2.0)
		draw_texture_rect(j.mochila.iconos.foto(g.item.t), r.grow(-5), false)
		_texto(r.position + Vector2(4, 15), str(i + 1), 14, Color.WHITE)
		var n := Mochila.cuantos(g.item.t)
		if n > 1:
			_texto(r.end - Vector2(14, 4), str(n), 13, Color(1, 1, 1, 0.9))
		abajo -= 58.0
	var y := abajo + 44.0
	for k: int in j.mago.males:
		var d: Dictionary = Males.LISTA[k]
		_texto(Vector2(18, y), d.nombre + ("" if j.mago.males[k] == INF else " %d" % ceili(j.mago.males[k])), 15, Males.COLORES[d.clase])
		y -= 20.0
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
	for r in j.ruinas:  # cuál es ésta, mientras no la empezaste
		if r.estado == Ruina.ESPERA and not r is RuinaVida and r.adentro(j.mago):
			_centrado(Vector2(size.x / 2.0, 92), r.nombre(), 15, Color(1, 1, 1, 0.6))
	for t: Tirado in j.tirados.values():
		if t != j.mirado and t.se_puede() and t.cuerpo.linear_velocity.length() < 1.0 and t.global_position.distance_to(j.mago.global_position) < 5.0:
			_centrado(j.camara.unproject_position(t.global_position + Vector3.UP * 1.1), t.titulo, 13, Color(1, 1, 1, 0.75))
	if is_instance_valid(j.mirado):
		_centrado(j.camara.unproject_position(j.mirado.global_position + Vector3.UP * (1.2 if j.mirado is Tirado else 2.0)), j.mirado.titulo, 17, AMARILLO)


const CARTA := 218.0

## El centro de abajo, dejándole lugar al inventario si está abierto, y hasta dónde llega lo libre.
func _medio_libre(largo: float) -> float:
	return minf(size.x / 2.0, _derecha() - 8.0 - largo / 2.0)


func _derecha() -> float:
	return size.x - (PanelMochila.ANCHO if Juego.actual.mochila.visible else 0.0)


## Dónde está cada elemento.
func _carta(i: int) -> Rect2:
	var n := Mago.gemas.size()
	return Barra.lugar(i, n, _medio_libre(420.0), size)


## Qué es eso sobre lo que está el mouse. Espera un instante: al apuntar, no tiene que saltar nada.
func _tarjetas(j: Juego) -> void:
	var raton := _raton()
	var antes := _encima
	_encima = ""
	var c := j.mago.conjuro
	var todo := Rect2(Vector2.ZERO, Vector2(_derecha(), size.y))
	var espera := _hace > 0.12 and _abierta == -1
	for i in Mago.gemas.size():
		var r := _carta(i).grow(3)
		r.size.y += Barra.LETRA
		if not r.has_point(raton):
			continue
		_encima = "e%d" % i
		r = r.merge(Rect2(r.position - Vector2(0, 40), Vector2.ONE))  # por arriba del maná, para no taparlo
		var p: int = Mago.gemas[i]
		if not espera or _encima != antes:
			continue
		if p == -1:
			Tarjeta.dibujar(self, r, todo, "Vacío", "Tecla %s" % Poderes.LETRAS[i], "Con Tab elegís qué elemento va acá.")
			continue
		var dice := _que_haria(c, p)
		var clase := "%s  ·  %s" % ["Ayuda" if Poderes.es_ayuda(p) else "Ataque", Poderes.LETRAS[i]]
		var notas := Conjuro.empieza(p, c.variante(p)) if c.cadena.is_empty() else [[0.0, Conjuro.TOCAR]] + c.notas_de(c.cadena.size(), p)
		Tarjeta.dibujar(self, r, todo, Poderes.NOMBRES[p], clase, dice[0].to_upper() + dice.substr(1) + ("." if dice[-1] != "." else ""), notas.slice(1))
	var ruina := Mapa.cual(j, size, raton) if not j.mochila.visible else null
	if ruina != null:
		_encima = "r%d" % ruina.indice
		if espera and _encima == antes:
			var como: String = {Ruina.ESPERA: "Sin empezar", Ruina.SUENA: "Sonando", Ruina.SELLADA: "Sellada", Ruina.ABIERTA: "Abierta"}[ruina.estado]
			Tarjeta.dibujar(self, Mapa.zona(ruina, size), todo, ruina.nombre(), "Ritual" if ruina is RuinaVida else "Ruina", como)
	if _encima == "" and j.mirado is Obrador.Muestra and j.obrador != null and j.obrador.faena == null and j.camara != null:
		var m := j.mirado as Obrador.Muestra
		_encima = "m" + m.tipo
		if espera and _encima == antes:
			var de := Rect2(j.camara.unproject_position(m.global_position + Vector3.UP * 1.1), Vector2.ZERO).grow(14)
			var d := Items.de({"t": m.tipo})
			Tarjeta.dibujar(self, de, todo, "Mejorar tu bastón" if m.receta.get("sale") == "mejora" else d.nombre, Items.CLASES[d.clase], j.obrador.cuenta(m), d.get("ritmo") if m.receta.is_empty() else null)
	for q: Array in _frascos:
		if q[0].has_point(raton):
			_encima = q[1].t
			if espera and _encima == antes:
				Tarjeta.de_item(self, q[1], q[0], todo)
	_hace = _hace + get_process_delta_time() if _encima != "" and _encima == antes else 0.0


func _varia(p: int) -> bool:
	return Experimentos.puesto == Experimentos.COMPLETO and Poderes.VARIANTES.has(p)


func cerrar_menu() -> void:
	_abierta = -1


## Los renglones del menú de variantes, de abajo para arriba.
func _opcion(i: int, k: int) -> Rect2:
	var c := _carta(i)
	var ancho := 600.0 if Poderes.DETALLE.has(Mago.gemas[i]) else 236.0
	return Rect2(minf(c.position.x, _derecha() - ancho - 8.0), c.position.y - 8.0 - 34.0 * (k + 1), ancho, 34)


## Un clic en la pantalla: abre el menú de un recuadro, o elige. Devuelve si lo usó.
func clic(donde: Vector2) -> bool:
	for z: Array in _zonas:
		if z[0].has_point(donde):
			if z[1] == "X":
				ramas = not ramas
			else:
				Juego.actual.mover(z[1], -1 if Input.is_key_pressed(KEY_SHIFT) else 1)
			return true
	if ramas:  # afuera del panel lo cierra
		ramas = _caja.has_point(donde)
		return true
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
		if _varia(Mago.gemas[i]) and _carta(i).has_point(donde):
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
	var raton := _raton()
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
	var n := Mago.gemas.size()
	for i in n:
		var p: int = Mago.gemas[i]
		var r := _carta(i)
		var va := p != -1 and _se_puede(c, p)
		var g := _golpe_tecla[p] if p != -1 else 0.0
		Barra.dibujar(self, r, p, va, g, _encima == "e%d" % i)
		_centrado(Vector2(r.get_center().x, size.y - Barra.ABAJO + 1.0), Poderes.LETRAS[i], 12, Color(1, 1, 1, 0.75 if va else 0.35))
		if p != -1 and c.cadena.is_empty() and _varia(p):  # flechita: hay más para elegir
			var f := Vector2(r.get_center().x + 13.0, size.y - Barra.ABAJO - 3.0)
			draw_colored_polygon(PackedVector2Array([f + Vector2(-4, 3), f + Vector2(4, 3), f + Vector2(0, -3)]), Color(1, 1, 1, 0.5))
	var medio := _medio_libre(420.0)
	var fila := Vector2(medio, _carta(0).position.y - 22.0)
	_cadena(c, fila, Vector2(medio, fila.y - 45.0))
	_menu(c)


func _se_puede(c: Conjuro, p: int) -> bool:
	return c.figura != -1 or (Poderes.se_mezcla(c.cadena, p) and (c.rayo > 0.0 or not c.completo()))


## La fila de la cadena y el maná y, si hay algo sostenido, cómo viene.
func _cadena(c: Conjuro, fila: Vector2, arriba: Vector2) -> void:
	draw_set_transform(fila, 0.0, Vector2.ONE * 1.25)
	_fila(c, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)
	if c.rayo > 0.0 and not c.con_frase():
		_prendido(c, arriba)
	elif c.rayo > 0.0:
		_frase(c, arriba)


## Quiso castear y no le alcanza: la fila se pone roja.
func sin_mana() -> void:
	_seco = 0.5


## La cadena y el maná son una sola fila. Cada poder ocupa un círculo: al castearlo, el azul se
## vuelve de su color, y si tiene más notas se estira. Atrás quedan los que faltan usar, y los gastados.
func _fila(c: Conjuro, centro: Vector2) -> void:
	const ENTRE := 5.0
	const NOTA := 17.0
	const R := 10.0
	var lista: Array = c.cadena.duplicate()
	if c.figura != -1:
		lista.append(c.figura)
	var golpes := Poderes.golpes(lista, c.modo) if not lista.is_empty() else []
	var largo := 0.0
	for k in lista.size():
		largo += R * 2.0 + _notas(c, k, lista[k]) * NOTA + ENTRE
	largo += maxi(0, golpes.size() - 1) * 12.0
	var hechos := largo
	var enteros := ceili(c.mana - 0.02)
	var azules := maxi(enteros, c.limite - lista.size() + c.ajenos.size()) if c.limite > 0 else 0
	var otro := c.sin_fin and c.limite > 0 and enteros <= 0  # no quedan, pero aparece uno más
	if otro and azules == 0:
		azules = 1
	largo += azules * (R * 2.0 + ENTRE)
	_largo_fila = largo if _largo_fila <= 0.0 else lerpf(_largo_fila, largo, minf(1.0, 14.0 * get_process_delta_time()))
	# Si no entra se corre: lo último que tocaste siempre se ve.
	var tope := (size.x - 170.0) / 1.25
	var x := centro.x - minf(_largo_fila, tope) / 2.0 - clampf(hechos + 60.0 - tope, 0.0, maxf(0.0, largo - tope)) + R
	var y := centro.y
	var rojo := clampf(_seco * 2.0, 0.0, 1.0)
	var k := 0
	for gi in golpes.size():
		if gi > 0:
			x += 12.0
		for p: int in golpes[gi]:
			var color: Color = Poderes.COLORES[p]
			var total := _notas(c, k, p) + 1
			var cerrada := k < c.cadena.size()
			var hechas: int = total if cerrada else c.indice + 1
			var fin := x + (total - 1) * NOTA
			var brilla := _cierre if cerrada and k == c.cadena.size() - 1 and c.figura == -1 else 0.0
			draw_line(Vector2(x, y), Vector2(fin + 0.01, y), Color(0.05, 0.05, 0.09, 0.9), R * 2.0)
			for i in total:
				draw_circle(Vector2(x + i * NOTA, y), R, Color(0.05, 0.05, 0.09, 0.9))
			if hechas > 1:
				draw_line(Vector2(x, y), Vector2(x + (hechas - 1) * NOTA, y), color, 14.0)
			for i in total:
				var donde := Vector2(x + i * NOTA, y)
				if i < hechas:
					draw_circle(donde, 7.0 + brilla * 2.0, color.lerp(Color.WHITE, brilla * 0.7))
				else:
					draw_arc(donde, 4.5, 0, TAU, 16, Color(color, 0.8), 1.5, true)
			var borde := color.lerp(Color.WHITE, 0.85 if cerrada and c.calidades[k] == Conjuro.PERFECTO else 0.15)
			if k in c.ajenos:  # lo puso tu compañero
				draw_circle(Vector2(x, y), 3.0, Color.WHITE)
			_marco(x, fin, y, R + brilla * 4.0, borde.lerp(ROJO, rojo), 2.5 if cerrada else 1.5)
			x = fin + R * 2.0 + ENTRE
			k += 1
	for i in azules:
		var donde := Vector2(x, y)
		var lleno := clampf(c.mana - i, 0.0, 1.0)
		var tenue := 0.35 if otro and i == 0 else 1.0
		draw_circle(donde, R - 1.0, Color(0.05, 0.05, 0.09, 0.85 * tenue))
		if lleno > 0.999:
			draw_circle(donde, 7.0, AZUL)
			draw_circle(donde + Vector2(-2, -2.5), 2.0, Color(1, 1, 1, 0.55))
		elif lleno > 0.02:
			draw_circle(donde, 7.0 * sqrt(lleno), Color(AZUL, 0.45))
		draw_arc(donde, R - 1.0, 0, TAU, 24, Color(AZUL if otro and i == 0 else Color.WHITE, 0.5).lerp(ROJO, rojo), 1.5, true)
		x += R * 2.0 + ENTRE
	# La racha: una chispa dorada por hechizo seguido, hasta las cinco que suman.
	for i in mini(c.racha, 5):
		draw_circle(centro + Vector2((i - (mini(c.racha, 5) - 1) / 2.0) * 10.0, -17.0), 2.5, AMARILLO)


## Lo que pasaría si tocás ese elemento ahora.
func _que_haria(c: Conjuro, p: int) -> String:
	var cadena := c.cadena
	if Experimentos.de_bolas():
		if p == Poderes.TIEMPO:
			return "para tu compañero"
		if cadena.is_empty():
			return "bola que explota" if p == Poderes.FUEGO else "bola de aire"
		if p == cadena[-1] and (p == Poderes.FUEGO or Poderes.golpes(cadena)[-1][0] == p):
			return "más grande"
		return "otra bola" if p == Poderes.FUEGO else "+ más veloz"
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
