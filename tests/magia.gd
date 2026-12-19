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
	for q in ["orbe", "doble", "puertas", "muro", "dardo", "haz", "raices"]:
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
	# dos clases
	var Po = load("res://scripts/poderes.gd")
	ver(Po.se_mezcla([F, V], R) and not Po.se_mezcla([F], H) and not Po.se_mezcla([H], V) and not Po.se_mezcla([H], O) and Po.se_mezcla([H], H), "ataques con ataques; ayudas, solas")
	await limpio()
	await figura(F); await hasta_pulso(); await tecla(H); await tecla(H, false)
	ver(j.mago.conjuro.cadena == [F] and j.mago.conjuro.figura == -1, "lo que no se mezcla no entra ni castiga")
	await foto("m_no_va")
	# pared
	await limpio()
	j.cursor_forzado = Vector3(0, 0, 1); tirar([H, H, H])
	await esperar(0.4); ver(puestos("muro").size() == 1 and puestos("muro")[0].ancho > 5.0, "una pared sola, más ancha"); await foto("m_pared")
	j.cursor_forzado = Vector3(0, 0, -3); tirar([F]); await esperar(0.8)
	ver(d.vida == 100.0, "la pared frena la bola")
	d.set_physics_process(false); d.global_position = Vector3(0, 0, 0); await esperar(2.2)
	ver(d.frio > 0.4 or d.congelado > 0.0, "enfría al que se arrima: %.2f" % d.frio)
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
	await esperar(0.8)
	# tiempo: a un bicho lo frena, a mí me alarga el pulso
	await limpio()
	tirar([8]); await esperar(0.1)
	ver(d.lento > 3.0, "frena al que apunto: %.1f s" % d.lento)
	await limpio(); d.lento = 0.0
	var c = j.mago.conjuro
	await figura(F)
	var fase: float = c.tiempo / c.periodo(); var antes: float = c.periodo()
	j.cursor_forzado = Vector3(0, 0, 9); tirar([8])
	ver(absf(c.periodo() / antes - 1.6) < 0.01 and absf(c.tiempo / c.periodo() - fase) < 0.05, "el pulso se alarga sin correrse")
	await foto("m_tiempo"); c.cortar(); c.demorar(1.0); j.mago.tiempo_extra = 0.0
	# vida
	await limpio()
	j.mago.vida = 30.0; j.mago.arrancar("brazo_i", Vector3.UP); tirar([9, 9]); await esperar(0.1)
	ver(j.mago.vida > 70.0 and j.mago.tiene("brazo_i"), "cura y vuelve a crecer: %.0f" % j.mago.vida)
	j.mago.vida = 100.0
	# todos con todos, y cadenas enormes
	for a in 10:
		for b in 5:
			await limpio()
			tirar([a, b, b, a] if a < 5 else [a, a])
			await esperar(0.35)
			if a == T: j.hechizos.soltar(1)
			await esperar(0.1)
	for caso in [[F, V, R], [P, F], [R, T], [V, F, P]]:
		await limpio()
		var larga := []
		for i in 60: larga.append(caso[i % caso.size()])
		tirar([E, E, E, E]); tirar(larga)
		var peor := 0.0; var ts := Time.get_ticks_msec(); var max_o := 0; var total := {}
		while Time.get_ticks_msec() - ts < 6000:
			var a := Time.get_ticks_usec(); await process_frame; peor = maxf(peor, (Time.get_ticks_usec() - a) / 1000.0)
			for o in puestos("orbe"): total[o.get_instance_id()] = true
		ver(peor < 150.0 and total.size() <= 100, "60 eslabones de %s con cuatro dobles: %d bolas, peor cuadro %.0f ms" % [caso, total.size(), peor])
	j.inventario.visible = true; await foto("m_varita"); j.inventario.visible = false
	await limpio()
	for q in [F, F, V, F, R]: await figura(q); await hasta_pulso()
	await foto("m_barra"); await clic(); await esperar(1.0)
	print("fallas: ", fallas)
	quit()
