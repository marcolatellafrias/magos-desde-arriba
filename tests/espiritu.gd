extends "res://tests/rondas.gd"
## Sólo lo de la 0.9: los dibujos de los dos hechizos por elemento, y los soldados fantasma.
const S := 13
func soldados() -> Array: return j.dummies.filter(func(x): return x.get("golpe") != null and not x.muerto)
func correr() -> void:
	j = load("res://main.tscn").instantiate()
	root.add_child(j); current_scene = j
	j.set_process_unhandled_input(false)
	await esperar(0.6)
	var m = j.mago; var po = load("res://scripts/poderes.gd")
	ver(not po.se_mezcla([F], S) and po.se_mezcla([S], F) and po.se_mezcla([S, F], S) and not po.se_mezcla([S], H), "con quién se mezcla")
	ver(golpes([S, S, F, S, F]).size() == 2, "volver al espíritu es otro soldado")
	m.gemas.assign([F, 9, S, R]); await foto("e_tarjetas")
	m.apretar_poder(F); await esperar(0.5); await foto("e_manteniendo"); m.conjuro.cortar(); m.soltar_poder(F)
	var tab = root.find_children("*", "PanelInventario", true, false)
	if not tab.is_empty(): tab[0].show(); await foto("e_tab"); tab[0].hide()
	# tres tamaños, cada uno con algo
	await vaciar(); j.hud.ayuda = false
	j.cursor_forzado = Vector3(-5, 0, 1); tirar([S], 1.5); j.cursor_forzado = Vector3(-1, 0, 1); tirar([S, S, F], 6.0)
	j.cursor_forzado = Vector3(4.5, 0, -1); tirar([S, S, S, S, P, R], 20.0); await esperar(1.6)
	ver(soldados().size() == 3, "tres soldados"); print("   tallas ", soldados().map(func(x): return snappedf(x.talla, 0.01))); await foto("e_tres")
	# pelean, queman, y se van
	await vaciar(); j.cursor_forzado = Vector3(0, 0, 0); var b = bicho(2, Vector3(0, 0.1, -3)); b.vida = 1000.0; print("   mago ", m.muerto, " ", m.vida, " ", m.nivel); tirar([S, S, F], 6.0)
	var ardio := false; var t0 := Time.get_ticks_msec(); var sacada := false
	while Time.get_ticks_msec() - t0 < 5000:
		await process_frame
		ardio = ardio or b.fuego > 0.0
		if not sacada and b.vida < 1000.0: sacada = true; await esperar(0.05); await foto("e_pelea")
	ver(b.vida < 960 and ardio, "le pega al ogro y lo quema: %.0f" % b.vida)
	if soldados().is_empty(): print("fallas: sin soldado"); quit(); return
	var s = soldados()[0]; print("   vida del soldado ", snappedf(s.vida, 1), " de ", s.vida_max)
	ver(s.vida < s.vida_max, "y el ogro a él"); s.dura = 0.1; await esperar(0.3); ver(soldados().is_empty(), "se va cuando se le acaba")
	var n: int = j.dummies.size(); tirar([S]); await esperar(0.2); ver(j.dummies.size() == n and soldados().size() == 1, "reusa el lugar")
	for i in 7: tirar([S])
	await esperar(0.2); ver(soldados().size() == 5, "cinco como mucho")
	print("fallas: ", fallas); quit()
