extends "res://tests/magia.gd"
## Las formas de ver el ritmo: la tecla, y una foto de cada una lejos, justo y manteniendo.
func correr() -> void:
	create_timer(25.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	var O = load("res://scripts/opciones.gd"); O.ruta = "user://opciones_prueba.cfg"
	j = load("res://main.tscn").instantiate(); root.add_child(j); current_scene = j
	await esperar(0.5); var m = j.mago; var c = m.conjuro; j.hud.ayuda = false; m.set_process(false); m.global_position = Vector3(0, 0, 4); m.destino = m.global_position
	var total: int = load("res://scripts/circulo.gd").ESTILOS.size(); O.circulo = total - 1
	for i in total:
		var k := InputEventKey.new(); k.physical_keycode = KEY_C; k.pressed = true; j._unhandled_input(k); ver(O.circulo == i, "la C pasa a %d" % i)
		for e in [[0, 0.5, "a"], [0, 0.97, "b"], [7, 0.55, "c"]]:
			c.cortar(); c.presionar(F); m._vaciar_orbes()
			if e[0] == 7: c.cortar(); c.presionar(7); m._vaciar_orbes()
			c.tiempo = c.periodo() * e[1]; m.circulo._golpe = 0.0; m.circulo._tinte = Color(1, 0.42, 0.1) if e[0] == 0 else Color(0.6, 0.85, 1.0)
			for q in 3: m.circulo.actualizar(c, m.global_position, 0.2); m.circulo._golpe = 0.0; await process_frame
			j.hud._textos.clear(); await process_frame; var img := root.get_texture().get_image(); var p: Vector2 = j.camara.unproject_position(m.global_position) * img.get_width() / root.get_visible_rect().size.x
			img.get_region(Rect2i(int(p.x) - 250, int(p.y) - 200, 500, 400)).save_png("user://f_k_%d%s.png" % [i, e[2]])
	print("fallas: ", fallas); quit()
