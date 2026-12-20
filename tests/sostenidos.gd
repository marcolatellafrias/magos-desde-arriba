extends "res://tests/magia.gd"
## Las zonas y los rayos de fuego. Sin peleas: el reloj del conjuro se mueve a mano.
func correr() -> void:
	create_timer(25.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	j = load("res://main.tscn").instantiate(); root.add_child(j); current_scene = j
	j.set_process_unhandled_input(false); await esperar(0.4); var m = j.mago; var c = m.conjuro; j.hud.ayuda = false
	m.global_position = Vector3(0, 0, 5); m.destino = m.global_position; j.cursor_forzado = Vector3(2, 0, -3)
	var P = load("res://scripts/poderes.gd"); var pif := [0]; c.pifia.disconnect(m._al_pifiar); c.pifia.connect(func(_a, _b): pif[0] += 1)
	j.hud._abierta = m.gemas.find(F); await process_frame; await process_frame; await foto("z_menu"); j.hud._abierta = -1
	m.set_process(false)
	for modo in P.SOSTENIDOS:
		var r: Dictionary = P.SOSTENIDOS[modo]; var n: String = P.dice(F, modo); pif[0] = 0
		var nuevo := func(golpes: int): c.cortar(); c.elegidas[F] = modo; c.presionar(F); for i in golpes: c.tiempo = c.periodo(); c.presionar(F)
		nuevo.call(0); var p0: float = c.periodo(); var f0: float = c.rayo
		nuevo.call(6); ver(c.activo() and c.rayo >= f0 and (c.rayo > 2.5) == r.has("suma"), "%s: seis toques, fuerza %.1f, inestable %.2f" % [n, c.rayo, c.inestable])
		ver((c.periodo() < p0 - 0.01) == (r.has("acelera") and r.has("suma")), "   pulso %.2f a %.2f" % [p0, c.periodo()])
		var f: float = c.rayo; var q: float = c.inestable; c.tiempo = 0.0
		for i in 18: c.avanzar(0.1)
		ver(c.activo() and (c.rayo < f - 0.1) == r.has("baja") and (c.rayo > f + 0.1) == r.has("solo") and (c.inestable > q) == r.has("sube"), "   1,8 s sin tocar: %.1f a %.1f, inestable %.2f" % [f, c.rayo, c.calor()])
		for i in 300: c.avanzar(0.1)
		ver(not c.activo() == (r.has("limite") or r.has("baja") or r.has("sube")) and (pif[0] == 1) == (r.has("limite") or r.has("sube")), "   mucho sin tocar: %s" % ("explota" if pif[0] else "se apaga" if not c.activo() else "sigue"))
		pif[0] = 0; nuevo.call(4); f = c.rayo; q = c.inestable; c.tiempo = c.periodo() * 0.5; c.presionar(F)
		ver((pif[0] == 1) == r.has("limite") and (c.activo() and c.rayo < f) == r.has("error") and (c.inestable > q) == r.has("salto"), "   tocar mal: %s" % ("explota" if pif[0] else "fuerza %.1f, inestable %.2f" % [c.rayo, c.inestable]))
		pif[0] = 0; nuevo.call(3); c.lanzar(); ver(not c.activo() and pif[0] == 0, "   el clic lo corta")
	# cómo se ven
	for e in [[5, 9, "z_zona"], [7, 14, "z_paso"], [8, 3, "z_salvaje"]]:
		c.cortar(); c.elegidas[F] = e[0]; c.presionar(F); for i in e[1]: c.tiempo = c.periodo(); c.presionar(F)
		if e[0] == 8: c._crecer(7.0); c.inestable = 0.7
		m.caido = 0.0; m.empuje = Vector3.ZERO; m.vida = 100.0; m.fuego = 0.0; m.set_process(true); m.global_position = Vector3(0, 0, 5); m.destino = m.global_position; c.tiempo = 0.0; await esperar(0.35); await foto(e[2]); m.set_process(false)
		if e[0] == 5: ver(m._anillo != null and m._chorro == null, "la zona gira: %d" % m._anillo._bolas.size()); c.lanzar(); m._sostener(0.0); ver(m._anillo == null and puestos("orbe").is_empty(), "y al cortarla no sale nada")
	print("fallas: ", fallas); quit()
