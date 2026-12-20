extends "res://tests/ritos.gd"
## La rama Timing: cada forma de mostrar el ritmo, lento y rápido, y la ayuda que se va sola.
func correr() -> void:
	create_timer(90.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	var K = load("res://scripts/compas.gd")
	await empezar(); Op.no_falla = false; X.valores = {}; j.mover("R10"); await esperar(0.5); ver(X.puesto == 10 and m.gemas == [F, 3, 1], "la rama, con fuego, rayo y viento")
	ir(Vector3(0, 0, 8)); await esperar(1.0); j.cursor_forzado = m.global_position + Vector3(2.6, 0, -2.2)
	for i in 6:
		X.valores[10] = [i, 0, 0]; await process_frame; await process_frame
		ver(m.circulo.visible == (i == 5), "%d: el círculo del piso, %s" % [i, "sí" if i == 5 else "no"])
		c.cortar(); await esperar(0.7); m.apretar_poder(F); m.soltar_poder(F); while c.tiempo < c.periodo() * 0.6: await process_frame
		await foto("t_%da" % i)
		while c.tiempo < c.periodo(): await process_frame
		await foto("t_%db" % i); m.apretar_poder(3); ver(c.figura == 3, "sigue el rayo")
		while c.figura == 3:
			if c.tiempo >= c.periodo() * c.notas()[c.indice][0]: m.apretar_poder(3); m.soltar_poder(3); if i in [0, 2]: await foto("t_%dc" % i)
			await process_frame
		c.cortar(); await esperar(0.7); m.apretar_poder(1); while c.tiempo < c.periodo() * 0.7: await process_frame
		await foto("t_%dd" % i); m.soltar_poder(1); c.cortar(); await esperar(0.3)
	X.valores[10] = [1, 0, 0]; j.mover("F2"); await esperar(0.7); m.apretar_poder(F); var lento: float = c.periodo(); await esperar(0.3); await foto("t_lenta"); c.cortar()
	j.mover("F2"); await esperar(0.7); m.apretar_poder(F); ver(c.periodo() < lento * 0.45, "velocidad: %.2f y %.2f" % [lento, c.periodo()]); await esperar(0.2); await foto("t_rapida"); c.cortar()
	X.valores[10] = [0, 0, 1]; K.olvidar(); ver(K.ayuda(F) == 1.0, "al principio se ve"); for q in 8: K.toco(F, 2)
	ver(K.ayuda(F) < 0.01 and K.ayuda(1) == 1.0, "lo que ya te sale se borra; lo demás, no"); K.erro(F); ver(K.ayuda(F) > 0.3, "si errás, vuelve")
	j.mover("R6"); await esperar(0.2); ver(m.circulo.visible, "en las demás ramas, el círculo")
	print("fallas: ", fallas); quit()
