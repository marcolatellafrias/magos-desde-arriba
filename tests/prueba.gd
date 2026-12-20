extends SceneTree
## Juega solo: cada poder, todas las parejas, la racha y las cinco pifias. Con ventana saca fotos a user://.
## godot --path . -s tests/prueba.gd
var fallas := 0
var j
var fotos := DisplayServer.get_name() != "headless"
func ver(ok: bool, que: String) -> void:
	print("[%s] %s" % ["ok" if ok else "FALLA", que])
	if not ok: fallas += 1
func esperar(s: float) -> void:
	await create_timer(s).timeout
## Sin ventana no hay fotos (ver probar.sh).
func sin_ventana() -> bool: return DisplayServer.get_name() == "headless"
func foto(n: String) -> void:
	if not fotos or sin_ventana(): return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://f_%s.png" % n)
func tecla(p: int, apretada := true) -> void:
	if apretada: j.mago.apretar_poder(p)
	else: j.mago.soltar_poder(p)
	await process_frame
## Toca la figura entera de un poder.
func figura(p: int) -> void:
	var c = j.mago.conjuro
	await tecla(p)
	while c.figura == p:
		var n = c.notas()[c.indice]
		while c.figura == p and c.tiempo < n[0] * c.periodo(): await process_frame
		if c.figura == p: await tecla(p, n[1] == 0)
func clic() -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	j._unhandled_input(e)
	await process_frame
func hasta_pulso(desvio := 0.0) -> void:
	var c = j.mago.conjuro
	while not c.cadena.is_empty() and c.tiempo < c.periodo() * (1.0 + desvio): await process_frame
func cadena(ps: Array, f := "") -> void:
	for i in ps.size():
		if i > 0: await hasta_pulso()
		if f != "" and i == ps.size() - 1: foto_en(f + "_n", 0.25)
		await figura(ps[i])
	await process_frame
	if f != "": await hasta_pulso(-0.35); await foto(f + "_a")
	await hasta_pulso()
	await clic()
func foto_en(n: String, s: float) -> void:
	await esperar(s)
	await foto(n)
func _initialize() -> void:
	root.unfocusable = true
	correr.call_deferred()
func correr() -> void:
	j = load("res://main.tscn").instantiate()
	root.add_child(j)
	current_scene = j
	j.set_process_unhandled_input(false)
	await esperar(0.6)
	await foto("inicio")
	var c = j.mago.conjuro
	var dummies = j.get_children().filter(func(n): return n.get("casa") != null)
	var d = dummies[0]
	j.cursor_forzado = d.casa
	# tres fuegos perfectos
	await cadena([0, 0, 0], "fuego3")
	await esperar(0.12); await foto("fuego3_b")
	await esperar(0.35); await foto("fuego3_c")
	await esperar(0.15); await foto("fuego3_d")
	ver(d.muerto or d.vida < 60, "fuego x3 pega (vida %.0f)" % d.vida)
	ver(j.mago.global_position.z > 5.3, "la patada lo tira atrás %.2f" % j.mago.global_position.z)
	await esperar(3.0)
	ver(not d.muerto and d.vida == 100 and d.tiene("brazo_i"), "el dummy reaparece entero")
	# un poder de cada uno solo
	for p in 5:
		j.mago.destino = Vector3(0, 0, 5)
		j.cursor_forzado = d.casa
		d.vida = 100.0
		d.global_position = d.casa; d.empuje = Vector3.ZERO
		var antes = d.vida
		await cadena([p])
		await esperar(0.05); await foto("ya_%d" % p)
		await esperar(0.2); await foto("solo_%d" % p)
		if p == 2:
			ver(j.mago.sosteniendo.size() == 1 and d.sostenido, "agarra al dummy")
			j.cursor_forzado = Vector3(6, 0, 2)
			await esperar(0.6); await foto("tele_lleva")
			ver(d.global_position.distance_to(Vector3(6, 1.6, 2)) < 1.5, "lo lleva con el cursor")
			j.hechizos.soltar(1)
		await esperar(0.9)
		ver(d.vida < antes or d.muerto, "%d solo: vida %.0f" % [p, d.vida])
		await esperar(3.5)
	# todas las parejas, más una grande
	for a in 5:
		for b in 5:
			j.cursor_forzado = d.casa
			await cadena([a, b])
			await esperar(0.3)
			if a == 1 and b == 0: await foto("viento_fuego")
			if a == 0 and b == 2: await foto("fuego_tele")
			await esperar(0.5)
			if a == 2: j.hechizos.soltar(1)
			await esperar(0.5)
	await esperar(3.5)
	j.mago.destino = Vector3(0, 0, 4)
	await esperar(2.5)
	await cadena([4, 0, 0, 3, 0], "meteoro")
	await esperar(0.45); await foto("meteoro_b")
	await esperar(0.2); await foto("meteoro_c")
	await esperar(0.2); await foto("meteoro_d")
	ver(c.espera_racha < 0 or c.racha >= 0, "sigue")
	await esperar(3.5)
	# la magia lo levanta
	j.mago.destino = j.mago.global_position
	var alturas := [j.mago.altura]
	for i in 4:
		if i > 0: await hasta_pulso()
		await figura(0)
		await esperar(0.45); alturas.append(j.mago.altura)
	print("   alturas ", alturas)
	ver(alturas[0] < 0.01 and alturas[1] < 0.02 and alturas[2] > 0.1 and alturas[3] > 0.4 and alturas[4] > alturas[3], "flota más con cada cadena")
	await foto("flota")
	await hasta_pulso(); await clic()
	await esperar(2.0)
	ver(j.mago.altura < 0.01, "al lanzar vuelve al piso")
	var sana := true
	for t in j.mago.telas:
		for p in t._p:
			if not p.is_finite() or p.distance_to(j.mago.global_position) > 3.0: sana = false
	ver(sana, "la tela no se escapa")
	await esperar(2.0)
	# racha
	await cadena([3]); 
	while c.espera_racha >= 0 and c.espera_racha < c.periodo(): await process_frame
	await figura(3)
	ver(c.racha == 1, "encadena hechizos: racha %d" % c.racha)
	await hasta_pulso(); await clic()
	await esperar(2.5)
	j.mago.destino = Vector3(0, 0, 4)
	await esperar(3.0)
	# pifias de 1 a 5
	for n in [1, 2, 3, 4, 5, 7]:
		var ps = []
		j.mago.vida = 100.0; j.mago._a_salvo = 0.0
		for i in n:
			if i > 0: await hasta_pulso()
			await figura(i % 2 * 3)
		await esperar(0.1)
		if n != 5: await tecla(0)
		else: await esperar(2.5)
		ver(c.cadena.is_empty(), "pifia de %d" % n)
		await esperar(0.12); await foto("pifia_%d_a" % n)
		await esperar(0.35); await foto("pifia_%d" % n)
		var m = j.mago
		ver(m.tiene("brazo_d") and m.muerto == (n == 7) and (m.fuego > 0.0) == (n in [2, 3, 4, 5]), "   vida %.0f, fuego %.1f, muerto %s nivel %d" % [m.vida, m.fuego, m.muerto, m.nivel])
		await esperar(8.0 if n == 5 else 4.5)
		ver(not m.muerto and m.tiene("brazo_d") and m.tiene("brazo_i"), "   vuelve entero")
	# notas mal tocadas
	await tecla(1); await esperar(0.2); await tecla(1, false)
	ver(not c.activo(), "soltar antes es pifia")
	await esperar(1.5)
	await tecla(1); await esperar(1.3)
	ver(not c.activo(), "no soltar es pifia")
	await esperar(1.5)
	await tecla(3); await tecla(0)
	ver(not c.activo(), "otra tecla en medio de la figura es pifia")
	await esperar(1.5)
	await tecla(2); await tecla(2, false)
	while c.tiempo < c.periodo() * 0.5: await process_frame
	await tecla(2); await esperar(0.5); await foto("mantener")
	await esperar(2.0)
	# lanzar con una cadena abierta
	await figura(0); await hasta_pulso(); await figura(0); await hasta_pulso(); await tecla(3); await foto("abierta")
	var sale := []
	c.lanzado.connect(func(_c, pot, _q, ab, _m): sale.append_array([ab, pot]), CONNECT_ONE_SHOT)
	await clic()
	ver(sale[0] == true and sale[1] < 1.4, "abierta sale a medias (%.2f)" % sale[1])
	await esperar(3.0)
	await tecla(3); await clic()
	ver(not c.activo() and j.mago.bloqueo > 0.0, "una sola y abierta: pifia")
	await esperar(2.0)
	# muchas cadenas, y el límite de 3
	await cadena([0, 3, 1, 4, 0, 2, 3, 0], "ocho")
	await esperar(0.15); await foto("ocho_b")
	await esperar(4.0)
	c.limite = 3
	for i in 3: await figura(0); await hasta_pulso()
	await tecla(0)
	ver(c.cadena.size() == 3, "con límite no entra la cuarta")
	await clic(); await esperar(1.0)
	c.limite = 0
	# caminar, sin rocas en el medio
	for o in j.cosas.values(): if o.mass > 2.5: o.quitar()
	j.mago.global_position = Vector3(0, 0, 5)  # el retroceso lo pudo dejar lejos
	j.mago.destino = Vector3(-3, 0, 3)
	await esperar(2.5)
	if j.mago.global_position.distance_to(Vector3(-3, 0, 3)) >= 0.4:
		print("   quedó en ", j.mago.global_position, " destino ", j.mago.destino, " caido ", j.mago.caido, " bloqueo ", j.mago.bloqueo)
		for n in j.get_children():
			if n is RigidBody3D and n.global_position.distance_to(j.mago.global_position) < 2.5: print("   cerca: ", n.name, " ", n.global_position, " ", n.mass)
		await foto("trabado")
	ver(j.mago.global_position.distance_to(Vector3(-3, 0, 3)) < 0.4, "camina al punto")
	ver(Engine.time_scale == 1.0, "el tiempo quedó normal")
	print("fallas: ", fallas, " nodos: ", j.efectos.get_child_count(), " hijos: ", j.get_child_count())
	quit()
