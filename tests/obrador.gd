extends "res://tests/ramas.gd"
## Las ramas Herrería y Pociones: elegir con un clic, tocar el ritmo, qué sale, y dejarlo a medias.
func boton(si: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = KEY_SPACE; e.pressed = si; j._unhandled_input(e)
func muestra(t: String): return j.obrador.muestras.filter(func(q): return q.tipo == t)[0]
func hacer() -> void:
	while j.obrador._volando: await process_frame
	while j.obrador.faena != null:
		var f = j.obrador.faena
		if f.va < f.notas.size() and f.ahora() >= f.notas[f.va].t: boton(f.notas[f.va].que == 0)
		await process_frame
func correr() -> void:
	create_timer(80.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	await empezar(); Op.no_falla = false; var M = load("res://scripts/mochila.gd"); M.guardado.clear()
	X.valores[6] = [1, 0]; j.mover("R6"); await esperar(0.8); await foto("p_todo"); var o = j.obrador; ver(o != null and o.muestras.size() == 9, "nueve ingredientes")
	j.cursor_forzado = muestra("menta").global_position; await esperar(0.5); await foto("p_encima")
	muestra("menta").usar(); await esperar(2.2); await foto("p_ritmo"); boton(true); boton(false); await hacer(); await esperar(0.4); await foto("p_queda")
	ver(o.olla == ["menta"] and muestra("hongo").sirve and not muestra("hueso").sirve, "quedan a la vista las que van con la menta"); muestra("hueso").usar(); ver(o.olla.size() == 1, "las otras no entran")
	j.cursor_forzado = muestra("hongo").global_position; await process_frame; await process_frame; var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true; e.position = Vector2(640, 60); j._unhandled_input(e); await esperar(0.2); ver(o.olla.size() == 2, "con un clic"); await hacer()
	ver(M.cuantos("curar") == 1 and o.olla.is_empty(), "sale la poción: %s" % [M.guardado.map(func(g): return [g.item.t, g.item.get("q")])]); await esperar(0.5); await foto("p_sale")
	muestra("luna").usar(); await esperar(0.7); ir(Vector3(0, 0, 14)); await esperar(0.2); ver(o.olla.is_empty() and o.faena == null, "si me voy, se pierde")
	j.mover("R5"); await esperar(1.0); o = j.obrador; ir(o.global_position + Vector3(0, 0, 2.8)); ver(o.cual == "yunque" and o.muestras.size() == 6, "seis para forjar"); j.cursor_forzado = muestra("baston2").global_position; await esperar(0.6); await foto("h_encima")
	muestra("baston2").usar(); await esperar(1.8); await foto("h_ritmo"); await hacer(); ver(M.cuantos("baston2") == 1, "sale el cayado"); await esperar(0.5); await foto("h_sale")
	j.mover("R0"); await process_frame; ver(j.obrador == null, "en las demás ramas no está")
	print("fallas: ", fallas); quit()
