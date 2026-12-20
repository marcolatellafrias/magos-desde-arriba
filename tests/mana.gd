extends "res://tests/magia.gd"
## El maná. Sin peleas: el reloj del conjuro se mueve a mano.
func correr() -> void:
	create_timer(20.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	var M = load("res://scripts/mochila.gd"); var I = load("res://scripts/items.gd"); var P = load("res://scripts/poderes.gd")
	j = load("res://main.tscn").instantiate(); root.add_child(j); current_scene = j
	j.set_process_unhandled_input(false); await esperar(0.4); var m = j.mago; var c = m.conjuro; j.hud.ayuda = false
	M.sin_tope = false; M.al_toque = false; m.ajustar(); ver(c.limite == 5 and c.mana == 5.0, "arranca lleno: %.1f" % c.mana)
	m.set_process(false)
	c.presionar(F); ver(c.mana == 4.0, "un eslabón, uno")
	c.tiempo = c.periodo(); c.presionar(F); ver(is_equal_approx(c.mana, 3.5), "perfecto, la mitad: %.2f" % c.mana)
	c.tiempo = c.periodo() * 1.2; c.presionar(F); ver(is_equal_approx(c.mana, 2.5), "el que sale bien, uno")
	c.tiempo = 0.0; c.avanzar(0.4); ver(is_equal_approx(c.mana, 2.5), "casteando no vuelve"); m.set_process(true); await esperar(0.1); await foto("m_medio"); m.set_process(false)
	for i in 2: c.tiempo = c.periodo() * 1.2; c.presionar(F)
	c.tiempo = c.periodo(); c.presionar(F); ver(c.cadena.size() == 5 and c.activo(), "sin maná no suma, y no castiga"); await foto("m_seco")
	c.lanzar(); c.avanzar(0.3); var a: float = c.mana; c.avanzar(0.3); c.avanzar(1.0); ver(a == 0.5 and is_equal_approx(c.mana, 1.8), "después de una pausa vuelve: %.2f" % c.mana)
	c.vuelve = 1.5; c.avanzar(1.0); ver(is_equal_approx(c.mana, 3.3), "con el anillo, más rápido: %.2f" % c.mana); c.avanzar(9.0); ver(c.mana == 5.0, "no se pasa")
	# lo que se mantiene se apaga solo
	var pifias := [0]; c.pifia.connect(func(_a, _b): pifias[0] += 1)
	c.elegidas[F] = 2; c.presionar(F); var antes: float = c.mana; c.avanzar(0.2); ver(c.mana < antes, "el rayo gasta con el tiempo"); c.mana = 0.01; c.avanzar(0.2); ver(not c.activo() and pifias[0] == 0, "y sin maná se apaga, sin explotar")
	c.elegidas[P.VIDA] = 1; c.mana = 1.0; c.presionar(P.VIDA); c.tiempo = c.periodo(); c.soltar(P.VIDA); c.mana = 0.0; c.tiempo = c.periodo() * 3.2; c.avanzar(0.2); ver(not c.activo() and pifias[0] == 0, "el aura también")
	c.elegidas.erase(F); c.mana = 0.0; m.tomar(M.pocion("mana")); ver(c.mana == 5.0, "la poción lo llena")
	M.vestir(I.nuevo("pozo")); M.vestir(I.nuevo("rocio")); m.ajustar(); ver(c.limite == 7 and c.vuelve == 1.5, "collar y anillo: %d %.1f" % [c.limite, c.vuelve])
	print("fallas: ", fallas); quit()
