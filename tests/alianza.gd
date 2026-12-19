extends "res://tests/varita.gd"
## Lo de la 0.6 entre dos juegos: tests/coop.sh alianza
func sostener(p: int, veces: int) -> void:
	var c = j.mago.conjuro
	await tecla(p)
	while c.tiempo < c.periodo(): await process_frame
	await tecla(p, false)
	for i in veces: await hasta_pulso(); await tecla(p); await tecla(p, false)
func levantados() -> Array: return j.dummies.filter(func(x): return x.bando != 0 and not x.muerto)
func correr() -> void:
	if not await conectar(): return
	var otro = amigo(); var yo = j.mago
	var host_m = j.magos[1]; var am = otro if host else yo
	await anotar(1.5)
	# el anillo del amigo, visto de los dos lados
	await a_los(2.0)
	if not host:
		j.cursor_forzado = Vector3(0, 0, -8)
		await sostener(0, 4)
	await a_los(7.2); ver(host or am.conjuro.cadena.size() == 5, "sostengo cinco")
	await foto("al_anillo_%s" % host)
	if not host: await hasta_pulso(); await clic()
	await a_los(7.6); ver(am._anillo == null, "se soltó"); await anotar(10.0)
	# curación alrededor del host al amigo
	if not host: yo.global_position = Vector3(2.5, 0, 5); yo.destino = yo.global_position
	if host: yo.global_position = Vector3(0, 0, 5); yo.destino = yo.global_position
	await a_los(10.6); yo.vida = 40.0
	await a_los(11.0)
	if host: await sostener(9, 3)
	await a_los(13.0); ver(host_m._aura != null, "veo el aura"); await foto("al_aura_%s" % host)
	await a_los(14.6); ver(am.vida > 55.0, "cura al amigo: %.0f" % am.vida)
	if host: yo.conjuro.cortar()
	# luz del amigo
	await a_los(16.0)
	if not host: yo.conjuro.cortar(); j.cursor_forzado = Vector3(-8, 0, -6); yo.mira = j.cursor_forzado; yo._al_lanzar([10, 10, 10, 0], 5.0, 1, false, 0)
	await a_los(16.8); ver(cuantos("haz") == 1, "el haz se ve acá"); await foto("al_haz_%s" % host)
	if cuantos("haz"): print("   dir ", get_nodes_in_group("haz")[0].dir)
	await a_los(19.5); ver(cuantos("haz") == 0, "y se termina")
	# las raíces del host clavan al amigo
	await a_los(20.0)
	if host: j.cursor_forzado = am.global_position; yo.mira = am.global_position; yo._al_lanzar([11, 11, 11], 3.6, 1, false, 0)
	await a_los(20.9); ver(am.raiz > 0.0 and am.vida < 100, "las raíces lo clavan en las dos: %.1f" % am.raiz)
	await anotar(24.0)
	# muertos: el host mata, el amigo levanta
	yo.conjuro.cortar()
	await a_los(25.0)
	if host:
		for k in 3:
			var d = j.dummies[k]
			if d.muerto: continue
			d.global_position = Vector3(k * 1.5, 0.1, -4); d.recibir(999.0, Vector3(0, 2, -2), 1, 5.0 if k == 1 else 2.0)
	await a_los(26.5); print("   restos ", j.restos.keys())
	if not host: yo._a_salvo = 5.0; yo.caido = 0.0; j.cursor_forzado = Vector3(1.5, 0, -5); yo.mira = j.cursor_forzado; yo._al_lanzar([12, 12, 12], 3.6, 1, false, 0)
	await a_los(27.6); print("   levantados ", levantados().size()); ver(levantados().size() >= 2 and levantados().all(func(x): return x.bando == am.quien), "los levanta el amigo: %d" % levantados().size()); await foto("al_muertos_%s" % host)
	await anotar(31.0)
	print("fallas: ", fallas)
	quit()
