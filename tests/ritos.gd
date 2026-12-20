extends "res://tests/ramas.gd"
## Los altares: se juega un pedazo de cada uno, y fotos.
func clic_en(r, p: Vector2) -> void: j.cursor_forzado = r.global_position + Vector3(p.x, 0, p.y)
## Clic izquierdo.
func boton() -> void:
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true; e.position = Vector2(640, 60); j._unhandled_input(e)
## Dibuja los sellos con el mouse, temblando un poco.
func dibujar(r, rondas: int, foto_en := "") -> void:
	while r.estado == 1 and r.ronda < rondas:
		while r.estado == 1 and (r._viendo > 0.0 or r._pausa > 0.0): await process_frame
		var va: int = r.ronda; var lineas: Array = r._s.lineas.duplicate()
		for l in lineas:
			clic_en(r, l[0].rotated(-r._giro)); boton()
			for p in load("res://scripts/sello.gd").repartir(l, 0.2):
				if r.estado != 1 or r.ronda != va: break
				clic_en(r, (p + Vector2(randf_range(-0.12, 0.12), randf_range(-0.12, 0.12))).rotated(-r._giro)); await process_frame
			for q in 12: if r.ronda == va: await process_frame
			r._soltar_pluma()
			if foto_en != "" and l == lineas[mini(1, lineas.size() - 1)] and va == 0: await foto(foto_en)
		await process_frame
		if r.ronda == va: break
func ir_a(k: int, sangre := 0):
	X.valores = {4: [k, sangre, 0, 0]}; j.mover("R4"); await esperar(0.4); var r = j.ruinas[0]; ir(r.global_position + Vector3(0.6, 0, 1.2)); clic_en(r, r._s.lineas[0][0] if k < 4 else Vector2.ZERO); await esperar(1.5); return r
func correr() -> void:
	create_timer(110.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	await empezar(); Op.no_falla = true
	var r = await ir_a(0); await foto("a0"); boton(); r._soltar_pluma(); ver(r.estado == 1, "a mano: empieza con un clic"); await dibujar(r, 1, "a1"); await esperar(0.5); await foto("a2"); ver(r.ronda == 1, "un sello"); var q: float = r._queda; await esperar(1.2); await dibujar(r, 3); ver(r.estado == 3 and not j.magos[99].muerto and r._queda < q, "entero, y con la misma sangre: queda %.1f de %.1f" % [r._queda, r._plazo])
	r = await ir_a(0, 1); ver(r._cuencos.size() == 2, "con cuencos"); boton(); r._soltar_pluma(); await dibujar(r, 1, "a3"); ver(r._cuencos.is_empty(), "y los junté"); r._queda = 0.1; await esperar(1.6); ver(r.estado == 3 and j.magos[99].vida_max < 90.0, "sin sangre, vuelve como esté: %d" % j.magos[99].vida_max)
	r = await ir_a(1); boton(); await esperar(1.6); ver(r.estado == 1 and r._viendo > 0.0, "de memoria: lo muestra"); while r._viendo > 0.0: await process_frame
	await dibujar(r, 1); ver(r.ronda == 1, "y lo repito")
	r = await ir_a(2); boton(); r._soltar_pluma(); await dibujar(r, 1, "a4"); await esperar(0.3); await foto("a5"); ver(r.ronda == 1, "espejo")
	r = await ir_a(3); boton(); r._soltar_pluma(); await dibujar(r, 1, "a6"); ver(r.ronda == 1, "gira: %.1f" % r._giro)
	r = await ir_a(4); await rezar(r, 5); await foto("a7"); r.decidir(1, ["erra", 5]); ver(r._primera() == 2 and r.estado == 1, "tres, cuatro, cinco: errar vuelve tres atrás")
	r = await ir_a(5); m.apretar_poder(0); m.soltar_poder(0); var tope := Time.get_ticks_msec() + 9000
	while r.estado == 1 and r.ronda == 0 and r._quemadas.size() < 4 and Time.get_ticks_msec() < tope:
		if r._corre == -1: m.apretar_poder(0)
		await process_frame
	ver(r._quemadas.size() >= 3, "sin repetir: %d" % r._quemadas.size()); await foto("a8")
	print("fallas: ", fallas); quit()
