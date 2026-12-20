extends "res://tests/magia.gd"
## Los gestos y el oído. El reloj del conjuro se mueve a mano.
func correr() -> void:
	create_timer(30.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	var O = load("res://scripts/opciones.gd"); O.ruta = "user://opciones_prueba.cfg"; var MC = load("res://scripts/mago_cuerpo.gd"); var SO = load("res://scripts/sonidos.gd")
	j = load("res://main.tscn").instantiate(); root.add_child(j); current_scene = j
	await esperar(0.5); var m = j.mago; var c = m.conjuro; j.hud.ayuda = false; m.global_position = Vector3(0, 0, 4); m.destino = m.global_position; j.cursor_forzado = Vector3(0, 0, 9)
	O.gesto = 0; O.oido = 0; O.circulo = 1
	for e in [[KEY_V, "oido", SO.SENIALES.size()], [KEY_B, "gesto", MC.GESTOS.size()]]:
		for i in e[2]: var k := InputEventKey.new(); k.physical_keycode = e[0]; k.pressed = true; j._unhandled_input(k); ver(O.get(e[1]) == (i + 1) % e[2], "%s pasa a %d" % [e[1], O.get(e[1])])
	# el oído: cuántos golpes suenan, y dónde
	var s = j.sonidos; m.set_process(false)
	for modo in [1, 2, 3, 4]:
		O.oido = modo; s._faltaba = INF; var turno: int = s._turno; var cuando := []; var aire := []
		for i in 24:
			var falta := 1.0 - i * 0.05; s.avisar([falta, 0], clampf(1.0 - falta, 0.0, 1.0)); aire.append(s._aire.volume_db)
			if s._turno != turno: cuando.append(snappedf(falta, 0.01)); turno = s._turno
		ver(cuando.size() == [0, 1, 0, 3, 0][modo] and (cuando.is_empty() or absf(cuando[-1]) < 0.06) and (aire[18] > -14.0 and aire[21] < -70.0) == (modo == 2), "%s: golpes en %s" % [SO.SENIALES[modo][0], cuando])
	O.oido = 4; m.set_process(true)
	# los gestos, en tres momentos
	for g in [1, 2, 3, 4]:
		O.gesto = g
		for e in [[0.1, "a"], [0.6, "b"], [0.97, "c"]]:
			c.cortar(); m._vaciar_orbes(); c.presionar(F); m.lado = 1.0; c.tiempo = 0.0
			for q in 14: c.tiempo = c.periodo() * e[0]; m.gesto_vale = 1.0; m.lado = 1.0; await process_frame
			j.hud._textos.clear(); await process_frame
			var img := root.get_texture().get_image(); var p: Vector2 = j.camara.unproject_position(m.global_position + Vector3.UP) * img.get_width() / root.get_visible_rect().size.x
			img.get_region(Rect2i(int(p.x) - 160, int(p.y) - 160, 320, 320)).save_png("user://f_g_%d%s.png" % [g, e[1]])
	print("fallas: ", fallas); quit()
