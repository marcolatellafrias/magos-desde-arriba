extends "res://tests/magia.gd"
## El rayo que se alimenta tocando. Sin peleas: el reloj del conjuro se mueve a mano.
func nota_bien(c, p: int) -> void:
	var n = c.la_frase()[c.indice]; c.tiempo = n[0] * c.periodo()
	if n[1] == 0: c.presionar(p)
	else: c.soltar(p)
func correr() -> void:
	create_timer(25.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	j = load("res://main.tscn").instantiate(); root.add_child(j); current_scene = j
	j.set_process_unhandled_input(false); await esperar(0.4); var m = j.mago; var c = m.conjuro; j.hud.ayuda = false
	m.global_position = Vector3(0, 0, 5); m.destino = m.global_position; j.cursor_forzado = Vector3(0, 0, -3); c.limite = 8
	c.elegidas[F] = 2; c.presionar(F); ver(c.rayo == 1.0 and c.indice == 1, "un toque lo prende"); c.soltar(F); ver(c.rayo == 1.0, "soltar no lo apaga")
	await esperar(0.3); var corto: float = m._chorro._largo; await foto("v_corto"); ver(absf(corto - 6.0) < 0.6, "empieza a media distancia: %.1f" % corto)
	for i in 3: nota_bien(c, F)
	ver(c.frase == 1 and c.indice == 0 and is_equal_approx(c.rayo, 1.9), "cuatro notas, otra frase: %.1f" % c.rayo)
	var vistas := {}
	for i in 60: vistas[c.frase] = true; nota_bien(c, F)
	ver(vistas.size() >= 6 and is_equal_approx(c.rayo, 10.0), "pasa por todas las frases y llega al tope: %s %.1f" % [vistas.keys(), c.rayo])
	while c.la_frase()[c.indice][1] != 0 or c.frase != 7: nota_bien(c, F)
	nota_bien(c, V) ; ver(c.cadena == [F, V] and c.figura == -1, "otra tecla en el pulso se mezcla")
	while c.la_frase()[c.indice][1] != 0: nota_bien(c, V)
	c.tiempo = (c.la_frase()[c.indice][0] - 0.1) * c.periodo(); await esperar(0.12); await foto("v_largo")
	m.global_position = Vector3(0, 0, 5); await esperar(0.1); ver(is_instance_valid(m._chorro) and m._chorro._largo > corto * 1.8, "llega más lejos: %.1f" % m._chorro._largo)
	var r: float = c.rayo; c._errados = 0; c.tiempo = (c.la_frase()[c.indice][0] - 0.4) * c.periodo(); c.presionar(F); ver(c.rayo < r and c.activo(), "a destiempo se achica")
	while c.la_frase()[c.indice][1] != 0: nota_bien(c, V)
	nota_bien(c, F); c.tiempo = c.la_frase()[c.indice][0] * c.periodo(); c.lanzar(); ver(not c.activo() and c.rayo == 0.0, "el clic lo descarga"); await foto("v_descarga"); await esperar(0.1); ver(not is_instance_valid(m._chorro), "y se apaga")
	c.presionar(F); for i in 3: c.avanzar(c.periodo() * 1.3)
	ver(not c.activo(), "tres errores seguidos y explota")
	print("fallas: ", fallas); quit()
