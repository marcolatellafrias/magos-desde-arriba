class_name Mapa
## El mapita de abajo a la derecha: toda la arena, con las ruinas, los cofres, los magos y los bichos.
## Es chico y casi transparente: sirve para ubicarse. Pasando el mouse por una ruina dice cuál es.

const LADO := 150.0
const BORDE := 12.0
const ANCHO := LADO + BORDE * 2.0  # lo que les deja a los demás


static func caja(pantalla: Vector2) -> Rect2:
	return Rect2(pantalla - Vector2.ONE * (LADO + BORDE), Vector2.ONE * LADO)


static func _en(r: Rect2, donde: Vector3) -> Vector2:
	return r.get_center() + Vector2(donde.x, donde.z) * LADO / Juego.LADO


static func dibujar(lienzo: CanvasItem, j: Juego, pantalla: Vector2) -> void:
	var r := caja(pantalla)
	var k := LADO / Juego.LADO
	var claro := Color(0.8, 0.78, 0.72)
	lienzo.draw_rect(r, Color(0.05, 0.05, 0.09, 0.4))
	lienzo.draw_rect(r, Color(claro, 0.16), false, 1.0)
	for u in j.ruinas:
		var c := _en(r, u.global_position)
		var tenue := 0.75 if u.estado == Ruina.SUENA else 0.2 if u.estado == Ruina.SELLADA else 0.42
		if u.forma == Ruina.MENHIRES and not u is RuinaVida:
			for q in 10:
				lienzo.draw_circle(c + Vector2.from_angle(TAU * q / 10.0) * u.radio * k, 1.2, Color(claro, tenue))
		else:
			for q: float in u.radios():
				lienzo.draw_arc(c, q * k, 0, TAU, 32, Color(claro, tenue), 1.2, true)
		lienzo.draw_circle(c, 1.8, Color(claro, tenue))
	var altar := _en(r, Juego.ALTAR)
	lienzo.draw_line(altar - Vector2(3, 0), altar + Vector2(3, 0), Color(Poderes.COLORES[Poderes.VIDA], 0.5), 1.2)
	lienzo.draw_line(altar - Vector2(0, 3), altar + Vector2(0, 3), Color(Poderes.COLORES[Poderes.VIDA], 0.5), 1.2)
	for c in j.cofres:
		lienzo.draw_rect(Rect2(_en(r, c.global_position) - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.85, 0.65, 0.35, 0.5))
	for d in j.dummies:
		if d is Enemigo and not d.muerto and d.bando == 0:
			lienzo.draw_circle(_en(r, d.global_position), 1.7, Color(1, 0.35, 0.3, 0.8))
	for m: Mago in j.magos.values():
		var c := _en(r, m.global_position)
		if m == j.mago:
			lienzo.draw_circle(c, 3.2, Color(0, 0, 0, 0.6))
			lienzo.draw_circle(c, 2.4, Color.WHITE)
		else:
			lienzo.draw_circle(c, 2.0, Color(0.6, 0.8, 1.0, 0.35 if m.muerto else 0.85))


## La ruina que está debajo del mouse, o null.
static func cual(j: Juego, pantalla: Vector2, raton: Vector2) -> Ruina:
	var r := caja(pantalla)
	if r.has_point(raton):
		for u in j.ruinas:
			if _en(r, u.global_position).distance_to(raton) < maxf(7.0, u.radio * LADO / Juego.LADO):
				return u
	return null


static func zona(u: Ruina, pantalla: Vector2) -> Rect2:
	var lejos := u.radio * LADO / Juego.LADO
	return Rect2(_en(caja(pantalla), u.global_position), Vector2.ZERO).grow(lejos)
