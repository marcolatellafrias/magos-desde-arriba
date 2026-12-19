extends "res://tests/muertes.gd"
## Lo de la 0.6: toque o mantener, el anillo, la curación alrededor, la luz, la planta y los levantados.
const VI := 9
const L := 10
const PL := 11
const N := 12
## Mantiene el primero, y cierra el eslabón en el pulso.
func mantener(p: int, n := "") -> void:
	var c = j.mago.conjuro
	await tecla(p)
	while c.tiempo < c.periodo() * 0.6: await process_frame
	if n != "": await foto(n)
	while c.tiempo < c.periodo(): await process_frame
	await tecla(p, false)
func quieto(tipo: int, donde: Vector3, vida := 1e6):
	var b = bicho(tipo, donde); b.vida = vida; b.set_physics_process(false); return b
func correr() -> void:
	j = load("res://main.tscn").instantiate()
	root.add_child(j); current_scene = j
	j.set_process_unhandled_input(false)
	await esperar(0.6)
	var m = j.mago; var c = m.conjuro
	# toque o mantener
	await vaciar(); await figura(F); ver(c.cadena == [F] and c.modo == 0, "un toque: bola")
	await vaciar(); await mantener(F, "w_mantiene"); ver(c.cadena == [F] and c.modo == 1, "mantener: anillo %s %d" % [c.cadena, c.modo])
	await vaciar(); await tecla(F); await esperar(c.periodo()); await tecla(V); ver(c.modo == 0 and c.cadena == [F] and c.figura == V, "apretar otra tecla resuelve la duda"); c.cortar()
	await vaciar(); await tecla(F); await esperar(1.4); ver(c.cadena.is_empty() and m.bloqueo > -0.5, "si no soltás, pifia"); await tecla(F, false)
	await vaciar(); await figura(F); await hasta_pulso(); await tecla(F); ver(not c.duda and c.cadena == [F, F], "mantener sólo cuenta en el primero"); await tecla(F, false)
	await vaciar(); await figura(V); ver(c.cadena == [V] and c.modo == 0, "los demás, como siempre")
	for p in [L, PL, N]:
		await vaciar(); await cadena_sin(p); ver(c.cadena == [p], "figura de %d" % p)
	await vaciar(); await figura(L); await hasta_pulso(); await figura(F); await foto("w_hud"); ver(c.cadena == [L, F], "la luz se mezcla")
	# anillo
	await vaciar(); var b = quieto(0, Vector3(3.1, 0.1, 5)); await mantener(F); await esperar(0.1)
	for i in 4: await hasta_pulso(); await tecla(F); await tecla(F, false)
	ver(c.cadena.size() == 5 and m._anillo._bolas.size() == 6, "seis bolas"); await foto("w_anillo"); await esperar(0.3)
	ver(b.vida < 1e6 - 40 and b.fuego > 0, "el anillo quema: %.0f" % (1e6 - b.vida))
	await hasta_pulso(); await figura(R); await esperar(0.15); await foto("w_anillo_r"); await hasta_pulso(); await clic(); await esperar(0.12); await foto("w_suelta")
	ver(puestos("orbe").size() >= 5 and m._anillo == null, "salen disparadas: %d" % puestos("orbe").size()); await esperar(1.0)
	# curación alrededor
	await vaciar(); j.oleadas.alternar(); j.oleadas.calma = 99.0; var a = j.magos[99]; a.set_process(false)
	a.global_position = Vector3(2.5, 0, 5); a.destino = a.global_position; a.vida = 30.0; m.vida = 50.0
	await mantener(VI); await esperar(0.1)
	for i in 3: await hasta_pulso(); await tecla(VI); await tecla(VI, false)
	await esperar(0.05); await foto("w_aura"); ver(a.vida > 60 and m.vida > 80, "cura a los dos: %.0f %.0f" % [a.vida, m.vida])
	a._a_salvo = 0.0; a._perder_vida(999, Vector3.ZERO, 0, 2.0); await esperar(0.1)
	for i in 3:
		await hasta_pulso(); await tecla(VI); await tecla(VI, false); await esperar(0.1)
		if a.muerto: await foto("w_junta")
	await hasta_pulso(); await clic(); await esperar(0.2); ver(not a.muerto, "y lo levanta: %.0f" % a.vida)
	j.oleadas.alternar(); await esperar(0.4)
	# luz
	await vaciar(); b = quieto(0, Vector3(0, 0.1, -2)); var b2 = quieto(1, Vector3(0, 0.1, -6)); tirar([L, L, L]); await esperar(0.5); await foto("w_haz")
	ver(b.vida < 1e6 - 5 and b2.vida < 1e6 - 5 and b.ciego > 0, "atraviesa y encandila")
	j.cursor_forzado = Vector3(8, 0, 5); await esperar(0.35); await foto("w_haz_gira"); ver(puestos("haz").size() == 1 and puestos("haz")[0].dir.x < 0.95, "gira despacio"); await esperar(2.5); ver(puestos("haz").is_empty(), "se termina")
	print("   daño del haz de 3: ", 1e6 - b.vida)
	await vaciar(); b = quieto(0, Vector3(0, 0.1, -4)); tirar_en([H, H], Vector3(0, 0, 1)); await esperar(0.5); tirar([L, F, F]); await esperar(0.5); await foto("w_haz_pared"); ver(b.vida == 1e6, "la pared lo para")
	await vaciar(); tirar([L, F, L, R, L, V]); await esperar(0.4); await foto("w_haz_tres"); ver(puestos("haz").size() >= 2, "varios haces: %d" % puestos("haz").size()); await esperar(1.5)
	await vaciar(); b = bicho(1, Vector3(0, 0.1, 1)); b.vida = 1e6; tirar([F, L, L]); await esperar(0.5); ver(b.ciego > 0, "de agregado encandila"); await cerca("w_ciego")
	# planta
	await vaciar(); b = bicho(0, Vector3(0, 0.1, -1)); b.vida = 1e6; tirar_en([H], Vector3(0, 0, 2)); await esperar(0.4); tirar([PL, PL, PL]); await esperar(0.45); await foto("w_raices"); await esperar(0.1)
	var z0: Vector3 = b.global_position; ver(b.raiz > 0, "lo clavan, por abajo de la pared"); await esperar(0.5); await cerca("w_clavado"); ver(b.global_position.distance_to(z0) < 0.25, "no camina: %.2f" % b.global_position.distance_to(z0))
	await vaciar(); m.recibir(1.0, Vector3.ZERO, 1, 0.0, -1, 1.0, 0.0, 2.0, 1.0); m.destino = Vector3(6, 0, 5); await esperar(0.5); await foto("w_mago_ciego"); ver(m.global_position.x < 0.3, "el mago clavado tampoco"); await esperar(2.0); ver(m.global_position.x > 1.0, "y después sí")
	# muertes
	for con in [L, PL]:
		for f in [2.0, 5.0, 8.0]:
			b = await matar(con, f); await esperar(0.3 if f > 3 else 0.5); await cerca("k_%d_%d_a" % [con, f]); await esperar(1.3); await cerca("k_%d_%d_b" % [con, f])
	await matar(PL, 2.0); await esperar(1.0); tirar_en([V], Vector3(0, 0, 0)); await esperar(0.6); tirar_en([P, P, P, P], Vector3(0, 0, 0)); await esperar(0.8); ver(cadaveres().is_empty(), "el arbolito se tala")
	# necromancia
	await vaciar(); for x in cadaveres(): x.free()
	j.restos.clear(); tirar([N]); await esperar(0.2); ver(j.dummies.all(func(x): return x.bando == 0), "sin muertos, nada"); await foto("w_sin")
	for k in 3:
		b = bicho([0, 1, 0][k], Vector3(k * 1.5 - 1.5, 0.1, -1)); await esperar(0.05); b.recibir(999.0, Vector3(0, 2, -2), V, [2.0, 2.0, 5.0][k])
	b = quieto(0, Vector3(4, 0.1, -3)); b.recibir(999.0, Vector3.ZERO, F, 9.0)
	await esperar(1.2); ver(j.restos.size() == 3, "tres para levantar: %d" % j.restos.size())
	tirar([N, N, N, N]); await esperar(0.5); var z = j.dummies.filter(func(x): return x.bando == 1 and not x.muerto)
	for x in z: x.set_physics_process(true)
	ver(z.size() == 3, "se levantan: %d" % z.size()); ver(cadaveres().is_empty(), "y los cuerpos no quedan"); await foto("w_zombis"); await esperar(0.6); await cerca("w_zombi")
	var o = bicho(2, Vector3(0, 0.1, -5)); await esperar(0.2); var v0: float = o.vida; await esperar(2.2); await foto("w_pelean"); ver(o.vida < v0, "pelean: %.0f de %.0f" % [o.vida, v0])
	var antes: float = z[0].vida; var vivos = z.filter(func(x): return not x.muerto); print("   quedan ", vivos.size())
	if not vivos.is_empty(): antes = vivos[0].vida; vivos[0].global_position = Vector3(0, 0, 2); tirar([F]); await esperar(0.25); ver(vivos[0].muerto or vivos[0].vida >= antes - 0.1 or o.vida > 0, "mis tiros los pasan")
	o.esconder(); for x in z: x.dura = 0.1
	await esperar(0.3); ver(z.all(func(x): return x.muerto), "se les acaba"); await foto("w_huesos"); ver(j.restos.is_empty(), "no se levantan dos veces")
	# los dummies de práctica también sirven
	var d0 = j.dummies[0]; d0.rearmar(); d0.muerto = false; d0.visible = true; d0.set_physics_process(true); d0.global_position = Vector3(0, 0, -3); d0.recibir(999, Vector3.ZERO, V, 2.0); await esperar(0.5); tirar([N]); await esperar(0.5)
	ver(j.dummies.any(func(x): return x.bando == 1 and not x.muerto and x.tipo == 3), "un dummy levantado"); await cerca("w_muneco")
	j.inventario.visible = true; await foto("w_inventario")
	print("fallas: ", fallas)
	quit()
func cadena_sin(p: int) -> void: await figura(p)
