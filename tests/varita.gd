extends "res://tests/coop.gd"
## Las ayudas, las varitas sin repetir y las rondas, entre dos juegos: tests/coop.sh varita
func cuantos(q: String) -> int: return get_nodes_in_group(q).size()
func vivos() -> Array: return j.dummies.filter(func(x): return x.get("tipo") != null and not x.muerto)
func correr() -> void:
	if not await conectar(): return
	var otro = amigo()
	var yo = j.mago
	var V = load("res://scripts/mago.gd")
	await anotar(1.5)
	print("   varita ", V.gemas)
	ver(V.gemas.size() == 3 and not V.gemas.any(func(p): return red.duenio(p) != 0), "nadie repite elementos")
	if not host: red.elegir([0, 1, 4], 2)  # el fuego es del host: no se puede
	await a_los(2.5); ver(not (0 in V.gemas) if not host else 0 in V.gemas, "no puedo robar el fuego")
	if not host: red.elegir([9, 1, 4], 2)
	await a_los(3.5)
	ver(red.jugadores[otro.quien].gemas == [9, 1, 4] if host else V.gemas[0] == 9, "elijo algo libre y el otro se entera")
	# el amigo le da tiempo al host mientras carga
	await a_los(5.0)
	if host:
		await a_los(6.3)
		for i in 6: await figura(0); await hasta_pulso()
		ver(yo.conjuro.lento > 1.5, "me dieron tiempo a mitad de la cadena"); await clic()
	else:
		j.cursor_forzado = otro.global_position
		await cadena([8])
		ver(yo.conjuro.lento == 1.0, "a mí no")
		await esperar(0.5); ver(otro.conjuro.lento > 1.5, "lo veo lento")
	# pared y puertas en los dos lados
	await a_los(15.0)
	if host: j.cursor_forzado = Vector3(0, 0, -4); await cadena([7])
	await a_los(20.5); ver(cuantos("muro") == 1, "la pared se ve acá")
	if host: j.cursor_forzado = Vector3(7, 0, 4); await cadena([6])
	await a_los(25.0); ver(cuantos("puertas") == 1, "las puertas se ven acá")
	if not host and cuantos("puertas") == 1: yo.destino = get_nodes_in_group("puertas")[0].lugares[0]
	await anotar(28.0)
	ver(j.magos[otro.quien if host else yo.quien].global_position.distance_to(Vector3(7, 0, 4)) < 2.5, "el amigo cruzó la puerta")
	# rondas: las empieza el amigo
	await a_los(29.0)
	j.cursor_forzado = Vector3(0, 0, -9)
	if not host: j.oleadas.alternar()
	await a_los(31.0); ver(j.oleadas.activa and j.oleadas.ronda == 1 and not j.magos.has(99), "empezó la ronda, sin aprendiz")
	var sigue := func(): if yo.vida > 0.0 and not yo.muerto: yo.vida = 100.0
	process_frame.connect(sigue)
	await anotar(40.0)
	ver(vivos().size() >= 5, "los bichos están acá: %d" % vivos().size())
	await foto("ronda_%s" % ["host" if host else "amigo"])
	# cae el host; el amigo lo revive con tres de vida
	await a_los(41.0); process_frame.disconnect(sigue)
	if host: yo._morir(Vector3.UP * 3.0)
	await a_los(42.0); ver(j.magos[1].espera_vida and j.magos[1].muerto, "cayó el host")
	yo._a_salvo = 30.0
	await a_los(43.0)
	if not host:
		j.cursor_forzado = Vector3(otro.global_position.x, 0, otro.global_position.z)
		yo.mira = j.cursor_forzado
		yo._al_lanzar([9, 9, 9], 3.6, 1, false, 0)
	await a_los(44.5); ver(not j.magos[1].espera_vida and not j.magos[1].muerto, "lo revivió: %.0f" % j.magos[1].vida)
	yo._a_salvo = 30.0
	await anotar(46.0)
	# del host no queda nada: el amigo lo lleva al altar
	if host: yo._a_salvo = 0.0; yo._perder_vida(999.0, Vector3.UP, 0, 9.0)
	await a_los(47.0); ver(j.magos[1].nivel == 3 and not j.magos[1].modelo.visible, "del host no queda nada")
	if not host: yo.global_position = otro.global_position + Vector3(0.3, 0, 0); yo.destino = yo.global_position
	await a_los(51.5); ver(j.magos[1].portador != 0, "lo lleva el amigo")
	yo._a_salvo = 30.0
	if not host: yo.global_position = j.ALTAR + Vector3(0, 0.1, 5); yo.destino = j.ALTAR
	await a_los(58.5); ver(not j.magos[1].muerto and j.magos[1].global_position.distance_to(j.ALTAR) < 5.0, "el altar lo revive: %s" % j.magos[1].global_position)
	if not host: red.elegir([9, 1, 4, -1], 3)
	await a_los(59.5); var suyo = j.magos.values().filter(func(x): return x.quien != 1)[0]
	ver(red.jugadores[suyo.quien].baston == 3, "se ve el bastón del amigo")
	if host: j.oleadas.alternar()
	await a_los(61.0); ver(not j.oleadas.activa and vivos().is_empty() and not j.dummies[0].muerto, "se corta en los dos lados")
	await anotar(63.0)
	print("fallas: ", fallas)
	quit()
