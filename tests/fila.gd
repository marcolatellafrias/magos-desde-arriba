extends "res://tests/textos.gd"
func correr() -> void:
	create_timer(25.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	var M = load("res://scripts/mochila.gd"); var O = load("res://scripts/opciones.gd"); O.ruta = "user://opciones_prueba.cfg"
	j = load("res://main.tscn").instantiate(); root.add_child(j); current_scene = j; await esperar(0.4)
	var m = j.mago; var c = m.conjuro; O.castiga = false; m.set_process(false)
	var sacar := func(n: String):
		for i in 25: await process_frame
		var img := root.get_texture().get_image(); var h := img.get_height(); var w := img.get_width(); img.get_region(Rect2i(w / 5, int(h * 0.76), w * 3 / 5, int(h * 0.24))).save_png("user://f_%s.png" % n)
	var fuego := func(): c.tiempo = c.periodo() * 1.2; c.presionar(F)
	ver(M.sin_tope and M.al_toque and c.limite == 5 and c.sin_fin and c.al_toque, "las dos prendidas"); await sacar.call("l_lleno")
	for i in 3: fuego.call()
	ver(c.mana == 2.0, "casteando ocupa círculos"); await sacar.call("l_tres")
	for i in 5: fuego.call()
	ver(c.cadena.size() == 8 and c.extra == 3 and c.activo(), "al llegar al tope crecen: %d" % c.extra); await sacar.call("l_ocho")
	c.cortar(); c.avanzar(0.01); ver(c.mana == 5.0 and c.extra == 0, "se recarga de golpe y vuelven a ser cinco")
	tecla_de(KEY_J); ver(not c.sin_fin and c.al_toque, "la J pone el tope")
	for i in 7: fuego.call()
	ver(c.cadena.size() == 5, "con tope, cinco"); await sacar.call("l_tope"); c.cortar(); c.avanzar(0.01); ver(c.mana == 5.0, "recarga igual")
	tecla_de(KEY_J); tecla_de(KEY_L); for i in 7: fuego.call()
	ver(c.cadena.size() == 7, "sin recarga, crecen igual"); c.cortar(); c.avanzar(0.01); ver(c.mana < 1.0, "y después hay que esperar: %.2f" % c.mana); await sacar.call("l_vacio")
	c.mana = 5.0; c.racha = 2; fuego.call(); c.tiempo = c.periodo(); c.presionar(V); c.tiempo = c.periodo(); c.soltar(V); c.tiempo = c.periodo(); c.presionar(3); c.tiempo = 0.5 * c.periodo(); c.presionar(3); await sacar.call("l_notas")
	ver(j.hud._textos.is_empty(), "ni un cartel")
	c.cortar(); m.set_process(true); c.presionar(F); c.presionar(F); await process_frame; ver(j.hud._textos.is_empty() and not c.activo(), "ni al fallar")
	print("fallas: ", fallas); quit()
