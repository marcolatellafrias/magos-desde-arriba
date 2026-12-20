class_name Texturas
extends RefCounted
## Texturas chiquitas hechas por código, con pocos niveles y tramado, como las de PlayStation.
## Las que dicen "4 cuadros" son tiras horizontales: variantes o una animación.

const TRAMA := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

static var _hechas := {}
static var _ruido: FastNoiseLite


static func dar(nombre: String) -> Texture2D:
	if not _hechas.has(nombre):
		_hechas[nombre] = _hacer(nombre)
	return _hechas[nombre]


static func _hacer(nombre: String) -> Texture2D:
	if _ruido == null:
		_ruido = FastNoiseLite.new()
		_ruido.frequency = 1.0
		_ruido.fractal_octaves = 3
	match nombre:
		"ruido":
			var n := FastNoiseLite.new()
			n.frequency = 0.05
			return ImageTexture.create_from_image(n.get_seamless_image(128, 128))
		"bocanada":  # humo, polvo y aire (4 cuadros: se deshilacha)
			return _tira(32, func(p: Vector2, c: int) -> Color:
				var n := _ruido.get_noise_3d(p.x * 1.3, p.y * 1.3, c * 5.0)
				var a := smoothstep(0.95, 0.25 + c * 0.08, p.length() + n * (0.55 + c * 0.12))
				var luz := clampf(0.82 - p.y * 0.28 + n * 0.3, 0.4, 1.0)
				return Color(luz, luz, luz, a))
		"llama":  # 4 cuadros: del fogonazo al jirón
			return _tira(32, func(p: Vector2, c: int) -> Color:
				var n := _ruido.get_noise_3d(p.x * 1.5, p.y * 1.5, c * 3.0)
				var q := clampf(1.25 - p.length() * 1.2 - n * 1.1 - c * 0.17, 0.0, 1.0)
				return Color(1.0, clampf(q * 1.7, 0.25, 1.0), clampf(q * 1.6 - 0.6, 0.0, 1.0), smoothstep(0.05, 0.4, q)))
		"lengua":  # como la llama, sin color: el que la usa le pone el suyo
			return _tira(32, func(p: Vector2, c: int) -> Color:
				var n := _ruido.get_noise_3d(p.x * 1.5, p.y * 1.5, c * 3.0)
				var q := clampf(1.25 - p.length() * 1.2 - n * 1.1 - c * 0.17, 0.0, 1.0)
				var v := clampf(0.45 + q * 0.8, 0.0, 1.0)
				return Color(v, v, v, smoothstep(0.05, 0.5, q)))
		"brillo":
			return _pintar(64, 64, func(p: Vector2) -> Color:
				return Color(1, 1, 1, pow(clampf(1.0 - p.length(), 0.0, 1.0), 1.7)), 24.0)
		"chispa":
			return _pintar(8, 32, func(p: Vector2) -> Color:
				return Color(1, 1, 1, clampf(1.0 - absf(p.x) - absf(p.y) * 0.8, 0.0, 1.0) * 1.6))
		"filo":  # a lo ancho de un rayo
			return _pintar(16, 4, func(p: Vector2) -> Color:
				return Color(1, 1, 1, pow(1.0 - absf(p.x), 2.0)))
		"rayito":  # 4 variantes
			return _tira(32, func(p: Vector2, c: int) -> Color:
				var eje := _ruido.get_noise_2d(p.y * 2.2, c * 9.0) * 0.9
				var rama := eje + (p.y + 0.1) * 0.8 if p.y > -0.1 else 9.0
				var d := minf(absf(p.x - eje), absf(p.x - rama) * 1.6)
				return Color(1, 1, 1, clampf(1.0 - d * 7.0, 0.0, 1.0) * smoothstep(1.0, 0.7, absf(p.y))))
		"remolino":
			return _pintar(32, 32, func(p: Vector2) -> Color:
				var r := p.length()
				var brazo := sin(p.angle() * 2.0 + r * 7.0) * 0.5 + 0.5
				return Color(1, 1, 1, pow(brazo, 2.0) * smoothstep(1.0, 0.6, r) * smoothstep(0.05, 0.35, r)))
		"gota":
			return _pintar(8, 8, func(p: Vector2) -> Color:
				var luz := 1.0 if p.x + p.y > -0.5 else 1.6
				return Color(luz, luz, luz, 1.0 if p.length() < 0.85 else 0.0))
		"mancha":  # salpicadura de sangre, 4 variantes
			return _tira(32, func(p: Vector2, c: int) -> Color:
				var a := p.angle()
				var borde := 0.5 + _ruido.get_noise_3d(cos(a) * 0.7, sin(a) * 0.7, c * 7.0) * 0.75
				var gotas := _ruido.get_noise_3d(p.x * 2.6, p.y * 2.6, c * 4.0)
				var hay := p.length() < borde or (gotas > 0.3 and p.length() < 0.95)
				var luz := 0.75 + 0.25 * _ruido.get_noise_2d(p.x * 3.0, p.y * 3.0 + c)
				return Color(luz, luz, luz, 1.0 if hay else 0.0))
		"quemado":
			return _pintar(64, 64, func(p: Vector2) -> Color:
				var n := _ruido.get_noise_2d(p.x * 2.5, p.y * 2.5)
				return Color(1, 1, 1, smoothstep(0.95, 0.2, p.length() + n * 0.5)), 12.0)
		"piedra":
			return _pintar(32, 32, func(p: Vector2) -> Color:
				var luz := 0.72 + 0.5 * _ruido.get_noise_2d(p.x * 3.0, p.y * 3.0)
				return Color(luz, luz, luz, 1.0))
		"tela":  # trama gastada; va multiplicando al color
			return _pintar(32, 32, func(p: Vector2) -> Color:
				var hebra := 0.06 * sin(p.x * 25.0) + 0.04 * sin(p.y * 50.0)
				var luz := 0.86 + hebra + 0.3 * _ruido.get_noise_2d(p.x * 2.0, p.y * 1.2)
				return Color(luz, luz, luz, 1.0))
		"runas":
			return _runas()
	push_error("No hay textura " + nombre)
	return null


static func _tira(lado: int, color: Callable) -> Texture2D:
	var img := Image.create(lado * 4, lado, false, Image.FORMAT_RGBA8)
	for c in 4:
		_llenar(img, c * lado, lado, lado, func(p: Vector2) -> Color: return color.call(p, c))
	return ImageTexture.create_from_image(img)


static func _pintar(ancho: int, alto: int, color: Callable, niveles := 6.0) -> Texture2D:
	var img := Image.create(ancho, alto, false, Image.FORMAT_RGBA8)
	_llenar(img, 0, ancho, alto, color, niveles)
	return ImageTexture.create_from_image(img)


## `color` recibe el punto de -1 a 1. Pocos niveles, y la trama rellena los pasos.
static func _llenar(img: Image, x0: int, ancho: int, alto: int, color: Callable, niveles := 6.0) -> void:
	for y in alto:
		for x in ancho:
			var p := Vector2((x + 0.5) / ancho, (y + 0.5) / alto) * 2.0 - Vector2.ONE
			var c: Color = color.call(p)
			var trama: float = (TRAMA[(y % 4) * 4 + x % 4] + 0.5) / 16.0
			c.a = floorf(clampf(c.a, 0.0, 1.0) * niveles + trama) / niveles
			for i in 3:
				c[i] = floorf(clampf(c[i], 0.0, 1.0) * 12.0 + trama) / 12.0
			img.set_pixel(x0 + x, y, c)


## Una tira de signos inventados, para el círculo del piso.
static func _runas() -> Texture2D:
	var img := Image.create(320, 10, false, Image.FORMAT_RGBA8)
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	for s in 20:
		var x0 := s * 16 + 4
		for trazo in 4:
			var de := Vector2i(azar.randi_range(0, 2) * 3 + x0, azar.randi_range(0, 2) * 3 + 1)
			var dir: Vector2i = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, -1)][azar.randi_range(0, 3)]
			for k in azar.randi_range(3, 6):
				var q := de + dir * k
				if q.x >= x0 and q.x < x0 + 8 and q.y >= 1 and q.y < 9:
					img.set_pixel(q.x, q.y, Color.WHITE)
					img.set_pixel(q.x + 1, q.y, Color.WHITE)
	return ImageTexture.create_from_image(img)
