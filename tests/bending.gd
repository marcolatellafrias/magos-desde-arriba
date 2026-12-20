extends "res://tests/textos.gd"
func correr() -> void:
	create_timer(30.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	var O = load("res://scripts/opciones.gd"); var P = load("res://scripts/poderes.gd"); var X = load("res://scripts/experimentos.gd"); var G = load("res://scripts/mago.gd")
	ver(O.experimento == 1, "arranca en Bending"); O.ruta = "user://opciones_prueba.cfg"
	j = load("res://main.tscn").instantiate(); root.add_child(j); current_scene = j; await esperar(0.4)
	var m = j.mago; var c = m.conjuro; var antes = G.gemas.duplicate(); m.global_position = Vector3(0, 0, 4); m.destino = m.global_position; j.cursor_forzado = Vector3(0, 0, -6)
	tecla_de(KEY_X); ver(X.bending() and G.gemas == [F, V], "la X pone la rama: %s" % [G.gemas])
	ver(P.golpes([F, V, F, V]) == [[F, V], [F, V]] and P.golpes([F, F, F]) == [[F, F, F]] and P.golpes([V, F, V, V, F, F]) == [[V], [F, V, V], [F, F]], "cómo se parte la cadena")
	O.etapas = 1; O.no_falla = true; m.ajustar()
	var cargar := func(cad: Array): for p in cad: c.presionar(p); c.soltar(p)
	var sacar := func(n: String):
		var img := root.get_texture().get_image(); var k: float = img.get_width() / root.get_visible_rect().size.x; var p: Vector2 = j.camara.unproject_position(m.global_position + Vector3(0, 1, -2)) * k
		img.get_region(Rect2i(clampi(int(p.x) - 270, 0, img.get_width() - 540), clampi(int(p.y) - 250, 0, img.get_height() - 430), 540, 430)).save_png("user://f_%s.png" % n)
	var espera := func(t: float): var t0 := Time.get_ticks_msec(); while Time.get_ticks_msec() - t0 < t * 1000: c.tiempo = 0.0; await process_frame
	cargar.call([F, V, F, V]); await espera.call(0.6); ver(m.bolas._listas.size() == 2, "dos bolas girando"); await sacar.call("b_fvfv"); await foto("b_todo"); c.cortar()
	await process_frame; await process_frame; ver(m.bolas._listas.is_empty(), "al cortar se van")
	cargar.call([F, F, F, F]); await espera.call(0.6); ver(m.bolas._listas.size() == 1, "una grande"); await sacar.call("b_ffff"); c.cortar()
	cargar.call([V, F, F, V, V, F, V, F]); await espera.call(0.6); ver(m.bolas._listas.size() == 4, "mezcla: cuatro"); await sacar.call("b_mezcla")
	var orbes := [0]; j.child_entered_tree.connect(func(n): if n.get_script() == load("res://scripts/orbe.gd"): orbes[0] += 1)
	c.lanzar(); await process_frame; await process_frame; ver(orbes[0] == 1 and m.bolas._salen.size() == 3, "sale la primera, y las otras esperan"); await esperar(0.3); await sacar.call("b_sale")
	j.cursor_forzado = Vector3(8, 0, 4); cargar.call([F]); await esperar(0.5); ver(orbes[0] == 4, "salieron las cuatro: %d" % orbes[0]); ver(m.bolas._listas.size() == 1, "y mientras tanto se puede cargar otra"); c.cortar()
	m.global_position = Vector3(0, 0, 4); await esperar(0.2)
	tecla_de(KEY_X); ver(not X.bending() and G.gemas == antes, "vuelve al completo con los elementos de antes"); c.presionar(F); await process_frame; ver(m._orbes.get_child_count() >= 1, "y anda como siempre")
	print("fallas: ", fallas); quit()
