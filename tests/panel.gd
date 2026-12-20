extends "res://tests/textos.gd"
## La X abre y cierra con clic, las universales a la derecha, y el tamaño de la ruina.
func correr() -> void:
	load("res://scripts/opciones.gd").ruta = "user://opciones_prueba.cfg"
	j = load("res://main.tscn").instantiate(); root.add_child(j); current_scene = j; await esperar(0.4)
	j.mover("R3"); await esperar(0.8); ver(j.ruinas.all(func(q): return not q.adentro(j.mago)), "se nace afuera"); j.mago.global_position = j.ruinas[0].global_position; j.mago.destino = j.mago.global_position; await esperar(1.0); await foto("p_cerrado")
	var x := Vector2(24, 24)
	j.hud.clic(x); await process_frame; await process_frame; ver(j.hud.ramas, "clic en la X abre"); await foto("p_abierto")
	j.hud.clic(x); await process_frame; await process_frame; ver(not j.hud.ramas, "y otro la cierra")
	var M = load("res://scripts/mochila.gd"); var antes: bool = M.sin_tope
	j.hud.clic(j.hud._zonas.filter(func(z): return z[1] == "J")[0][0].get_center()); ver(M.sin_tope != antes, "a la derecha, con clic")
	# pociones y herrería con y sin «no podés fallar»: se toca todo tarde
	var Op = load("res://scripts/opciones.gd"); var lleva := {}
	for tipo in load("res://scripts/items.gd").TIPOS:
		if load("res://scripts/items.gd").TIPOS[tipo].has("ritmo"): lleva[tipo] = 1
	for cual in ["caldero", "yunque"]:
		for con in [true, false]:
			var f = load("res://scripts/faena.gd").new(cual, lleva); f.no_falla = con; var sale := [-1]; f.termino.connect(func(q): sale[0] = q)
			for i in 400:
				for k in 20: f.avanzar(0.05)
				f.apretar(); f.avanzar(0.05); f.soltar()
			ver(sale[0] == (2 if con else 0), "%s, no fallar %s: calidad %d" % [cual, con, sale[0]])
	# la ruina: si no tocás, te espera; sin el toggle, se sella
	var r = j.ruinas[0]; r.suceder(["nueva", 5]); Op.no_falla = true; j.mago.apretar_poder(r.notas[0].p); r.set_process(false)
	for i in 200: r._sonar(0.05)
	ver(r.estado == 1, "la ruina te espera"); Op.no_falla = false
	for i in 200: r._sonar(0.05)
	ver(r.estado == 2, "y sin eso se sella")
	await process_frame; await process_frame; await foto("p_t")
	tecla_de(KEY_T); await esperar(0.5); var n = current_scene; ver(n != j and n.mago != null, "la T arma el nivel de nuevo")
	Op.leer(); ver(Op.experimento == 3, "en la misma rama"); j = n; j.mover("R3"); ver(j.ruinas[0].estado == 0, "con la ruina lista")
	print("fallas: ", fallas); quit()
