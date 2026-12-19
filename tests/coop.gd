extends "res://tests/prueba.gd"
## Dos juegos conectados en esta máquina, sin Steam. Cada uno anota lo que ve y tests/coop.sh compara.
## godot --path . -s tests/coop.gd -- --host-local     (y otro con --join-local)
var red
var host := false
var arranque := 0
## Cómo lo ve el otro, de cerca.
func retrato(m, n: String) -> void:
	var sv := SubViewport.new(); sv.size = Vector2i(500, 640); sv.world_3d = root.world_3d
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new(); cam.fov = 24; sv.add_child(cam); root.add_child(sv)
	var en: Vector3 = m.global_position + Vector3.UP * m.altura
	cam.look_at_from_position(en + Vector3(-2.2, 2.2, -5.0), en + Vector3.UP * 1.15)
	for i in 3: await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png("user://f_%s.png" % n)
	sv.queue_free()
func a_los(s: float) -> void:
	while Time.get_ticks_msec() - arranque < s * 1000.0: await process_frame
func amigo():
	for m in j.magos.values():
		if not m.es_mio: return m
func p2(v: Vector3) -> Array: return [snappedf(v.x, 0.01), snappedf(v.z, 0.01)]
## Lo que tiene que dar igual en las dos máquinas.
func anotar(t: float) -> void:
	await a_los(t)
	var magos := {}
	for id in j.magos:
		var m = j.magos[id]
		magos["host" if id == 1 else "amigo"] = {"lugar": p2(m.global_position), "muerto": m.muerto, "cadenas": m.conjuro.cadena.size(), "flota": m.altura > 0.1, "lleva": m.sosteniendo.size(), "vida": snappedf(m.vida, 0.1), "bajas": j.bajas.get(id, 0), "brazos": [m.tiene("brazo_i"), m.tiene("brazo_d")]}
	var ds := []
	for d in j.dummies:
		ds.append({"lugar": p2(d.global_position), "muerto": d.muerto, "partes": d.PARTES.map(func(p): return d.tiene(p)), "en_el_aire": d.sostenido})
	var cs := {}
	for id in j.cosas: cs[str(id)] = p2(j.cosas[id].global_position)
	print("FOTO ", JSON.stringify({"t": t, "magos": magos, "dummies": ds, "cosas": cs}))
	await foto("%s_%02d" % ["host" if host else "amigo", int(t)])
func conectar() -> bool:
	red = root.get_node("Red")
	host = "--host-local" in OS.get_cmdline_user_args()
	change_scene_to_file("res://main.tscn")
	var limite := Time.get_ticks_msec() + 20000
	while red.jugadores.size() < 2:
		await process_frame
		if Time.get_ticks_msec() > limite:
			print("[FALLA] no se conectaron: ", red.estado); quit(1); return false
	arranque = Time.get_ticks_msec()
	await a_los(1.0)
	j = current_scene
	j.set_process_unhandled_input(false)
	j.cursor_forzado = Vector3(0, 0, -2)
	ver(j.magos.size() == 2 and amigo() != null, "hay dos magos")
	ver(j.mago.quien == red.yo(), "manejo el mío")
	return true
func correr() -> void:
	if not await conectar(): return
	await anotar(1.5)
	if host and fotos:
		for m in j.magos.values(): await retrato(m, "retrato_%d" % int(not m.es_mio))
	# 2: el amigo camina
	if not host: j.mago.destino = Vector3(4, 0, 3)
	await anotar(4.0)
	# 4: el amigo mata a un dummy con tres fuegos
	if not host: await cadena([0, 0, 0])
	await anotar(7.2)
	# 8: el amigo revolea al segundo dummy
	await a_los(9.5)
	if not host:
		j.cursor_forzado = j.dummies[1].global_position
		await cadena([2])
		await esperar(0.35)
		j.cursor_forzado = Vector3(1, 0, 1)
	await anotar(12.6)
	# 14: el host tira piedras y rayos
	await a_los(17.0)
	if host:
		j.cursor_forzado = Vector3(3, 0, -5)
		await cadena([4, 4])
	await anotar(21.5)
	if host:
		j.cursor_forzado = j.dummies[2].global_position
		await cadena([0, 3, 4])
	await anotar(26.5)
	# 27: el host carga cuatro y flota
	await a_los(28.0)
	if host:
		for i in 4:
			if i > 0: await hasta_pulso()
			await figura(0)
	await anotar(30.6)
	await a_los(34.0)
	# 34: el amigo explota
	if not host:
		for i in 5:
			if i > 0: await hasta_pulso()
			await figura(0)
		await esperar(0.1); await tecla(0)
	await anotar(38.4)
	await anotar(43.0)
	if host:
		print("host se va, ", Performance.get_monitor(Performance.TIME_FPS), " fps")
		quit(); return
	await a_los(46.0)
	j = current_scene
	ver(not red.activa and j.magos.size() == 1 and j.mago.es_mio, "cuando el host se va, sigo solo: " + red.estado)
	print("fallas: ", fallas)
	quit()
