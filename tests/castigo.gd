extends "res://tests/textos.gd"
func correr() -> void:
	create_timer(15.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	var O = load("res://scripts/opciones.gd"); ver(O.recarga and not O.castiga, "vienen activados"); O.ruta = "user://opciones_prueba.cfg"
	j = load("res://main.tscn").instantiate(); root.add_child(j); current_scene = j
	await esperar(0.4); var m = j.mago; var c = m.conjuro; m._a_salvo = 0.0
	var fallar := func(): c.cortar(); m.bloqueo = 0.0; c.presionar(F); for i in 4: c.tiempo = c.periodo(); c.presionar(F)
	tecla_de(KEY_K); ver(not O.castiga, "la K lo cambia"); await process_frame; await process_frame; await foto("t_a")
	fallar.call(); c.tiempo = c.periodo() * 0.5; c.presionar(F); await esperar(0.1)
	ver(not c.activo() and m.vida == 100.0 and m.caido <= 0.0 and m.bloqueo <= 0.0 and m.fuego <= 0.0 and not m.muerto, "fallar no me hace nada")
	tecla_de(KEY_K); fallar.call(); c.tiempo = c.periodo() * 0.5; c.presionar(F); await process_frame; ver(m.vida < 100.0 and m.caido > 0.0, "con castigo, como siempre: %.0f" % m.vida)
	print("fallas: ", fallas); quit()
