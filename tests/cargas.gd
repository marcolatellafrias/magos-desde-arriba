extends "res://tests/textos.gd"
func sacar(m, n: String) -> void:
	if sin_ventana(): return
	j.hud._textos.clear(); await process_frame; var img := root.get_texture().get_image(); var k: float = img.get_width() / root.get_visible_rect().size.x
	var p: Vector2 = j.camara.unproject_position(m.global_position + Vector3.UP) * k
	img.get_region(Rect2i(clampi(int(p.x) - 270, 0, img.get_width() - 540), clampi(int(p.y) - 230, 0, img.get_height() - 430), 540, 430)).save_png("user://f_%s.png" % n)
func correr() -> void:
	create_timer(45.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	var O = load("res://scripts/opciones.gd"); O.castiga = false; O.ruta = "user://opciones_prueba.cfg"
	j = load("res://main.tscn").instantiate(); root.add_child(j); current_scene = j
	await esperar(0.4); var m = j.mago; var c = m.conjuro; m.global_position = Vector3(0, 0, 4); m.destino = m.global_position; j.cursor_forzado = Vector3(3, 0, 5)
	O.etapas = 5; O.carga = 7; O.circulo = 1; tecla_de(KEY_N); tecla_de(KEY_M); ver(O.etapas == 0 and O.carga == 0, "N y M dan la vuelta")
	var cargar := func(n: int): c.cortar(); m._vaciar_orbes(); c.presionar(F); for i in n - 1: var q: int = [V, F, R][i % 3]; c.cadena.append(q); c.calidades.append(1); c.tiempo = 0.0; c.cerrada.emit(q, 1)
	var aguantar := func(t: float): var t0 := Time.get_ticks_msec(); while Time.get_ticks_msec() - t0 < t * 1000: c.tiempo = minf(c.tiempo, 0.4 * c.periodo()); await process_frame
	O.etapas = 5
	for k in 8: O.carga = k; cargar.call(4); await aguantar.call(0.7); await sacar(m, "c_%d" % k)
	c.cortar(); m._vaciar_orbes(); O.carga = 3; await esperar(0.3)
	for k in 6: O.etapas = k; cargar.call(5); await aguantar.call(1.3); await sacar(m, "e_%d" % k); c.cortar(); await esperar(0.5)
	ver(m.ascenso._gigante.values().all(func(g): return not g.visible), "al cortar se apaga todo")
	O.etapas = 2; O.carga = 1; tecla_de(KEY_H); await process_frame; await process_frame; await foto("t_h")
	print("fallas: ", fallas); quit()
