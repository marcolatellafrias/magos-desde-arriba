extends "res://tests/coop.gd"
## Las ramas entre dos: manda la del que abrió, el otro se mete en su cadena, la ruina se hace de a dos, y uno trae al otro.
func correr() -> void:
	load("res://scripts/opciones.gd").ruta = "user://opciones_prueba_%s.cfg" % ("h" if "--host-local" in OS.get_cmdline_user_args() else "a")
	if not await conectar(): return
	var X = load("res://scripts/experimentos.gd"); var yo = j.mago; var otro = amigo()
	X.valores = {3: [1, 0, 0, 0]} if host else {2: [3, 1, 1], 3: [2, 2, 2, 0]}
	if host: j.mover("R2")
	else: j.mover("R1")
	await a_los(1.8); j = current_scene; yo = j.mago; otro = amigo()
	ver(X.puesto == 2 and X.valor(2, 0) == 0 and j.magos.size() == 2, "los dos en Dúo, con lo del que abrió")
	yo.global_position = Vector3(-1 if host else 1, 0, 5); yo.destino = yo.global_position; j.cursor_forzado = Vector3(0, 0, -6)
	await a_los(2.6)
	if host: yo.conjuro.presionar(0)
	await a_los(2.9)
	if not host: ver(yo.a_quien_ayudo() == otro, "veo que está casteando"); yo.ofrecer(otro, 1, 2)
	await a_los(3.4)
	if host: ver(yo.conjuro.cadena == [0, 1] and yo.conjuro.ajenos == [1], "el viento del amigo entró: %s" % [yo.conjuro.cadena]); yo.conjuro.lanzar()
	var vi := 0
	while Time.get_ticks_msec() - arranque < 4300: vi = maxi(vi, get_nodes_in_group("orbe").size()); await process_frame
	ver(vi == 1, "una bola, en las dos máquinas: %d" % vi)
	if host: j.mover("R3")
	await a_los(4.9); var r = j.ruinas[1]; var G = load("res://scripts/mago.gd"); ver(j.ruinas.size() == 9 and G.gemas == ([0, 1] if host else [8, 1]), "hay nueve ruinas, y a cada uno le falta uno: %s" % [G.gemas])
	yo.global_position = r.global_position + Vector3(-1 if host else 1, 0, 0); yo.destino = yo.global_position
	if host: r.contar(["nueva", 4])
	await a_los(5.6); ver(r.notas.any(func(n): return n.p == 8) or r.notas.any(func(n): return n.p == 0), "pide de los dos")
	if (r.notas[0].p == 8) != host: yo.apretar_poder(maxi(0, r.notas[0].p))
	while Time.get_ticks_msec() - arranque < 14000 and r.estado < 2:
		var i: int = r._primera()
		if r.estado == 1 and i < r.notas.size() and r.tiempo >= r.notas[i].t and (r.notas[i].p == 8) != host and not r._mias.has(i): yo.apretar_poder(maxi(0, r.notas[i].p))
		await process_frame
	ver(r.estado == 3, "la abrieron entre los dos (%d)" % r._primera())
	# el de cualquiera: si lo tocan los dos, se sella
	r = j.ruinas[0]
	if host:
		r.estado = 1; var n: int = range(r.notas.size()).filter(func(q): return r.notas[q].p == -1)[0]
		r.decidir(yo.quien, ["da", n, 2]); ver(r.estado == 1, "uno solo, bien"); r.decidir(otro.quien, ["da", n, 2]); ver(r.estado == 2, "los dos en el mismo: se sella")
		var g = j.ruinas[4]; var q: int = range(g.notas.size()).filter(func(u): return g._gemela(u) > u)[0]; g.estado = 1; g.tiempo = g.notas[q].t
		g.decidir(yo.quien, ["da", q, 2]); g.decidir(yo.quien, ["da", q + 1, 2]); ver(not g._completa(q + 1), "dos iguales a la vez: no las pone uno solo")
		g.decidir(otro.quien, ["da", q, 2]); ver(g.estado == 1 and g._completa(q + 1), "y entre dos, aunque digan la misma, entran las dos")
	# revivir: cae el que se unió; el otro le saca el bastón y lo trae a medias
	await a_los(14.6); if host: X.valores = {4: [0, 0, 0, 0]}; j.mover("R4")
	await a_los(15.2); var M = load("res://scripts/mochila.gd"); if not host: yo._morir(Vector3.ZERO, -1, 0.0)
	await a_los(16.4); var clave := "j%d" % (otro if host else yo).quien; var tiene: int = j.botines.get(clave, []).size()
	ver(tiene >= 4 and (host or (M.guardado.is_empty() and M.puesto.baston.is_empty())), "sus cosas quedaron en el cuerpo: %d" % tiene)
	if host: M.guardado.clear(); for t in j.tirados.values(): if t.item.t.begins_with("baston"): t.usar(); break
	await a_los(17.2); ver(j.botines[clave].all(func(c): return not c.t.begins_with("baston")), "el bastón salió de los dos lados")
	if host: ver(M.guardado.any(func(g): return g.item.t.begins_with("baston")), "lo tiene el que lo juntó"); r = j.ruinas[0]; yo.global_position = r.global_position; yo.destino = yo.global_position; r._pedir(yo, ["empieza"]); r._pedir(yo, ["pinta", 1, r._s.lineas[0], 0])
	await a_los(17.8); ver(j.ruinas[0].estado == 1 and j.ruinas[0]._s.cuantas > 20 and (host or j.ruinas[0]._s.trazos.size() == 1), "lo que dibuja uno lo ven los dos: %d" % j.ruinas[0]._s.cuantas); r = j.ruinas[0]
	if host:
		for l in r._s.lineas: r._pedir(yo, ["pinta", 2, l, 0])
		await a_los(19.0); ver(r.ronda == 1, "un sello entero")
		j.pedir("ruina", [0, "corta"])
	await a_los(25.4); var cayo = otro if host else yo
	ver(not cayo.muerto and cayo.vida_max <= 60.0, "volvió, con menos vida para siempre: %d" % cayo.vida_max)
	if not host: ver(M.puesto.baston.is_empty() and not M.puesto.tunica.is_empty() and not M.guardado.is_empty(), "con sus cosas menos el bastón")
	await a_los(26.0)
	if host: j.mover("R3")
	await a_los(26.6)
	if host: j.mover("T")
	await esperar(1.2); var nuevo = current_scene; ver(nuevo != j and nuevo.magos.size() == 2 and nuevo.ruinas.size() == 9, "el que abrió reinicia, y es para los dos")
	ver(nuevo.magos.values().all(func(q): return nuevo.ruinas.all(func(u): return not u.adentro(q))), "nacen afuera de la ruina")
	await esperar(0.8)
	print("fallas: ", fallas); quit()
