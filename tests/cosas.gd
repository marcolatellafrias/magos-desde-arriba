extends "res://tests/rondas.gd"
## Lo de la 0.7: cofres, ítems en el piso, inventario, pociones, herrería y lo que da la ropa.
var M
var I
func raton(p: Vector2, boton := 0, apretado := false) -> void:
	var e
	if boton == 0: e = InputEventMouseMotion.new()
	else: e = InputEventMouseButton.new(); e.button_index = boton; e.pressed = apretado
	e.position = p; e.global_position = p
	root.push_input(e, true); await process_frame
func arrastrar(a: Vector2, b: Vector2) -> void:
	await raton(a, 1, true); await raton(b); await raton(b, 1, false)
func celda(x: int, y: int) -> Vector2:
	var p = j.mochila; return p.position + Vector2(p.MARGEN + (x + 0.5) * p.CELDA, p.Y_GRILLA + (y + 0.5) * p.CELDA)
func lugar(l: String) -> Vector2: return j.mochila.position + j.mochila._caja(l).get_center()
func ir_a(u) -> void:
	j.cursor_forzado = u.global_position; await clic()
	for i in 400:
		if j._voy_a == null: break
		await physics_frame
	await esperar(0.1)
## Toca la faena con un desvío (en pulsos). Con `falla`, no toca nada.
func tocar_faena(desvio := 0.0, falla := false) -> void:
	var f = j.taller.faena
	while j.taller.faena == f and not f.lista:
		if not falla and f.va < f.notas.size() and f.ahora() >= f.notas[f.va].t + desvio:
			j.taller.tecla(f.notas[f.va].que == 0)
		await process_frame
func hacer(sale: String, desvio := 0.0, falla := false) -> void:
	var rs = j.taller._recetas()
	for i in rs.size():
		if rs[i].sale == sale:
			j.taller._elegida = i
			for t in rs[i].lleva: M.agregar(I.nuevo(t, rs[i].lleva[t]))
	j.taller.empezar(); await tocar_faena(desvio, falla)
func correr() -> void:
	j = load("res://main.tscn").instantiate()
	root.add_child(j); current_scene = j
	M = load("res://scripts/mochila.gd"); I = load("res://scripts/items.gd")
	await esperar(0.6)
	var m = j.mago
	# todo lo que nombra una receta existe, y todo tiene dibujo
	var mal := []
	for e in I.RECETAS: for r in I.RECETAS[e]: for t in r.lleva.keys() + [r.sale]: if t != "mejora" and not I.TIPOS.has(t): mal.append(t)
	for t in I.COMUNES + I.RAROS + I.POCIONES: if not I.TIPOS.has(t): mal.append(t)
	for t in I.TIPOS:
		var x = I.modelo(t); if x.find_children("*", "MeshInstance3D", true, false).is_empty(): mal.append(t)
		x.free()
	ver(mal.is_empty(), "los ítems cierran: %s" % [mal])
	# la foto de todos
	M.guardado.clear(); var k := 0
	if fotos:
		var caja := GridContainer.new(); caja.columns = 11; var fondo := ColorRect.new(); fondo.color = Color(0.1, 0.1, 0.14); fondo.size = Vector2(1280, 720)
		var capa := CanvasLayer.new(); capa.layer = 9; root.add_child(capa); capa.add_child(fondo); fondo.add_child(caja)
		for t in I.TIPOS:
			var tr := TextureRect.new(); tr.texture = j.mochila.iconos.foto(t); tr.custom_minimum_size = Vector2(110, 150); tr.expand_mode = 1; tr.stretch_mode = 5; caja.add_child(tr)
		await esperar(0.5); await foto("c_todos"); capa.queue_free()
	# el inventario
	var tecla_i := InputEventKey.new(); tecla_i.physical_keycode = KEY_I; tecla_i.pressed = true; root.push_input(tecla_i); await esperar(0.1)
	ver(j.mochila.visible, "la I lo abre")
	for x in [I.nuevo("menta", 3), I.nuevo("hongo", 2), I.nuevo("ojo"), I.nuevo("baston3"), I.nuevo("lana"), I.nuevo("liebre"), I.nuevo("brasa"), I.nuevo("perdon"), I.nuevo("curar", 2, 2), I.nuevo("bomba", 1, 3), I.nuevo("ambar", 4), I.nuevo("mandragora"), I.nuevo("ala")]: M.agregar(x)
	for q in [[celda(2, 0), "c_inventario"], [celda(3, 1), "c_tarjeta_baston"], [celda(2, 1), "c_tarjeta_pocion"], [celda(4, 0), "c_tarjeta_tunica"], [lugar("baston"), "c_tarjeta_puesto"]]: j.mochila.raton_forzado = q[0] - j.mochila.position; await esperar(0.4); await foto(q[1])
	j.mochila.raton_forzado = null
	var antes: int = M.guardado.size(); M.agregar(I.nuevo("menta")); ver(M.guardado.size() == antes and M.cuantos("menta") == 4, "los iguales se juntan")
	await arrastrar(celda(0, 0), celda(5, 6)); ver(M.en(5, 6).get("item", {}).get("t") == "menta" and M.en(0, 0).is_empty(), "se arrastra a otro lugar")
	var g = M.guardado.filter(func(x): return x.item.t == "lana")[0]
	await arrastrar(celda(g.x, g.y), lugar("tunica")); ver(M.puesto.tunica.t == "lana", "me pongo la túnica"); ver(M.cuantos("tunica0") == 1, "y la vieja queda guardada")
	g = M.guardado.filter(func(x): return x.item.t == "brasa")[0]
	await arrastrar(celda(g.x, g.y), lugar("collar")); ver(M.puesto.collar.is_empty() and M.cuantos("brasa") == 1, "el anillo no va de collar")
	for t in ["brasa", "liebre", "perdon", "baston3"]:
		g = M.guardado.filter(func(x): return x.item.t == t)[0]; await raton(celda(g.x, g.y), 2, true); await raton(celda(g.x, g.y), 2, false)
	ver(M.puesto.anillo.t == "brasa" and M.puesto.botas.t == "liebre" and M.puesto.baston.t == "baston3" and m.gemas.size() == 4, "con clic derecho también: %s" % [m.gemas])
	for t in ["tiara", "alero", "astas"]: M.agregar(I.nuevo(t))
	for t in ["tiara", "astas", "alero"]: g = M.guardado.filter(func(x): return x.item.t == t)[0]; M.sacar(g); M.agregar(M.vestir(g.item)); await esperar(0.1); ver(m._sombreros[t].visible and not m._sombreros["sombrero0"].visible, "se ve %s" % t); await cerca("c_" + t)
	# los lugares de cadena
	M.sin_tope = false; m.ajustar(); ver(m.conjuro.limite == 8, "con lo mejor, ocho: %d" % m.conjuro.limite)
	m._al_lanzar([0], 1.0, 1, false, 0); m.global_position = Vector3(0, 0, 5); m.destino = m.global_position
	# me vuelan el bastón
	m._a_salvo = 0.0; m.vida = 100.0; m.recibir(5.0, Vector3(16, 4, 0), 0, 0.0, 0, 1.0, 0.0); await esperar(0.2)
	ver(M.puesto.baston.is_empty() and j.tirados.size() == 1 and m.conjuro.limite == 4 and m.conjuro.lento < 0.8 and m._baston.get_child_count() == 0, "un golpe me vuela el bastón: %d, %.2f" % [m.conjuro.limite, m.conjuro.lento])
	await esperar(1.2); j.mochila.hide(); await foto("c_sin_baston"); j.mochila.show()
	var tir = j.tirados.values()[0]; ver(tir.global_position.distance_to(m.global_position) > 1.2, "queda lejos: %.1f" % tir.global_position.distance_to(m.global_position))
	var sobre: Vector3 = tir.global_position; j.hechizos._agarrar(1, sobre, load("res://scripts/golpe.gd").con([2], 1.0)); await esperar(1.0)
	ver(M.puesto.baston.get("t") == "baston3" and j.tirados.is_empty() and m.conjuro.limite == 8 and is_equal_approx(m.conjuro.lento, 1.0), "la telequinesis me lo trae y lo agarro")
	m.vida = 100.0; m.caido = 0.0; m.empuje = Vector3.ZERO; m._a_salvo = 0.0; m.recibir(5.0, Vector3(5, 1, 0), 0, 0.0, 0, 1.0, 0.0); ver(not M.puesto.baston.is_empty(), "uno flojo, no"); await esperar(0.5)
	# el tope: con fuego mantenido y lleno, sigue prendido
	var cj = m.conjuro; cj.cortar(); cj.limite = 3; cj.elegidas[0] = 1; cj.presionar(0); cj.tiempo = cj.periodo(); cj.soltar(0); ver(cj.modo == 1 and cj.cadena.size() == 1, "anillo prendido")
	for i in 5: cj.tiempo = cj.periodo(); cj.presionar(0); cj.soltar(0)
	ver(cj.cadena == [0, 0, 0], "lleno, se sostiene sin crecer: %s" % [cj.cadena]); await esperar(0.1); await foto("c_lugares"); cj.cortar(); m._vaciar_orbes(); m.ajustar()
	await raton(lugar("baston")); await esperar(0.2); await foto("c_puesto")
	m.global_position = Vector3(0, 0, 5); m.destino = m.global_position; await esperar(0.5)
	# tirar y juntar
	g = M.en(5, 6); j.cursor_forzado = m.global_position + Vector3(2, 0, -2); await arrastrar(celda(5, 6), Vector2(500, 300)); await esperar(0.8)
	ver(j.tirados.size() == 1 and M.cuantos("menta") == 0, "lo suelto en el mundo y queda ahí"); await foto("c_tirado")
	await ir_a(j.tirados.values()[0]); ver(j.tirados.is_empty() and M.cuantos("menta") == 4, "y lo vuelvo a juntar")
	j.mochila.hide(); await cerca("c_ropa"); m.global_position = Vector3.ZERO; m.destino = Vector3.ZERO; await esperar(0.5); await cerca("c_ropa")
	# la ropa hace algo
	m._a_salvo = 0.0; m.vida = 100.0; m.recibir(40.0, Vector3.ZERO, 0, 0.0, 0, 1.0, 0.0); ver(is_equal_approx(m.vida, 70.0), "la lana protege: %.0f" % m.vida)
	ver(is_equal_approx(M.potencia(0), 1.35) and is_equal_approx(M.potencia(3), 1.0), "el anillo de brasa es para el fuego")
	m.caido = 0.0; m.empuje = Vector3.ZERO; m.destino = Vector3(0, 0, 8); await esperar(0.5); var v: float = m.velocity.length(); ver(v > 7.0, "las botas corren: %.1f" % v)
	m.vida = 100.0; m._al_pifiar([0, 0, 0, 0, 0], "prueba"); ver(m.vida == 100.0 and not m.muerto, "el collar perdona"); m.bloqueo = 0.0
	m._al_pifiar([0, 0, 0, 0, 0], "prueba"); ver(m.vida < 60.0, "pero una sola vez: %.0f" % m.vida); await esperar(2.5); m.fuego = 0.0
	# pociones
	m.vida = 20.0; m.tomar(M.pocion("curar")); ver(m.vida >= 80.0, "la de vida cura: %.0f" % m.vida); M.agregar(I.nuevo("prisa", 1, 3)); m.tomar(M.pocion("prisa")); ver(m.prisa > 29.0 and M.cuantos("prisa") == 0, "la de prisa dura")
	m.conjuro.cortar(); j.cursor_forzado = Vector3(0, 0, -4); m.global_position = Vector3(0, 0, 5); m.destino = m.global_position; m.mira = j.cursor_forzado; m.tomar(M.pocion("bomba")); await esperar(0.05); ver(puestos("orbe").size() == 1, "el frasco de fuego se tira"); await esperar(1.2)
	# cofres
	m.caido = 0.0; m.empuje = Vector3.ZERO; m.prisa = 0.0; m.vida = 100.0; m.fuego = 0.0
	m.global_position = Vector3(8, 0, -9); m.destino = m.global_position; await esperar(0.6)
	var c = j.cofres[1]; await ir_a(c); ver(c.abierto and j.tirados.size() >= 3, "el cofre se abre y tira cosas: %d" % j.tirados.size()); await esperar(0.7); j.cursor_forzado = j.tirados.values()[0].global_position; await esperar(0.4); await foto("c_cofre")
	var habia: int = j.tirados.size(); await ir_a(j.tirados.values()[0]); ver(j.tirados.size() == habia - 1, "junto una"); c._falta = 0.0; await esperar(0.1); ver(not c.abierto, "se vuelve a llenar")
	# el caldero
	M.guardado.clear(); m.global_position = Vector3(-9, 0, 3); m.destino = m.global_position; await esperar(0.6)
	var est = get_nodes_in_group("usable").filter(func(x): return x.get("cual") != null); await foto("c_caldero_lejos")
	await ir_a(est[0]); ver(j.taller.visible, "el caldero abre"); await esperar(0.2); await foto("c_recetas"); j.mochila.show(); await esperar(0.3); await foto("c_recetas_y_mochila"); ver(not Rect2(j.taller.position, j.taller.size).intersects(Rect2(j.mochila.position, j.mochila.size)), "el taller y el inventario no se tapan"); j.mochila.hide()
	var sacame := func(): await esperar(3.2); await foto("c_faena")
	sacame.call(); await hacer("revivir"); ver(M.pocion("revivir").get("item", {}).get("q") == 3, "perfecta: %s" % [M.guardado.map(func(x): return x.item)]); await esperar(0.1); await foto("c_salio")
	await hacer("curar", 0.17); ver(M.pocion("curar").get("item", {}).get("q") == 2, "buena: %s" % [M.guardado.map(func(x): return x.item)])
	ver(M.cuantos("menta") == 0 and M.cuantos("hongo") == 0, "gasta lo que lleva")
	m._perdon = 99.0; await hacer("calma", 0.0, true); ver(m.bebe > 0.0 and not j.taller.visible and M.cuantos("calma") == 0, "si sale mal, quedás bebé"); await esperar(2.5); m.bebe = 0.01
	# el yunque
	m.global_position = Vector3(9.5, 0, 3); m.destino = m.global_position; m.bloqueo = 0.0; m.caido = 0.0; await esperar(0.6)
	await ir_a(est[1]); ver(j.taller.visible and j.taller.estacion.cual == "yunque", "el yunque abre"); sacame.call(); await hacer("mejora"); ver(M.puesto.baston.get("m", 0) == 3 and is_equal_approx(M.potencia(1), 1.24), "mejora el bastón: %s" % M.puesto.baston)
	await hacer("baston2", 0.17); ver(M.guardado.any(func(x): return x.item.t == "baston2" and x.item.m == 1), "hace un cayado")
	m.destino = Vector3(0, 0, 3); await esperar(1.0); ver(not j.taller.visible, "al irse se cierra")
	# los bichos dejan cosas
	for t in j.tirados.keys(): j.pasar("tomado", [t, 0])
	for i in 4: var b = bicho(2, Vector3(i * 2.0 - 3, 0.1, -3)); await esperar(0.1); b.recibir(9999.0, Vector3.ZERO, 0, 2.0)
	await esperar(0.3); ver(j.tirados.size() == 4, "los ogros dejan algo: %d" % j.tirados.size())
	# mochila llena
	M.guardado.clear(); while M.agregar(I.nuevo("lana")): pass
	while M.agregar(I.nuevo("brasa")): pass
	ver(not M.hay_lugar(I.nuevo("menta")) and M.guardado.size() == 15, "se llena: %d" % M.guardado.size())
	print("fallas: ", fallas)
	quit()
func cerca(n: String) -> void:
	if not fotos: return
	var sv := SubViewport.new(); sv.size = Vector2i(420, 420); sv.world_3d = root.world_3d; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new(); cam.fov = 30; sv.add_child(cam); root.add_child(sv)
	cam.look_at_from_position(j.mago.global_position + Vector3(2, 2.6, 4), j.mago.global_position + Vector3.UP)
	for i in 3: await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png("user://f_%s.png" % n); sv.queue_free()
