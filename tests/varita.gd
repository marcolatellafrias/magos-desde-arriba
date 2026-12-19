extends "res://tests/coop.gd"
## Los elementos que se quedan en la arena, el frío y el portal, entre dos juegos: tests/coop.sh varita
func cuantos(q: String) -> int: return get_nodes_in_group(q).size()
func que_hay(t: float) -> void:
	print("PUESTOS %s %s" % [t, [cuantos("doble"), cuantos("puertas"), cuantos("muro"), get_nodes_in_group("muro").map(func(m): return p2(m.global_position)), get_nodes_in_group("puertas").map(func(m): return m.lugares.map(p2))]])
func correr() -> void:
	if not await conectar(): return
	var otro = amigo()
	var yo = j.mago
	var aca: Vector3 = j.magos[1].global_position
	await anotar(1.5)
	# el amigo congela al host, y mientras tanto no puede castear
	if not host:
		j.cursor_forzado = aca
		await cadena([0, 7, 7, 7])
	else:
		while yo.congelado <= 0.0 and Time.get_ticks_msec() - arranque < 12000: await process_frame
		ver(yo.congelado > 0.0, "me congelan")
		await tecla(0); ver(not yo.conjuro.activo(), "congelado no casteo")
	ver(not host or yo.vida < 100, "y lastima: %.0f" % yo.vida)
	await anotar(16.0)
	# el host deja pared, puertas y doble
	await a_los(17.0)
	if host:
		j.cursor_forzado = Vector3(0, 0, -4)
		await cadena([7, 7])
	await a_los(22.2); que_hay(22.2); ver(cuantos("muro") == 1, "la pared se ve acá"); await foto("muro_%s" % ["host" if host else "amigo"])
	await a_los(22.6)
	if host:
		j.cursor_forzado = Vector3(7, 0, 4)
		await cadena([6])
	await a_los(26.0); que_hay(26.0); ver(cuantos("puertas") == 1, "las puertas se ven acá")
	if not host and cuantos("puertas") == 1: yo.destino = get_nodes_in_group("puertas")[0].lugares[0]
	await anotar(28.5)
	ver(j.magos[otro.quien if host else yo.quien].global_position.distance_to(Vector3(7, 0, 4)) < 2.5, "el amigo cruzó la puerta del host")
	await a_los(29.0)
	if host: await cadena([5, 5])
	await a_los(32.0); que_hay(32.0); ver(cuantos("doble") == 2, "los dobles se ven acá: %d" % cuantos("doble")); await foto("doble_%s" % ["host" if host else "amigo"])
	var v := [0]
	var cuenta := func(): v[0] = maxi(v[0], cuantos("orbe"))
	physics_frame.connect(cuenta)
	if host:
		j.cursor_forzado = Vector3(0, 0, -9)
		await cadena([0, 5])
	await a_los(35.0); ver(v[0] == 6, "dos bolas mías y cuatro de los dobles: %d" % v[0])
	v[0] = 0
	# el portal del amigo
	if not host:
		j.cursor_forzado = j.dummies[0].global_position
		await cadena([0, 6, 6, 0])
	await a_los(40.5); ver(v[0] >= 2, "del portal salen dos acá también: %d" % v[0])
	physics_frame.disconnect(cuenta)
	await anotar(46.0); que_hay(46.0); ver(cuantos("orbe") + cuantos("muro") + cuantos("puertas") + cuantos("doble") == 0, "no queda nada colgado")
	print("fallas: ", fallas)
	quit()
