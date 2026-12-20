extends "res://tests/ramas.gd"
## La barra de elementos: la tarjeta al pasar el mouse, y elegir la variante con un clic.
func abajo(n: String) -> void:
	if sin_ventana(): return
	await process_frame; await process_frame; var img := root.get_texture().get_image(); var h := img.get_height(); var w := img.get_width()
	img.get_region(Rect2i(0, h - int(h * 0.38), w, int(h * 0.38))).save_png("user://f_%s.png" % n)
func correr() -> void:
	create_timer(40.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	await empezar(); j.mover("R3"); await esperar(0.4); c.presionar(F); await esperar(0.1)
	j.hud.raton_forzado = j.hud._carta(1).get_center(); await esperar(0.4); ver(j.hud._encima == "e1", "el mouse encima lo ve"); await abajo("b0"); c.cortar()
	j.mover("R0"); j.hud.raton_forzado = Vector2(600, 200); j.mago.gemas.assign([0, 3, 7, 9]); await esperar(0.2); await abajo("b1")
	j.hud.clic(j.hud._carta(0).get_center()); ver(j.hud._abierta == 0, "con clic se elige la variante"); j.hud.clic(j.hud._opcion(0, 1).get_center()); ver(j.mago.variantes.get(0, 0) != 0, "y queda elegida")
	print("fallas: ", fallas); quit()
