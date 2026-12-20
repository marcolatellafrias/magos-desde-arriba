extends "res://tests/ritos.gd"
## El caldero de arrastrar: sus tres desafíos, lo que sale, y lo que pasa si sale mal.
var M; var o
func soltar(t: String) -> void:  # como quien lo arrastra desde el inventario
	var p = j.mochila
	for g in M.guardado:
		if g.item.t == t: p._agarrar(Vector2(p.MARGEN + (g.x + 0.5) * p.CELDA, p.Y_GRILLA + (g.y + 0.5) * p.CELDA)); break
	j.cursor_forzado = o.global_position; p._soltar(Vector2(-400, 200))
func hasta(t: float) -> void:
	while o.fase == 1 and o._t < t: await process_frame
func sale() -> void:
	var l := 0
	while o.fase != 0 and l < 1500: l += 1; await process_frame
func correr() -> void:
	create_timer(90.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	await empezar(); M = load("res://scripts/mochila.gd"); Op.no_falla = false; M.guardado.clear(); X.valores = {}; j.mover("R6"); await esperar(1.0); o = j.olla
	ver(o != null and j.mochila.visible and M.cuantos("menta") >= 10, "caldero, inventario abierto e ingredientes"); await foto("o_todo")
	var n: int = M.cuantos("menta"); soltar("menta"); ver(o.adentro == ["menta"] and M.cuantos("menta") == n - 1, "arrastrar mete uno solo"); j.mochila._llevo = {"t": "hongo", "n": 1}; j.mochila._de_donde = {"x": 9, "y": 9}; await hasta(1.6); await foto("o_espera"); j.mochila._llevo = {}
	await hasta(2.2); soltar("hongo"); await hasta(3.3); soltar("menta"); await sale(); ver(M.cuantos("curar") == 1 and M.pocion("curar").item.q == 3, "a tiempo, perfecta"); await esperar(0.3); await foto("o_sale")
	soltar("menta"); await hasta(0.5); soltar("hongo"); await sale(); ver(m.males.has(0) and m.vida_max == 50.0, "a destiempo, te enferma: vida %d" % m.vida_max); await esperar(0.3); await foto("o_mal"); m.limpiar_males()
	m.vida = 100.0; soltar("hueso"); await sale(); ver(m.vida < 90.0, "lo que no va, explota"); await esperar(0.1); await foto("o_explota"); await esperar(3.0); ir(o.global_position + Vector3(0, 0, 3)); await esperar(0.5)
	soltar("luna"); await hasta(6.5); await sale(); ver(m.males.size() == 1, "si te pasás, también")
	m.limpiar_males(); X.valores[6] = [0, 1]; soltar("ceniza"); soltar("ceniza"); soltar("colmillo"); ver(o.fase == 2, "revolver empieza solo"); await esperar(0.3); ver(o.apretar(), "agarra la cuchara")
	var l := 0
	while o.fase == 2 and l < 2000:
		j.cursor_forzado = o.global_position + Vector3(cos(o._nada), 0, sin(o._nada)); l += 1; await process_frame
		if l == 60: await foto("o_revuelve")
	ver(o._total < 13.0 and o._volcado == 0, "siguiéndola: %.1f s, nota %.2f" % [o._total, o._nota_revuelto()]); await sale(); ver(M.cuantos("bomba") == 1, "sale la bomba")
	X.valores[6] = [0, 2]; soltar("ala"); soltar("menta"); soltar("ala"); await esperar(1.7); await foto("o_pide")
	while o.fase == 2:
		if o._t >= o._cuando(o._va): m.apretar_poder(o._pide[o._va])
		await process_frame
	await sale(); ver(M.cuantos("prisa") == 1 and not m.conjuro.activo(), "con los elementos sale la de prisa")
	ir(Vector3(0, 0, 16)); await esperar(0.3); ver(not j.mochila.visible, "lejos se cierra"); j.mover("R0"); await process_frame; ver(j.olla == null, "en las demás ramas no está")
	print("fallas: ", fallas); quit()
