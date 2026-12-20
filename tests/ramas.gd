extends "res://tests/textos.gd"
## El selector y las perillas, Proyectiles, Dúo con el aprendiz y las tres ruinas. Sin peleas.
var X; var Op; var m; var c
func sacar(n: String, donde: Vector3, w := 640, h := 460) -> void:
	if sin_ventana(): return
	await process_frame
	var img := root.get_texture().get_image(); var k: float = img.get_width() / root.get_visible_rect().size.x; var p: Vector2 = j.camara.unproject_position(donde) * k
	img.get_region(Rect2i(clampi(int(p.x) - w / 2, 0, img.get_width() - w), clampi(int(p.y) - h / 2, 0, img.get_height() - h), w, h)).save_png("user://f_%s.png" % n)
func ir(donde: Vector3) -> void: m.global_position = donde * Vector3(1, 0, 1); m.destino = m.global_position
func empezar() -> void:
	X = load("res://scripts/experimentos.gd"); Op = load("res://scripts/opciones.gd"); Op.ruta = "user://opciones_prueba.cfg"
	j = load("res://main.tscn").instantiate(); root.add_child(j); current_scene = j; await esperar(0.4)
	m = j.mago; c = m.conjuro; ir(Vector3(0, 0, 5)); j.cursor_forzado = Vector3(0, 0, -6); Op.no_falla = true; Op.etapas = 1; m.ajustar()
## Toca cada gema a tiempo, hasta la `hasta`. Las que no tengo, las deja.
func jugar(r, hasta: int, seg := 12.0) -> void:
	if r.estado == 0: m.apretar_poder(r.notas[0].p)
	var tope := Time.get_ticks_msec() + seg * 1000
	while r.estado == 1 and r._primera() < hasta and Time.get_ticks_msec() < tope:
		var i: int = r._primera()
		if i < r.notas.size() and r.tiempo >= r.notas[i].t and (r.notas[i].p == -1 or r.notas[i].p in m.gemas): m.apretar_poder(maxi(0, r.notas[i].p))
		await process_frame
func correr() -> void:
	create_timer(60.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	await empezar()
	var G = load("res://scripts/golpe.gd"); j.mover("R1"); var v := func(a): return G.de(a, 1.0).rapidez()
	ver(v.call([F, F, F, F]) < v.call([F]) and G.de([F, F, F], 1.0).atraviesa() == 2, "Proyectiles: la grande, lenta, y pasa por dos")
	j.mover("R2"); ver(X.puesto == 2 and j.magos.size() == 2, "Dúo trae al aprendiz"); m.ajustar(); var bot = j.magos[99]; bot.global_position = m.global_position + Vector3(1.9, 0, 0); await esperar(0.2)
	c.presionar(F); await esperar(0.35); ver(c.cadena == [F, V], "se mete: %s" % [c.cadena]); c.cortar()
	# ruinas
	Op.no_falla = false; X.valores[3] = [0, 0, 0, 0]; j.mover("R3"); ver(j.ruinas.size() == 9 and j.ruinas.all(func(r): return not r.adentro(m)), "nueve ruinas, y se nace afuera"); await esperar(0.3); await foto("r_todas")
	for k in 3:
		var r = j.ruinas[k]; ir(r.global_position + Vector3(-1.5, 0, 1.8)); await esperar(0.5)
		await jugar(r, 3); await jugar_resto(r); ver(r.estado == 3, "%s: se abre (%d)" % [r.nombre(), r._primera()])
	var r = j.ruinas[0]; ir(r.global_position + Vector3(0, 0, 1.8)); await esperar(0.1); r.contar(["nueva", 3]); await jugar(r, 1); while r.notas[r._primera()].p == -1: await jugar(r, r._primera() + 1)
	var mal: int = r.notas[r._primera()].p; r.tiempo = r.notas[r._primera()].t; m.apretar_poder([F, V, 8][([F, V, 8].find(mal) + 1) % 3]); ver(r.estado == 2, "si erro, se sella")
	j.mover("F1"); r = j.ruinas[0]; ver(not 8 in m.gemas, "repartidos: no tengo tiempo"); await esperar(0.2); r.suceder(["nueva", 4]); ver(r.notas.any(func(n): return n.p == 8), "y pide tiempo"); await jugar(r, 8); ver(r.estado == 3, "lo pone el aprendiz (%d)" % r._primera())
	j.mover("R0"); await process_frame; ver(j.ruinas.is_empty() and j.magos.size() == 1, "y se vuelve a Completo")
	print("fallas: ", fallas); quit()
func jugar_resto(r) -> void:
	var tope := Time.get_ticks_msec() + 9000
	while r.estado == 1 and Time.get_ticks_msec() < tope:
		var i: int = r._primera()
		if i < r.notas.size() and r.tiempo >= r.notas[i].t: m.apretar_poder(maxi(0, r.notas[i].p))
		await process_frame
## Un ritual, hasta tener `hasta` hechas: toca cada cosa a tiempo, sostiene y suelta, con las teclas que haga falta.
func rezar(r, hasta: int, quien = null, seg := 40.0) -> void:
	var q = quien if quien != null else m; var teclas := {}; var tope := Time.get_ticks_msec() + seg * 1000
	if r.estado == 0: q.apretar_poder(q.gemas[0]); teclas[q.gemas[0]] = 0
	while r.estado == 1 and r._dadas.size() < hasta and Time.get_ticks_msec() < tope:
		for k in teclas.keys():
			if r.tiempo >= r.notas[teclas[k]].h: teclas.erase(k); q.soltar_poder(k)
		for i in r.notas.size():
			if r.notas[i].t > r.tiempo: break
			if r._completa(i) or r._agarradas.has(i) or r._mias.has(i): continue
			if teclas.size() >= q.gemas.size(): print('   atascado ', i, ' t ', r.tiempo, ' ', r.notas[i], teclas, q.gemas, r._mias, r._agarradas, r._dadas, q.conjuro.activo(), r.adentro(q), Op.no_falla); return
			var k: int = q.gemas.filter(func(g): return not teclas.has(g))[0]; q.apretar_poder(k)
			teclas[k] = i
		await process_frame
