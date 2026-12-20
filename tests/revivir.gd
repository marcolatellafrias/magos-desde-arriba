extends "res://tests/ramas.gd"
## La rama Revivir, los ítems con cuerpo, los cofres y revisar muertos. Sin peleas.
func clic() -> void:
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true; e.position = Vector2(640, 250); j._unhandled_input(e)
func correr() -> void:
	create_timer(70.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	await empezar(); var M = load("res://scripts/mochila.gd"); var I = load("res://scripts/items.gd"); Op.no_falla = false; X.valores = {}
	# ítems con cuerpo
	j.tirar_item(I.nuevo("baston2"), Vector3(1.5, 0, 4)); j.tirar_item(I.nuevo("hongo"), Vector3(-1.2, 0, 4)); j.tirar_item(I.nuevo("lana"), Vector3(0, 0, 3)); await esperar(1.2)
	var t = j.tirados.values()[0]; ver(t.cuerpo.global_position.y < 0.6 and t.cuerpo.linear_velocity.length() < 0.5 and t.global_position.distance_to(Vector3(1.5, 0, 4)) < 1.6, "el bastón cayó y se quedó quieto: %s" % t.global_position); sacar("v_piso", m.global_position); print("puesto ", M.puesto.keys().map(func(q): return M.puesto[q].get("t", "-")))
	ver(j.hechizos._mas_cercanos(t.global_position, 2.0, 3, false, 1).has(t.cuerpo), "la telequinesis lo puede agarrar")
	t.usar(); ver(M.guardado.any(func(g): return g.item.t == "baston2"), "se junta")
	# cofre
	ir(Vector3(0, 0, 5)); M.guardado.clear(); var cofre = j.cofres[1]; ir(cofre.global_position + Vector3(-1.5, 0, 1)); cofre.usar(); await esperar(0.5); ver(j.botin.visible and j.mochila.visible and j.botin.cosas().size() >= 3 and cofre.abierto, "el cofre se abre al lado del inventario"); await foto("v_cofre")
	var n: int = j.botin.cosas().size(); j.botin.llevar(j.botin.cosas()[0]); ver(j.botin.cosas().size() == n - 1 and M.guardado.size() == 1, "me llevo una")
	j.pedir("mete", [j.botin.clave, I.nuevo("perdon")]); ver(j.botin.cosas().size() == n, "y dejo otra"); tecla_de(KEY_SPACE); ver(j.botin.cosas().is_empty() and M.cuantos("perdon") == 1, "espacio: todo"); ir(Vector3(0, 0, 5)); await process_frame; await process_frame; ver(not j.botin.visible and not cofre.abierto, "al irme se cierra"); j.mochila.hide()
	# un bicho muerto
	I._azar.seed = 3; for k in 2: Juego_bicho(k)
	await esperar(0.6); var sacos: Array = j._sacos.values(); ver(sacos.size() == 2, "los muertos se revisan: %s" % [j.botines.keys()]); if sacos.size() > 0: ir(sacos[0].global_position + Vector3(0, 0, 1)); sacos[0].usar(); await esperar(0.6); await foto("v_muerto"); j.botin.llevar_todo(); await esperar(0.1); ver(j._sacos.size() == 1, "vacío, deja de ser uno")
	j.mochila.hide(); await process_frame
	# la rama
	X.valores = {4: [4, 0, 0, 0]}; j.mover("R4"); await esperar(0.8); var bot = j.magos[99]; ver(bot.espera_vida and j.botines.has("j99") and bot.bolsa.is_empty(), "el aprendiz está caído, con sus cosas: %d" % j.botines.get("j99", []).size())
	var vara: Array = j.tirados.values().filter(func(x): return x.item.t == "baston1"); var carne: Array = j.tirados.values().filter(func(x): return x.item.t == "carne"); ver(vara.size() == 1 and carne.size() == 3, "la vara al lado, y carne"); await foto("v_caido")
	ir(Vector3(0.6, 0, 1)); j._sacos["j99"].usar(); await esperar(0.6); await foto("v_saquear"); var palo: Array = j.botin.cosas().filter(func(x): return x.has("suelto")); j.botin.llevar(palo[0]); ver(j.tirados.values().all(func(x): return x.item.t != "baston1") and M.guardado.any(func(g): return g.item.t == "baston1"), "se la saco del cuerpo y ya no está en el piso"); j.mochila.hide()
	var r = j.ruinas[0]; j.pedir("tira", [I.nuevo("carne"), r.global_position + Vector3(2, 1, 0), r.global_position]); for x in carne: if is_instance_valid(x): x.cuerpo.global_position = r.global_position + Vector3(1, 0.5, 0); break
	await esperar(1.2); ver(r.ofrendas >= 1, "la carne en el altar: %d" % r.ofrendas); var poca: float = r._plazo; r.ofrendas = 0; r._componer(); r._vestir(); ver(r._plazo < poca, "da más sangre")
	# débil: cortar temprano
	ir(r.global_position + Vector3(-1, 0, 1)); await esperar(0.5); await rezar(r, 10); await esperar(0.1); await foto("v_ritual"); clic(); ver(not bot.muerto and bot.vida_max < 90.0 and bot.vida == bot.vida_max and j.ruinas[0].estado == 3, "lo corto y vuelve débil: vida %d, %s" % [bot.vida_max, bot.puntos]); ver(bot.bolsa.size() == 7, "con sus cosas, menos la vara"); await esperar(0.5); await foto("v_volvio")
	# sin lo ganado y con menos cosas
	j.mover("F3"); await esperar(0.5); bot = j.magos[99]; ver(m.vida_max == 140.0 and bot.vida_max == 140.0 and bot.muerto, "con lo ganado: %d" % m.vida_max); r = j.ruinas[0]; r.contar(["abre"]); r.contar(["trae", 99, 0.5]); ver(bot.vida_max == 120.0, "vuelve con la mitad de lo ganado: %d" % bot.vida_max)
	print("fallas: ", fallas); quit()
func bicho(tipo: int, donde: Vector3):
	var i: int = j.dummies.size(); j.pasar("bicho", [i, tipo, donde]); return j.dummies[i]
func Juego_bicho(k: int) -> void:
	var b = bicho(k + 1, Vector3(3.0 * k - 1.5, 0.1, 1)); var antes: int = j._sacos.size()
	b._morir(Vector3.ZERO, -1, 0.0)
	if j._sacos.size() == antes: j.pasar("botin", ["m%d" % j._muertes, [{"t": "ojo", "n": 1}, {"t": "luna", "n": 2}], k + 1])
