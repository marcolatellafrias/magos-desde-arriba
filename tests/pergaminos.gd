extends "res://tests/ritos.gd"
## Los cuatro pergaminos: se dibujan caminando, y hacen lo suyo.
func num(k: int) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = true; j._unhandled_input(e)
func escribir(k: int, foto_en := "", camina := Vector3.ZERO):
	num(KEY_1 + k); await process_frame; var p = j.pergaminos[m.quien]; var desde: Vector3 = m.global_position; m.destino = desde + camina
	for l in p._s.lineas:
		if p.listo: break
		j.cursor_forzado = p.to_global(Vector3(l[0].x, 0, l[0].y)); boton()
		for q in load("res://scripts/sello.gd").repartir(l, 0.1):
			if p.listo or not is_instance_valid(p): break
			j.cursor_forzado = p.to_global(Vector3(q.x, 0, q.y)); await process_frame
		for q in 8: if is_instance_valid(p) and not p.listo: j.cursor_forzado = p.to_global(Vector3(l[-1].x, 0, l[-1].y)); await process_frame
		p._dibujo = false
		if foto_en != "" and l == p._s.lineas[mini(1, p._s.lineas.size() - 1)]: await foto(foto_en)
	return p
func bicho(tipo: int, donde: Vector3):
	var i: int = j.dummies.size(); j.pasar("bicho", [i, tipo, donde]); return j.dummies[i]
func correr() -> void:
	create_timer(80.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	await empezar(); X.valores = {}; j.mover("R7"); await esperar(0.5); await foto("p_rama")
	ir(Vector3(-6, 0, 6)); await esperar(0.5)
	var p = await escribir(0, "p_dibujo", Vector3(9, 0, 0)); ver(p.listo and m.global_position.x > -5.0, "el ojo, dibujado caminando: %.1f" % m.global_position.x)
	m.apretar_poder(0); ver(not m.conjuro.activo(), "mientras, no se castea")
	ir(Vector3(0, 0, 5)); var b := [bicho(0, Vector3(-1, 0.1, -2)), bicho(0, Vector3(1.2, 0.1, -3)), bicho(2, Vector3(0, 0.1, -5))]; await esperar(0.6); j.cursor_forzado = Vector3(0, 0, -3); boton(); ver(not j.pergaminos.has(m.quien), "sale con el clic"); await esperar(0.75); await foto("p_ojo"); await esperar(2.0); ver(b[0].muerto and b[1].muerto, "y los vuelve piedra"); await esperar(3.5)
	b = [bicho(0, Vector3(-3, 0.1, 0)), bicho(0, Vector3(3, 0.1, 1))]; await esperar(0.7); await escribir(1); await esperar(0.6); ver(j.parado > 1.0, "la hora quieta"); var a: Vector3 = b[0].global_position; b[0].vida = 500.0; b[0].recibir(5.0, Vector3(-30, 4, 0)); await esperar(1.0); ver(b[0].global_position.distance_to(a) < 0.01, "no se mueven"); await foto("p_hora"); while j.parado > 0.0: await process_frame
	await esperar(0.5); ver(b[0].global_position.distance_to(a) > 2.0, "y el golpe le llega después")
	await escribir(2); await esperar(0.1); m.vida = 100.0; for d in b: d.vida = 60.0; d.muerto = false; d.global_position = Vector3(randf_range(-2, 2), 0.1, -3)
	j.cursor_forzado = Vector3(0, 0, -3); boton(); await esperar(1.5); await foto("p_fosa"); await esperar(2.6); ver(b.all(func(d): return d.muerto), "la fosa se los lleva")
	b = [bicho(0, Vector3(-4, 0.1, -1)), bicho(2, Vector3(4, 0.1, -2))]; await escribir(3); m.vida = 60.0; b[1].global_position = m.global_position + Vector3(4, 0.1, -5); b[0].global_position = m.global_position + Vector3(-4, 0.1, -5); await esperar(1.25); await foto("p_luna"); var v: float = m.vida; await esperar(1.0); ver(b[1].vida < b[1].vida_max, "la luna los desangra")
	await esperar(7.0); num(KEY_1); await esperar(0.5); j.pergaminos[m.quien]._queda = 0.05; await esperar(0.3); ver(j.pergaminos.is_empty(), "si se quema, se pierde")
	print("fallas: ", fallas); quit()
