extends "res://tests/textos.gd"
func correr() -> void:
	create_timer(25.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	var O = load("res://scripts/opciones.gd"); var P = load("res://scripts/poderes.gd"); ver(O.no_falla, "viene activado"); O.ruta = "user://opciones_prueba.cfg"
	j = load("res://main.tscn").instantiate(); root.add_child(j); current_scene = j; await esperar(0.3)
	var m = j.mago; m.set_process(false); tecla_de(KEY_G); ver(m.conjuro.no_falla, "la G lo prende"); await process_frame; await process_frame; await foto("t_g")
	var C = load("res://scripts/conjuro.gd"); var mal := [0]; var sale := []
	for quiebra in [0.07, 0.6, 9.0]:  # apurado, a destiempo, tardísimo
		for p in P.CANTIDAD:
			for como in P.modos(p):
				var c = C.new(); c.no_falla = true; c.limite = 5; c.sin_fin = true; c.al_toque = true; c.elegidas[p] = como; mal[0] = 0; sale.clear()
				c.pifia.connect(func(_a, por): mal[0] += 1; print("  pifia ", P.NOMBRES[p], " ", como, " ", por)); c.lanzado.connect(func(cad, pot, cal, ab, _m): sale.append([cad.size(), cal, ab]))
				var pasa := func(): var t := 0.0; while t < quiebra: c.avanzar(0.05); t += 0.05
				var toques := 0
				while c.cadena.size() < 5 and toques < 60 and c.rayo <= 0.0:
					c.presionar(p); pasa.call(); c.soltar(p); pasa.call(); toques += 1
				if c.rayo > 0.0:
					for i in 12: c.presionar(p); pasa.call(); c.soltar(p); pasa.call()
					if mal[0] > 0: ver(false, "prendido %s %d a %.2f" % [P.NOMBRES[p], como, quiebra])
				elif P.SOSTENIDOS.has(como):  # sin tocarlo, se apaga solo: no es fallar
					if mal[0] > 0: ver(false, "explotó %d" % como)
				else:
					var n: int = c.cadena.size(); c.lanzar()
					if mal[0] > 0 or n < 5 or sale.size() != 1 or sale[0][1] == 0 or sale[0][2] or absf(c.tiempo) > 0.01: ver(false, "%s %d a %.2f: %d pifias, %d, %s" % [P.NOMBRES[p], como, quiebra, mal[0], n, sale])
	ver(true, "todos los poderes y variantes, mal tocados, llegan a cinco o siguen prendidos")
	var c = C.new(); c.no_falla = true; c.lanzado.connect(func(cad, _p, cal, ab, _m): sale.append([cad.size(), cal, ab])); sale.clear(); c.presionar(13); c.presionar(F); c.lanzar(); ver(sale == [[1, 1, false]], "con otra tecla y a medio hacer, sale entero: %s" % [sale])
	print("fallas: ", fallas); quit()
