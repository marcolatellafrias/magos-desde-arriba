class_name Compas
## Otras formas de mostrar el ritmo, fuera del círculo del piso (rama Timing). Todas muestran lo mismo:
## una pista con las zonas donde se toca pintadas, y una raya que la recorre. Cambia dónde está la
## pista, y en la que corre, que la quieta es la raya. El centro más claro de cada zona es lo perfecto.

enum { BARRA, CORRE, MOUSE, MIRA, BORDES, CIRCULO }
const LARGO := 116.0  # de la barra, por pulso
const POR_SEGUNDO := 150.0  # la que corre va siempre a la misma velocidad: si el ritmo apura, las zonas vienen más juntas
const MARCA := 0.28  # dónde está la raya quieta
const VELOCIDADES := [1.0, 1.7, 0.6]

static var _sabe := {}  # elemento -> de 0 a 1, cuánto lo aprendiste: lo que se sabe se deja de mostrar
static var _golpe := 0.0
static var _bien := true


static func puesto() -> bool:
	return Experimentos.puesto == Experimentos.TIMING


static func forma() -> int:
	return Experimentos.valor(Experimentos.TIMING, Experimentos.FORMA)


## Si el círculo del piso no va.
static func tapa() -> bool:
	return puesto() and forma() != CIRCULO


## Cuánto más largo es el pulso en la rama.
static func velocidad() -> float:
	return VELOCIDADES[Experimentos.valor(Experimentos.TIMING, Experimentos.VELOCIDAD)] if puesto() else 1.0


static func toco(poder: int, calidad: int) -> void:
	_golpe = 1.0
	_bien = calidad == Conjuro.PERFECTO
	_sabe[poder] = clampf(_sabe.get(poder, 0.0) + (0.14 if _bien else -0.06), 0.0, 1.0)


static func erro(poder: int) -> void:
	_sabe[poder] = maxf(0.0, _sabe.get(poder, 0.0) - 0.5)


static func olvidar() -> void:
	_sabe.clear()


## Cuánto se ve: entero, o lo que todavía no sabés de ese elemento.
static func ayuda(poder: int) -> float:
	if Experimentos.valor(Experimentos.TIMING, Experimentos.AYUDA) == 0:
		return 1.0
	return 1.0 - smoothstep(0.2, 1.0, _sabe.get(poder, 0.0))


## El tramo que se está tocando, en pulsos: dónde empieza, dónde termina, por dónde va, y sus notas:
## [cuándo, si hay que soltar, desde cuándo se mantiene, si ya está].
static func tramo(c: Conjuro) -> Dictionary:
	var va := (c.tiempo if c.activo() else maxf(0.0, c.espera_racha)) / c.periodo()
	var notas := []
	if c.con_frase() or c.figura != -1:
		var suyas: Array = c.la_frase() if c.con_frase() else [[0.0, Conjuro.TOCAR]] + c.notas()
		var ya: int = c.indice + (0 if c.con_frase() else 1)
		for i in suyas.size():
			notas.append([suyas[i][0], suyas[i][1] == Conjuro.SOLTAR, suyas[i - 1][0] if i > 0 else 0.0, i < ya])
		return {"de": -0.12, "a": suyas[-1][0] + 0.34, "va": va, "notas": notas}
	var n := maxf(1.0, ceilf(va - Conjuro.MARGEN_BIEN))
	notas.append([n, false, 0.0, false])
	return {"de": n - 1.0, "a": n + 0.34, "va": va, "notas": notas}


static func dibujar(h: Hud, j: Juego, delta: float) -> void:
	_golpe = maxf(0.0, _golpe - delta * 4.5)
	var c := j.mago.conjuro
	if not tapa() or j.mago.muerto or not c.pide():
		return
	var poder: int = c.figura if c.figura != -1 else c.cadena[-1] if not c.cadena.is_empty() else -1
	var alfa := (1.0 if c.activo() else 0.5) * (ayuda(poder) if poder != -1 else 1.0)
	if alfa < 0.02:
		return
	var color: Color = Poderes.COLORES[poder] if poder != -1 else Color(0.8, 0.8, 0.85)
	color = color.lerp(Color(1, 0.2, 0.12), clampf((c.tiempo / c.periodo() - 1.6) * 0.6, 0.0, 0.8) if c.figura == -1 and c.activo() else 0.0)
	var t := tramo(c)
	var largo: float = t.a - t.de
	var cabeza := j.camara.unproject_position(j.mago.global_position + Vector3.UP * (2.7 + j.mago.altura)) + Vector2(0, -15)
	match forma():
		BARRA:
			var w := LARGO * largo
			_pista(h, func(u: float, v: float) -> Vector2: return cabeza + Vector2((u - 0.5) * w, v * 7.0), 1, t, c, color, alfa)
		CORRE:
			_corre(h, cabeza, t, c, color, alfa)
		MOUSE:
			var m := raton(h, j)
			var fin: float = (t.notas[-1][0] - t.de) / largo  # la última, arriba de todo
			_pista(h, func(u: float, v: float) -> Vector2: return m + Vector2.from_angle((u - fin) * TAU * 0.92 - PI / 2.0) * (31.0 + v * 6.0), 40, t, c, color, alfa)
		MIRA:
			var de := j.mago.global_position * Vector3(1, 0, 1) + Vector3.UP * 0.06
			var hacia := (j.cursor() - de) * Vector3(1, 0, 1)
			hacia = hacia.normalized() if hacia.length() > 0.1 else Vector3.FORWARD
			var lado := hacia.cross(Vector3.UP)
			_pista(h, func(u: float, v: float) -> Vector2: return j.camara.unproject_position(de + hacia * (0.9 + u * 1.9 * largo) + lado * v * 0.3), 1, t, c, color, alfa)
		BORDES:
			var alto := h.size.y
			var ya := c.ahora()
			for s: float in [0.0, 1.0]:
				if ya != Conjuro.MAL:  # se ve sin mirar: todo el costado se prende
					var ancho := 120.0 if ya == Conjuro.PERFECTO else 70.0
					var x := s * h.size.x
					var adentro := x + ancho * (1.0 - 2.0 * s)
					var fuerte := Color(color, alfa * (0.55 if ya == Conjuro.PERFECTO else 0.28))
					h.draw_primitive(PackedVector2Array([Vector2(x, 0), Vector2(adentro, 0), Vector2(adentro, alto), Vector2(x, alto)]),
						PackedColorArray([fuerte, Color(color, 0), Color(color, 0), fuerte]), PackedVector2Array())
				_pista(h, func(u: float, v: float) -> Vector2: return Vector2(lerpf(9.0, h.size.x - 9.0, s) + v * 8.0, alto * (1.0 - u)), 1, t, c, color, alfa)


static func raton(h: Hud, j: Juego) -> Vector2:
	return j.camara.unproject_position(j.cursor_forzado) if j.cursor_forzado != null else h.get_local_mouse_position()


## La pista quieta, con la raya que la recorre. `donde` pasa de (avance, costado) a la pantalla.
static func _pista(h: Hud, donde: Callable, partes: int, t: Dictionary, c: Conjuro, color: Color, alfa: float) -> void:
	var largo: float = t.a - t.de
	var u := func(p: float) -> float: return clampf((p - t.de) / largo, 0.0, 1.0)
	var va: float = u.call(t.va)
	_franja(h, donde, partes, -0.004, 1.004, 1.35, Color(0.02, 0.02, 0.05, 0.6 * alfa))
	_franja(h, donde, partes, 0.0, va, 0.45, Color(color, 0.3 * alfa))
	for n: Array in t.notas:
		_zona(h, donde, partes, n, u, c, color, alfa, t.va)
	var ancho := 0.011 + 0.008 * _golpe
	_franja(h, donde, partes, va - ancho * 1.8, va + ancho * 1.8, 1.6, Color(0, 0, 0, 0.6 * alfa))
	_franja(h, donde, partes, va - ancho, va + ancho, 1.5 + 0.5 * _golpe, Color(1, 1, 1, alfa))


## La raya está quieta y las zonas vienen.
static func _corre(h: Hud, medio: Vector2, t: Dictionary, c: Conjuro, color: Color, alfa: float) -> void:
	const ANCHO := 270.0
	var donde := func(u: float, v: float) -> Vector2: return medio + Vector2((u - 0.5) * ANCHO, v * 7.0)
	var u := func(p: float) -> float: return clampf(MARCA + (p - t.va) * c.periodo() * POR_SEGUNDO / ANCHO, 0.0, 1.0)
	var notas: Array = t.notas.duplicate()
	if c.figura == -1 and not c.con_frase():  # los pulsos que siguen
		for k in range(1, 5):
			notas.append([t.notas[0][0] + k, false, 0.0, false])
	_franja(h, donde, 1, -0.004, 1.004, 1.35, Color(0.02, 0.02, 0.05, 0.6 * alfa))
	for n: Array in notas:
		_zona(h, donde, 1, n, u, c, color, alfa, t.va)
	_franja(h, donde, 1, MARCA - 0.012, MARCA + 0.012, 1.7, Color(0, 0, 0, 0.6 * alfa))
	_franja(h, donde, 1, MARCA - 0.006, MARCA + 0.006, 1.6 + 0.5 * _golpe, Color(1, 1, 1, alfa))


## Donde se toca: transparente hasta que le llega la raya, pintada cuando se puede, y llena la que ya está.
static func _zona(h: Hud, donde: Callable, partes: int, n: Array, u: Callable, c: Conjuro, color: Color, alfa: float, va: float) -> void:
	var cuando: float = n[0]
	if n[1]:  # lo que se mantiene apretado
		_franja(h, donde, partes, u.call(n[2]), u.call(cuando), 0.5, Color(color.lerp(Color.WHITE, 0.2), alfa * (0.8 if n[3] else 0.5)))
	if n[3]:
		_franja(h, donde, partes, u.call(cuando - Conjuro.MARGEN_PERFECTO), u.call(cuando + Conjuro.MARGEN_PERFECTO), 1.0, Color(color.lerp(Color.WHITE, 0.5), alfa * 0.9))
		return
	var lejos := absf(va - cuando)
	var ya := lejos <= Conjuro.MARGEN_BIEN
	_franja(h, donde, partes, u.call(cuando - Conjuro.MARGEN_BIEN), u.call(cuando + Conjuro.MARGEN_BIEN), 1.0, Color(color, alfa * (0.95 if ya else 0.42)))
	_franja(h, donde, partes, u.call(cuando - Conjuro.MARGEN_PERFECTO), u.call(cuando + Conjuro.MARGEN_PERFECTO), 1.0,
		Color(color.lerp(Color.WHITE, 1.0 if lejos <= Conjuro.MARGEN_PERFECTO else 0.55), alfa * (1.0 if ya else 0.7)))


static func _franja(h: Hud, donde: Callable, partes: int, a: float, b: float, alto: float, color: Color) -> void:
	if b - a < 0.001:
		return
	var n := maxi(1, ceili(partes * (b - a)))
	var colores := PackedColorArray([color, color, color, color])
	for i in n:
		var d := lerpf(a, b, i / float(n))
		var e := lerpf(a, b, (i + 1) / float(n))
		h.draw_primitive(PackedVector2Array([donde.call(d, -alto), donde.call(e, -alto), donde.call(e, alto), donde.call(d, alto)]), colores, PackedVector2Array())
