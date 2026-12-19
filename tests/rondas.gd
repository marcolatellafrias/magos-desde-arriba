extends "res://tests/magia.gd"
## Los bichos, las rondas, el aprendiz, y la escena: uno carga, otro lo cubre.
func bicho(tipo: int, donde: Vector3):
	var i: int = j.dummies.size()
	for x in j.dummies: if x.get("tipo") == tipo and x.muerto: i = x.indice; break
	j.pasar("bicho", [i, tipo, donde])
	return j.dummies[i]
func vaciar() -> void:
	for x in j.dummies: x.esconder()
	for q in ["orbe", "doble", "puertas", "muro", "dardo", "haz", "raices"]:
		for n in puestos(q): n.queue_free()
	var m = j.mago
	m.conjuro.cortar(); m.conjuro.demorar(1.0); m.tiempo_extra = 0.0; m.vida = 100.0; m.caido = 0.0; m.empuje = Vector3.ZERO; m.fuego = 0.0
	m.global_position = Vector3(0, 0, 5); m.destino = m.global_position
	j.cursor_forzado = Vector3(0, 0, -3)
	await esperar(0.2)
func correr() -> void:
	j = load("res://main.tscn").instantiate()
	root.add_child(j); current_scene = j
	j.set_process_unhandled_input(false)
	await esperar(0.6)
	var m = j.mago
	for p in ["cabeza", "torso"]: pass
	# cada uno pega a su manera
	await vaciar(); var b = bicho(0, Vector3(0, 0.1, 1)); await esperar(3.0)
	ver(m.vida < 100 and m.vida > 40, "el duende llega y pega: %.0f" % m.vida)
	await vaciar(); b = bicho(1, Vector3(0, 0.1, -4)); await figura(F); await esperar(0.05)
	for i in 4: await hasta_pulso(); await figura(F)
	await esperar(1.0); ver(m.vida < 100, "el brujo tira: %.0f" % m.vida)
	await vaciar(); b = bicho(2, Vector3(0, 0.1, 1)); await esperar(1.6); await foto("r_ogro"); await esperar(1.4)
	ver(m.vida < 80 and m.global_position.distance_to(Vector3(0, 0, 5)) > 1.5, "el ogro te revolea: %.0f %s" % [m.vida, m.global_position])
	# el peso
	var lejos := []
	for t in 3:
		await vaciar(); b = bicho(t, Vector3(0, 0.1, -1)); b.set_physics_process(true); b.vida = 1e6
		var z0: float = b.global_position.z; tirar([V, V]); await esperar(0.7); lejos.append(z0 - b.global_position.z)
	ver(lejos[0] > lejos[1] and lejos[1] > lejos[2] * 1.5, "los pesados vuelan menos: %s" % [lejos])
	# la pared contra el dardo, y el viento que lo devuelve
	await vaciar(); tirar_en([H, H], Vector3(0, 0, 2)); await esperar(0.3); b = bicho(1, Vector3(0, 0.1, -4)); await esperar(4.0)
	ver(m.vida == 100.0, "la pared frena los dardos"); await foto("r_pared")
	await vaciar(); b = bicho(1, Vector3(0, 0.1, -5)); b.vida = 1e6
	while puestos("dardo").is_empty(): await physics_frame
	await esperar(0.35); var v0: float = b.vida; tirar([V]); await esperar(0.15); await foto("r_rebota"); await esperar(0.9)
	ver(m.vida == 100.0 and b.vida < v0 - 20, "el viento devuelve el dardo")
	# el ogro rompe la pared; los duendes la rodean
	await vaciar(); tirar_en([H], Vector3(0, 0, 2)); b = bicho(2, Vector3(0, 0.1, -1)); await esperar(5.5)
	ver(puestos("muro").is_empty() or puestos("muro")[0].aguante < 9.0, "el ogro gasta la pared")
	await vaciar(); tirar_en([H, H], Vector3(0, 0, 1)); b = bicho(0, Vector3(0, 0.1, -3)); await esperar(6.5)
	ver(m.vida < 100, "el duende la rodea: %.0f, frío %.2f" % [m.vida, b.frio])
	# rondas con el aprendiz
	await vaciar()
	j.oleadas.alternar(); ver(j.oleadas.activa and j.magos.size() == 2, "empieza, con el aprendiz")
	var a = j.magos[99]
	await esperar(6.5); ver(j.oleadas.quedan > 0, "vienen %d" % j.oleadas.quedan); await foto("r_ronda")
	var larga := 0
	var limite := Time.get_ticks_msec() + 25000
	while Time.get_ticks_msec() < limite and j.oleadas.ronda == 1:
		larga = maxi(larga, a.conjuro.cadena.size()); m.vida = 100.0; m._a_salvo = 1.0; a.vida = 100.0; await process_frame
	ver(larga >= 2, "el aprendiz encadena: %d" % larga)
	print("   ronda ", j.oleadas.ronda, " quedan ", j.oleadas.quedan)
	# cae y lo revivo, con poca o con mucha vida
	for n in [1, 5]:
		a._a_salvo = 0.0
		if a.muerto: await esperar(3.0)
		a._morir(Vector3.UP); await esperar(0.4)
		ver(a.espera_vida, "queda caído"); if n == 5: await foto("r_caido")
		var ps := []; for i in n: ps.append(9)
		m.mira = a.global_position; j.hechizos.lanzar(m, ps, n * 1.2, a.global_position * Vector3(1, 0, 1), 5)
		ver(not a.espera_vida and not a.muerto, "con %d vuelve con %.0f" % [n, a.vida])
		ver(a.vida < 30 if n == 1 else a.vida == 100, "   más cadena, más vida")
		await esperar(0.3)
	# le doy tiempo
	m.mira = a.global_position; j.hechizos.lanzar(m, [8, 8], 2.4, a.global_position * Vector3(1, 0, 1), 6)
	ver(a.conjuro.lento > 1.5 and m.conjuro.lento == 1.0, "el tiempo es para él")
	await esperar(0.5); await foto("r_tiempo")
	larga = 0
	for i in 600:
		larga = maxi(larga, a.conjuro.cadena.size()); m.vida = 100.0; a._a_salvo = 1.0; m._a_salvo = 1.0; await physics_frame
	print("   con tiempo llegó a ", larga)
	# caen todos
	m._a_salvo = 0.0; a._a_salvo = 0.0
	if not a.muerto: a._morir(Vector3.UP)
	m._morir(Vector3.UP); await esperar(0.6)
	ver(not j.oleadas.activa and not m.muerto and j.magos.size() == 1 and not j.dummies[0].muerto, "si caen todos, se termina y vuelven los muñecos")
	# rondas altas, a ver si aguanta
	j.oleadas.alternar(); j.oleadas.ronda = 9; j.oleadas.calma = 0.1
	var peor := 0.0; var suma := 0.0; var k := 0; var nacen := 0
	var ts := Time.get_ticks_msec()
	while Time.get_ticks_msec() - ts < 14000:
		m.vida = 100.0; m._a_salvo = 1.0; j.magos[99]._a_salvo = 1.0
		var t0 := Time.get_ticks_usec(); await process_frame; var ms := (Time.get_ticks_usec() - t0) / 1000.0
		peor = maxf(peor, ms); suma += ms; k += 1
		if k % 90 == 0: j.cursor_forzado = j.dummies[-1].global_position; tirar([F, F, V, F, R])
	await foto("r_nueve")
	ver(suma / k < 25.0, "ronda 9: medio %.1f ms, peor %.0f ms, quedan %d" % [suma / k, peor, j.oleadas.quedan])
	j.oleadas.alternar(); await esperar(0.5)
	ver(j.dummies.filter(func(x): return x.get("tipo") != null and not x.muerto).is_empty(), "al cortar no queda ninguno")
	print("fallas: ", fallas)
	quit()
func tirar_en(ps: Array, donde: Vector3) -> void:
	j.cursor_forzado = donde; tirar(ps); j.cursor_forzado = Vector3(0, 0, -3)
