extends "res://tests/magia.gd"
## Elegir la variante tocando el recuadro, y los dos rayos de fuego. Sin peleas: el reloj del conjuro se mueve a mano.
func clic_en(p: Vector2) -> void:
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true; e.position = p; j._unhandled_input(e)
func correr() -> void:
	create_timer(25.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	j = load("res://main.tscn").instantiate(); root.add_child(j); current_scene = j
	j.set_process_unhandled_input(false); await esperar(0.4); var m = j.mago; var c = m.conjuro; var hud = j.hud; hud.ayuda = false
	m.global_position = Vector3(0, 0, 5); m.destino = m.global_position; j.cursor_forzado = Vector3(0, 0, -3)
	for modo in 4:
		clic_en(hud._carta(0).get_center()); ver(hud._abierta == 0, "abre el menú")
		if modo == 2: await process_frame; await process_frame; await foto("v_menu")
		clic_en(hud._opcion(0, modo).get_center()); ver(c.variante(F) == modo and hud._abierta == -1 and not c.activo(), "elige %d" % modo)
	# el de siempre y el anillo
	c.elegidas[F] = 0; c.presionar(F); ver(c.cadena == [F] and c.modo == 0, "bola: un toque y listo"); c.cortar()
	c.elegidas[F] = 1; c.presionar(F); c.tiempo = c.periodo(); c.soltar(F); ver(c.cadena == [F] and c.modo == 1, "anillo"); c.cortar()
	# el que crece solo
	c.elegidas[F] = 2; c.presionar(F); ver(c.rayo == 0.0, "espera antes de prender"); c.soltar(F); ver(not c.activo(), "soltar antes no castiga")
	var d0 = j.dummies[0]; d0.vida = 100.0; d0.global_position = Vector3(0, 0, 1)
	c.presionar(F); c.tiempo = c.periodo(); await esperar(0.5); ver(c.rayo > 1.0 and is_instance_valid(m._chorro), "se prende: %.1f" % c.rayo); ver(d0.vida < 100.0, "y quema: %.0f" % d0.vida); await foto("v_rayo")
	c.soltar(F); await process_frame; await process_frame; ver(not is_instance_valid(m._chorro), "soltar lo apaga")
	c.presionar(F); c.tiempo = c.periodo(); c.avanzar(0.01); c._prendido = 8.99; c.avanzar(0.05); ver(not c.activo() and m.bloqueo > 0.0, "si no lo soltás, explota"); m.bloqueo = 0.0; m.caido = 0.0; m.empuje = Vector3.ZERO; m.vida = 100.0; m.fuego = 0.0
	# a ritmo
	c.elegidas[F] = 3; c.presionar(F); c.tiempo = c.periodo(); c.avanzar(0.001); c.limite = 8
	for i in 6: c.tiempo = c.periodo(); c.lanzar()
	ver(is_equal_approx(c.rayo, 7.0), "seis clics perfectos: %.1f" % c.rayo); m.global_position = Vector3(0, 0, 5); await esperar(0.5); await foto("v_ritmo")
	c.tiempo = c.periodo() * 0.5; var r: float = c.rayo; c.lanzar(); ver(c.rayo < r - 0.9, "errar lo achica")
	c.tiempo = c.periodo(); c.presionar(V); ver(c.figura == V, "le sumo viento"); c.tiempo = c.periodo(); c.soltar(V); ver(c.cadena == [F, V] and c.rayo > 4.0, "y queda mezclado"); await esperar(0.15); await foto("v_mezcla")
	c.soltar(F); ver(not c.activo(), "se apaga")
	print("fallas: ", fallas); quit()
