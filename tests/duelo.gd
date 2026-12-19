extends "res://tests/coop.gd"
## Fuego amigo y las etapas de poder, con dos juegos conectados: tests/coop.sh duelo
func cargar(n: int) -> void:
	for i in n:
		if i > 0: await hasta_pulso()
		await figura(0)
func sacar(n: String) -> void:
	await foto("%s_%s" % [n, "host" if host else "amigo"])
func correr() -> void:
	if not await conectar(): return
	var otro = amigo()
	var yo = j.mago
	await anotar(1.5)
	# un fuego del amigo lastima al host
	if not host:
		j.cursor_forzado = otro.global_position
		await cadena([0])
	await anotar(5.5)
	var lastimado = j.magos[1].vida
	ver(lastimado < 99 and lastimado > 20, "un fuego lastima: %.0f" % lastimado)
	ver(j.magos[red.yo() if not host else otro.quien].vida == 100, "al que tira no le hace nada")
	# el amigo agarra al host y lo revolea contra el muro
	await a_los(9.0)
	if not host:
		j.cursor_forzado = otro.global_position
		await cadena([2])
		await esperar(0.4); j.cursor_forzado = Vector3(-4, 0, 0)
		await esperar(0.6); ver(otro.global_position.distance_to(Vector3(-4, 1, 0)) < 1.6, "lo lleva por el aire " + str(otro.global_position))
		await sacar("lleva")
		j.cursor_forzado = Vector3(-14, 0, 0)
	else:
		await a_los(11.3); await sacar("lleva")
	await anotar(17.5)
	ver(not j.magos[1].sostenido, "lo suelta solo")
	# el host lo mata con cuatro fuegos
	await a_los(20.0)
	if host:
		j.mago.global_position = Vector3(-5, 0.1, 6); j.mago.destino = j.mago.global_position  # sin cajas en el medio
		j.cursor_forzado = otro.global_position
		var sigue := func(): if is_instance_valid(otro): j.cursor_forzado = otro.global_position
		process_frame.connect(sigue)
		await cadena([0, 0, 0, 0])
		process_frame.disconnect(sigue)
	await anotar(25.5)
	ver(j.bajas.get(1, 0) == 1, "mata y lo anota")
	await sacar("muerte")
	await anotar(29.5)
	ver(not yo.muerto and not otro.muerto, "vuelve a entrar")
	# etapas
	await a_los(30.0)
	j.cursor_forzado = Vector3.ZERO
	yo.destino = Vector3(-2.5 if host else 4.5, 0, 2)
	await a_los(33.0)
	if host:
		for i in 7:
			if i > 0: await hasta_pulso()
			await figura([0, 0, 0, 3, 0, 4, 1][i])
			if i >= 2: print("etapa ", i + 1, " altura ", yo.altura, " desatado ", yo.ascenso.desatado, " ascendido ", yo.ascenso.ascendido, " fps ", Performance.get_monitor(Performance.TIME_FPS))
			if i >= 2: foto_en("etapa_%d_host" % (i + 1), 0.4)
		await hasta_pulso(); await clic()
		await esperar(0.35); await sacar("gigante_tira")
	else:
		while otro.conjuro.cadena.size() < 4: await process_frame
		await esperar(0.4); await sacar("etapa_4")
		while otro.conjuro.cadena.size() < 5: await process_frame
		await esperar(0.5); await sacar("etapa_5")
	await anotar(45.0)
	ver(j.magos[1].ascenso.ascendido == 0.0 and j.magos[1].altura < 0.05, "al lanzar vuelve a ser uno más")
	print("fallas: ", fallas)
	quit()
