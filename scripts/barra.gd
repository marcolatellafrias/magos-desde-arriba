class_name Barra
## Los elementos que tenés, abajo: un círculo oscuro con su signo, el mismo que está tallado en las
## ruinas. El nombre y lo que hace salen al pasar el mouse (ver Tarjeta).

const LADO := 56.0
const ENTRE := 14.0
const LETRA := 16.0  # lo que ocupa la tecla, abajo del signo
const ABAJO := 10.0
const OSCURO := Color(0.05, 0.05, 0.09)


## Dónde va el de ese lugar, sin la tecla. `medio` es el centro que deja libre el inventario.
static func lugar(i: int, cuantos: int, medio: float, pantalla: Vector2) -> Rect2:
	var largo := cuantos * LADO + (cuantos - 1) * ENTRE
	return Rect2(medio - largo / 2.0 + i * (LADO + ENTRE), pantalla.y - ABAJO - LETRA - LADO, LADO, LADO)


## `va`: si ahora se puede tocar. `golpe`: de 1 a 0, recién tocado. `encima`: tiene el mouse.
static func dibujar(lienzo: CanvasItem, r: Rect2, poder: int, va: bool, golpe: float, encima: bool) -> void:
	var c := r.get_center()
	var color: Color = Poderes.COLORES[poder] if poder != -1 and va else Color(0.42, 0.42, 0.47)
	var claro := color.lerp(Color.WHITE, maxf(golpe * 0.8, 0.25 if encima else 0.0))
	var medio := LADO / 2.0 * (1.0 + golpe * 0.1)
	lienzo.draw_circle(c, medio, Color(OSCURO.lerp(color, golpe * 0.45), 0.82), true, -1.0, true)
	signo(lienzo, c, medio * 1.02, poder, claro, 2.5)


## El signo de un elemento. Con `sombra` se lee arriba de cualquier cosa.
static func signo(lienzo: CanvasItem, donde: Vector2, tam: float, poder: int, color: Color, grueso: float, sombra := false) -> void:
	if poder == -1:
		return
	for pasada: int in [1, 0] if sombra else [0]:
		for l in Pesebre.lineas(poder):
			var puntos := PackedVector2Array()
			for q in l:
				puntos.append(donde + Vector2(q.x, -q.y) * tam)
			var con := Color(0, 0, 0, 0.6) if pasada == 1 else color
			var g: float = grueso + 3.5 * pasada
			lienzo.draw_polyline(puntos, con, g, true)
			for q: Vector2 in [puntos[0], puntos[-1]]:  # las puntas, redondas
				lienzo.draw_circle(q, g / 2.0, con)
