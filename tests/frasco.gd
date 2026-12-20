extends "res://tests/magia.gd"
## Pociones que se tiran. Nada pelea: se pone todo a mano y se mira qué cambió.
func uno(apretada: bool) -> void:
	var k := InputEventKey.new(); k.physical_keycode = KEY_1; k.pressed = apretada; j._unhandled_input(k)
func rota(tipo: String, donde: Vector3) -> void:
	j.pasar("frasco", [root.get_node("Red").nuevo_id(), tipo, 2, donde + Vector3.UP, Vector3.ZERO, j.mago.quien])
	puesto().romper()
func puesto(): 
	for c in j.cosas.values(): if is_instance_valid(c) and c.get("calidad") != null and not c._roto: return c
	return null
func correr() -> void:
	create_timer(20.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	j = load("res://main.tscn").instantiate(); root.add_child(j); current_scene = j
	var M = load("res://scripts/mochila.gd"); var I = load("res://scripts/items.gd")
	await esperar(0.4); var m = j.mago; j.hud.ayuda = false
	M.guardado.clear(); M.agregar(I.nuevo("curar", 2, 2)); m.global_position = Vector3(0, 0, 4); m.destino = m.global_position
	m.vida = 20.0; uno(true); uno(false); ver(is_equal_approx(m.vida, 80.0), "un toque la toma: %.0f" % m.vida)
	j.cursor_forzado = Vector3(2, 0, -2); uno(true); await esperar(0.35); ver(j.apunta_frasco(), "manteniendo apunta"); await foto("p_apunta")
	m.vida = 20.0; uno(false); var f = puesto(); ver(f != null and M.cuantos("curar") == 0, "al soltar vuela")
	await esperar(0.25); await foto("p_vuela"); var fin = f.global_position
	while is_instance_valid(f) and not f._roto: fin = f.global_position; await physics_frame
	ver(Vector2(fin.x - 2, fin.z + 2).length() < 1.0, "cae donde apunté: %s" % fin); await foto("p_rota"); ver(m.vida < 25.0, "lejos no me moja")
	# a quién moja cada una
	var b = j.dummies[0]; b.global_position = Vector3(1, 0, 4); b.vida = 10.0; m.vida = 10.0
	rota("curar", m.global_position); ver(m.vida > 50 and b.vida > 50, "cura a los dos")
	rota("fuerza", m.global_position); ver(m.furia > 10 and b.furia > 10, "furia a los dos")
	rota("calma", m.global_position); ver(b.lento > 10 and m.tiempo_extra > 10, "calma: al bicho lo frena, a mí me alarga el pulso")
	j.pasar("bicho", [j.dummies.size(), 0, Vector3(1, 0.1, 5)]); var e = j.dummies[-1]
	ver(not b in e._rivales(), "tranquilo no les pega a los suyos"); e.pocima("fuerza", 5.0); ver(b in e._rivales(), "furioso sí")
	# muertos: levanta bichos de mi lado
	e._morir(Vector3.ZERO, 0, 1.0); rota("revivir", e.global_position); ver(j.dummies.any(func(x): return x.bando == m.quien and not x.muerto), "la de vuelta levanta bichos de mi lado")
	# telequinesis y viento
	j.pasar("frasco", [root.get_node("Red").nuevo_id(), "calma", 2, Vector3(-5, 2, 0), Vector3(0, 4, 0), m.quien]); f = puesto()
	j.cursor_forzado = Vector3(-5, 0, 0); m.mira = j.cursor_forzado; tirar([T]); await esperar(0.4)
	ver(is_instance_valid(f) and f._llevado() and not f._roto, "la telequinesis la ataja"); await foto("p_atajada")
	j.hechizos.soltar(m.quien); ver(f.linear_velocity.length() > 10, "y la tira: %.0f" % f.linear_velocity.length())
	print("fallas: ", fallas); quit()
