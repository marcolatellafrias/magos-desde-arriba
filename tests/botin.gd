extends "res://tests/coop.gd"
## Los cofres, lo tirado, la ropa y la poción de revivir, entre dos juegos: tests/coop.sh botin
func tipos() -> Array:
	var t = j.tirados.values().map(func(x): return [x.numero, x.item.t]); t.sort(); return t
func correr() -> void:
	if not await conectar(): return
	var M = load("res://scripts/mochila.gd"); var I = load("res://scripts/items.gd")
	var yo = j.mago; var otro = amigo()
	await anotar(1.5)
	# el amigo abre un cofre: lo que cae es lo mismo en los dos lados
	if not host: j.mago.global_position = j.cofres[1].global_position + Vector3(-1.5, 0, 1); j.mago.destino = j.mago.global_position; j.cofres[1].usar()
	await a_los(3.0); ver(j.cofres[1].abierto and j.botines["c1"].size() >= 3, "el cofre se abrió acá: %d" % j.botines["c1"].size())
	if not host: for c in j.botines["c1"]: j.pedir("tira", [c, j.mago.global_position + Vector3.UP, j.mago.global_position + Vector3(0, 0, 1)])
	print("   piso ", tipos())
	# los dos quieren lo mismo: se lo lleva uno solo
	await a_los(4.0); var t = j.tirados.values()[0]; var antes: int = M.cuantos(t.item.t); var n: int = t.numero
	j.pedir("toma", [n]); await a_los(5.0)
	ver(not j.tirados.has(n), "ya no está en el piso"); print("   me tocaron ", M.cuantos(t.item.t) - antes if is_instance_valid(t) else M.guardado.map(func(g): return [g.item.t, g.item.n]))
	# el host tira algo y lo junta el amigo
	await a_los(6.0); if host: j.tirar_item(I.nuevo("perdon"))
	await a_los(7.5); var p = j.tirados.values().filter(func(x): return x.item.t == "perdon"); ver(p.size() == 1, "lo tirado se ve acá: %s" % [tipos()])
	if not host and p.size() == 1: j.pedir("toma", [p[0].numero])
	await a_los(8.5); ver((M.cuantos("perdon") == 1) == (not host), "lo tiene el amigo")
	# el amigo se cambia de ropa y de bastón
	if not host: M.vestir(I.nuevo("salamandra")); M.vestir(I.nuevo("liebre")); M.vestir(I.nuevo("tiara")); M.vestir(I.nuevo("baston3"))
	await a_los(10.0); var suyo = otro if host else yo
	ver(suyo._ropa == ["salamandra", "liebre", "tiara"] and red.jugadores[suyo.quien].baston == 3, "se lo ve cambiado: %s" % [suyo._ropa])
	if fotos: await retrato(suyo, "c_vestido_%s" % ("host" if host else "amigo"))
	# al amigo le vuelan el bastón, y el host se lo trae
	if not host: yo._a_salvo = 0.0; yo.recibir(5.0, Vector3(16, 4, 0), 0, 0.0, 0, 1.0, 0.0)
	await a_los(10.5); ver(red.jugadores[suyo.quien].baston == -1 and suyo._baston.get_child_count() == 0, "se lo ve sin bastón")
	await a_los(11.5); var b = j.tirados.values().filter(func(x): return x.item.t == "baston3"); ver(b.size() == 1, "quedó tirado")
	if host and b.size() == 1: j.hechizos._agarrar(1, b[0].global_position, load("res://scripts/golpe.gd").con([2], 1.0))
	await a_los(13.0); ver(red.jugadores[suyo.quien].baston == 3 and j.tirados.values().all(func(x): return x.item.t != "baston3"), "el host se lo trajo")
	# poción de vuelta
	await a_los(13.5); j.cursor_forzado = Vector3(0, 0, 8)
	if host: j.oleadas.alternar()
	await a_los(14.5); if host: yo._a_salvo = 0.0; yo._perder_vida(999.0, Vector3.UP, 1, 2.0)
	await a_los(15.5); ver(j.magos[1].espera_vida, "cayó el host")
	if not host:
		yo._a_salvo = 30.0; yo.global_position = otro.global_position + Vector3(1, 0, 0); yo.destino = yo.global_position
		var habia: int = M.cuantos("revivir"); M.agregar(I.nuevo("revivir", 1, 2)); yo.tomar(M.pocion("revivir")); ver(M.cuantos("revivir") == habia, "la gasta: %d" % M.cuantos("revivir"))
	await a_los(16.5); ver(not j.magos[1].muerto and j.magos[1].vida > 30.0, "lo levantó la poción: %.0f" % j.magos[1].vida)
	if host: j.oleadas.alternar()
	await a_los(18.0); ver(not j.oleadas.activa, "se cortó")
	await anotar(18.5)
	print("fallas: ", fallas)
	quit()
