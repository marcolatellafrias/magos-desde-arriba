extends "res://tests/pergaminos.gd"
## Las ramas Efectos y Males.
func fig(e: String): return j.muestrario.figuras.filter(func(f): return f.de_base == e)[0]
func correr() -> void:
	create_timer(90.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	await empezar(); X.valores = {}; j.mover("R8"); await esperar(1.5); j.cursor_forzado = Vector3(0, 0, 17); await esperar(1.0); await foto("e_todo")
	var f = fig("congelado"); j.cursor_forzado = f.casa; await esperar(0.2); await foto("e_tarjeta"); num(KEY_1); await esperar(0.5); ver(f.estado == "mojado", "el fuego derrite al congelado: " + f.estado); num(KEY_3); await esperar(0.5); ver(f.estado == "electrocutado" and fig("piedra").estado == "electrocutado", "mojado, el rayo le pasa al de al lado"); await foto("e_rayo")
	await esperar(6.5); ver(f.estado == "congelado", "vuelve solo"); num(KEY_5); await esperar(0.5); ver(f.muerto, "la piedra lo quiebra"); await foto("e_quiebra"); await esperar(3.0); ver(not f.muerto and f.estado == "congelado", "y vuelve entero")
	for e in ["llamas", "frio", "raices"]: ver(fig(e).de_base == fig(e).estado, "no se gasta: " + e)
	j.hechizos.lanzar(m, [0], 1.0, fig("raices").casa, 1, 0); await esperar(1.5); ver(j.muestrario.figuras.any(func(q): return q.estado != q.de_base), "una bola de verdad también")
	j.mover("R9"); await esperar(1.5); j.cursor_forzado = Vector3(0, 0, 18); await esperar(1.0); await foto("m_todo"); var a = j.magos[99]
	j.cursor_forzado = j.muestrario.figuras[0].casa; await process_frame; await process_frame; boton(); await esperar(0.3); ver(m.males.has(0) and m.vida_max == 50.0, "un clic y la tenés"); ir(Vector3(2, 0, 16.5)); await esperar(4.5); ver(a.males.has(0), "se contagia"); await foto("m_puesto")
	m.alternar_mal(0); ver(m.vida_max == 100.0, "otro y se va"); m.alternar_mal(5); m.apretar_poder(0); ver(not m.conjuro.activo(), "silencio"); m.alternar_mal(11); m.alternar_mal(4); m.alternar_mal(8); await esperar(0.6); await foto("m_varios"); m._a_salvo = 0.0; m.recibir(400.0, Vector3.ZERO, 0, 0.0, -1, 1.0, 0.0); ver(not m.muerto and not m.males.has(11), "la vela te salva una vez")
	m._a_salvo = 0.0; m.recibir(400.0, Vector3.ZERO, 0, 0.0, -1, 1.0, 0.0); ver(m.muerto and m.males.has(5) and not m.males.has(8), "muerto: queda la maldición, se va la bendición")
	await esperar(4.0); ver(not m.muerto, "volvió"); m.limpiar_males(); ver(m.males.is_empty(), "limpio"); j.mover("R0"); await process_frame; ver(j.muestrario == null, "en las demás no están")
	print("fallas: ", fallas); quit()
