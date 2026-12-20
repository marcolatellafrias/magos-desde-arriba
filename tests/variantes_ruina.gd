extends "res://tests/ramas.gd"
## Las nueve ruinas: se juegan enteras con el aprendiz, se abren, y el guardián paga al caer.
func jugar_toda(r) -> void:
	m.apretar_poder(maxi(0, r.notas[0].p)); var tope := Time.get_ticks_msec() + 26000; var sacada := false
	while r.estado == 1 and Time.get_ticks_msec() < tope:
		for i in r.notas.size():
			if r.tiempo < r.notas[i].t: break
			if r._completa(i) or r._mias.has(i): continue
			if r._gemela(i) == i - 1 and i > 0: continue  # ésa es del otro
			m.apretar_poder(maxi(0, r.notas[i].p))
		await process_frame
func correr() -> void:
	create_timer(130.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	await empezar(); Op.no_falla = false; X.valores = {3: [0, 0, 0, 0, 0]}; j.mover("R3"); await esperar(0.5); ver(j.ruinas.size() == 9, "nueve ruinas")
	ver(j.ruinas.all(func(a): return j.ruinas.all(func(b): return a == b or a.global_position.distance_to(b.global_position) > a.radio + b.radio + 1.9)), "ninguna se pisa con otra")
	for k in range(1, 9):
		var r = j.ruinas[k]; ir(r.global_position + Vector3(-1.8, 0, 2.2)); await esperar(1.5); var pares := 0; var gem := 0
		for i in r.notas.size(): pares += int(r._par(i) > i); gem += int(r._gemela(i) > i)
		await foto("v%d" % k); await jugar_toda(r)
		ver(r.estado == 3, "%s: %d/%d notas, %d a la vez, %d iguales, %.1f s, estado %d, %d cuadros/s" % [r.nombre(), r._primera(), r.notas.size(), pares, gem, r._total, r.estado, Engine.get_frames_per_second()])
		await esperar(0.9); await foto("w%d" % k)
		if k == 8:
			var g = j.dummies[r._guardian]; ver(not r._vencido and not r._arca.se_puede() and not g.muerto and g.tipo == 5, "sale el guardián y el arca sigue cerrada"); await esperar(1.6); await foto("w9")
			g.recibir(9999.0, Vector3.ZERO, 0); await esperar(1.3); ver(r._vencido and r._arca.se_puede() and j.botines["r8"].size() > 2, "cae y el arca se abre (%d cosas)" % j.botines.get("r8", []).size()); await foto("w10")
		elif k == 7: ver(r._arca.titulo != "Relicario", "el relicario muestra: %s" % r._arca.titulo)
	print("fallas: ", fallas); quit()
