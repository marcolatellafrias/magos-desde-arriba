extends "res://tests/prueba.gd"
## Cómo se lee la cadena y qué hace cada elemento, con ventana o sin ella.
## godot --path . -s tests/magia.gd
const F := 0
const V := 1
const T := 2
const R := 3
const P := 4
const E := 5
const O := 6
const H := 7
var d
var apagar := []
func golpes(ps: Array) -> Array: return load("res://scripts/poderes.gd").golpes(ps)
func puestos(q: String) -> Array: return get_nodes_in_group(q)
## Vuelve todo a su lugar, con un solo dummy en (0, 0, -3) y el mago en (0, 0, 5).
func limpio() -> void:
	for q in ["orbe", "doble", "puertas", "muro"]:
		for n in puestos(q): n.queue_free()
	for c in j.cosas.values():
		if is_instance_valid(c) and c.get("mass") != null: c.quitar()
	for x in j.dummies:
		x.rearmar(); x.muerto = false; x.vida = 100.0; x.caido = 0.0; x.empuje = Vector3.ZERO; x.visible = true
		x.set_physics_process(x == d)
		x.global_position = Vector3(0, 0, -3) if x == d else Vector3(40 + x.get_index(), 0, 40)
	var m = j.mago
	m.conjuro.cortar()
	m.caido = 0.0; m.empuje = Vector3.ZERO; m.velocity = Vector3.ZERO; m.bloqueo = 0.0
	m.global_position = Vector3(0, 0, 5); m.destino = m.global_position
	j.cursor_forzado = Vector3(0, 0, -3)
	await esperar(0.15)
## Lanza sin tocar el ritmo: acá se prueba la magia.
func tirar(ps: Array, potencia := 0.0) -> void:
	j.mago.mira = j.cursor_forzado
	j.hechizos.lanzar(j.mago, ps, potencia if potencia > 0.0 else ps.size() * 1.3, j.cursor_forzado, randi())
func correr() -> void:
	ver(golpes([F, F, F, V, V]) == [[0, 0, 0, 1, 1]], "FFF VV es un golpe")
	ver(golpes([F, V, F, V, F, V]) == [[0, 1], [0, 1], [0, 1]], "FV FV FV son tres")
	ver(golpes([F, F, F, F, V, F, E]) == [[0, 0, 0, 0, 1], [0, 5]], "FFFFV · FE son dos")
	ver(golpes([F, V, E, V, F]) == [[0, 1, 5, 1], [0]], "los demás no abren golpe")
	j = load("res://main.tscn").instantiate()
	root.add_child(j); current_scene = j
	j.set_process_unhandled_input(false)
	await esperar(0.6)
	d = j.dummies[0]
	# cuánto tarda en llegar, con 0, 1 y 3 vientos
	var tardan := []
	for n in [0, 1, 3]:
		await limpio()
		var ps := [F]
		for i in n: ps.append(V)
		tirar(ps)
		var t0 := Engine.get_physics_frames()
		while not puestos("orbe").is_empty(): await physics_frame
		tardan.append(Engine.get_physics_frames() - t0)
		if n == 3: await foto("m_veloz")
		await esperar(0.3)
	ver(tardan[1] < tardan[0] * 0.7 and tardan[2] < tardan[0] * 0.4, "el viento la acelera: %s cuadros" % [tardan])
	# partir o concentrar
	var pegan := []
	for ps in [[F, F, F, V], [F, V, F, V, F, V]]:
		await limpio()
		d.vida = 10000.0
		tirar(ps)
		await esperar(1.8)
		pegan.append(10000.0 - d.vida)
	ver(pegan[0] > 40 and pegan[1] > 40 and pegan[0] / pegan[1] < 2.2 and pegan[1] / pegan[0] < 2.2, "partir y concentrar pegan parecido: %s" % [pegan])
	await limpio()
	tirar([F, E, E, E]); await physics_frame; await physics_frame
	ver(puestos("orbe").size() == 4, "tres ecos, cuatro bolas: %d" % puestos("orbe").size())
	await esperar(0.15); await foto("m_ecos")
	# portal: lo que sigue sale de donde pegó
	await limpio()
	var sale := []
	var mira_orbes := func():
		for o in puestos("orbe"): if not o in sale: sale.append(o); print("   orbe sale de ", o.global_position, " a ", o.direccion)
	physics_frame.connect(mira_orbes)
	j.dummies[1].set_physics_process(true); j.dummies[1].global_position = Vector3(6, 0, -5)
	tirar([F, O, O, F, F])
	await esperar(0.65); await foto("m_portal"); await esperar(0.2); await foto("m_portal2")
	await esperar(0.8)
	physics_frame.disconnect(mira_orbes)
	ver(sale.size() == 3, "una bola y dos salidas: %d" % sale.size())
	ver(j.dummies[1].muerto or j.dummies[1].vida < 100, "le pega al de al lado")
	# hielo: enfría y congela
	await limpio()
	d.vida = 1000.0
	tirar([F, H]); await esperar(0.7)
	ver(d.frio > 0.1 and d.congelado <= 0.0, "un hielo enfría: %.2f" % d.frio)
	await limpio()
	d.vida = 1000.0; d.frio = 0.0
	tirar([F, H, H, H]); await esperar(0.7)
	ver(d.congelado > 0.0, "tres congelan"); await foto("m_congelado")
	# pared
	await limpio()
	j.cursor_forzado = Vector3(0, 0, 1); tirar([H, H, H])
	await esperar(0.4); ver(puestos("muro").size() == 1, "hay pared"); await foto("m_pared")
	j.cursor_forzado = Vector3(0, 0, -3); tirar([F]); await esperar(0.8)
	ver(d.vida == 100.0, "la pared frena la bola")
	await limpio()
	j.cursor_forzado = Vector3(0, 0, 1); tirar([H, H, V, V]); await esperar(1.2)
	var mz: float = puestos("muro")[0].global_position.z
	ver(mz < -2.0, "con viento avanza hasta %.1f y lo empuja a %.1f" % [mz, d.global_position.z])
	await foto("m_pared_avanza")
	# puertas
	await limpio()
	j.cursor_forzado = Vector3(8, 0, -4); tirar([O, O]); await esperar(0.4); await foto("m_puertas")
	var en: Vector3 = puestos("puertas")[0].lugares[0]
	j.mago.destino = en; await esperar(2.5)
	ver(j.mago.global_position.distance_to(Vector3(8, 0, -4)) < 1.0, "cruzo la puerta: " + str(j.mago.global_position))
	await limpio()
	j.cursor_forzado = Vector3(0, 0, -5); d.global_position = Vector3(0, 0, -9)
	tirar([O]); await esperar(0.3); j.cursor_forzado = Vector3(0, 0, -9); tirar([F]); await esperar(0.9)
	ver(d.vida < 100.0 or d.muerto, "la bola cruza y pega del otro lado")
	# dobles
	await limpio()
	tirar([E, E]); await esperar(0.5); ver(puestos("doble").size() == 2, "dos dobles")
	tirar([F]); await physics_frame; await physics_frame
	ver(puestos("orbe").size() == 3, "tiran conmigo: %d" % puestos("orbe").size())
	await esperar(0.12); await foto("m_dobles"); await esperar(0.8)
	# todos con todos, y una cadena enorme
	for a in 8:
		for b in 8:
			await limpio()
			tirar([a, b, b, a])
			await esperar(0.35)
			if a == T: j.hechizos.soltar(1)
			await esperar(0.1)
		print("   todas las de ", a, " nodos ", j.efectos.get_child_count())
	await limpio()
	var larga := []
	for i in 40: larga.append([F, E, O, V][i % 4])
	tirar(larga); var peor := 0.0; var ts := Time.get_ticks_usec()
	while Time.get_ticks_usec() - ts < 4000000:
		var a := Time.get_ticks_usec(); await process_frame; peor = maxf(peor, (Time.get_ticks_usec() - a) / 1000.0)
		if fotos and Time.get_ticks_usec() - ts > 900000 and apagar.is_empty(): apagar.append(1); await foto("m_larga")
	ver(peor < 120.0, "cuarenta eslabones, peor cuadro %.0f ms" % peor)
	await limpio()
	var cien := []
	for i in 100: cien.append(F if i < 30 else [V, E, O, H][i % 4])
	tirar(cien); await esperar(3.0); ver(true, "cien eslabones no lo rompen")
	# la varita y la barra
	j.panel_varita.visible = true; await foto("m_varita"); j.panel_varita.visible = false
	await limpio()
	for p in [F, F, O, F, E]: await figura(p); await hasta_pulso()
	await tecla(F); await foto("m_barra"); await clic(); await esperar(1.0)
	print("fallas: ", fallas)
	quit()
