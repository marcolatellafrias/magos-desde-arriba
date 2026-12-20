extends "res://tests/rondas.gd"
## Cómo queda cada uno según de qué murió y con cuánta fuerza; los empujones; el altar; el bastón.
func cadaveres() -> Array: return puestos("cadaver")
func matar(con: int, fuerza: float, congela := false):
	await vaciar()
	for c in cadaveres(): c.free()
	var b = bicho(0, Vector3(0, 0.1, 1)); b.set_physics_process(false); await esperar(0.5)
	b.casa = b.global_position
	if congela: b.congelado = 2.0
	b.recibir(999.0, Vector3(0, 3, -9), con, fuerza)
	return b
func cerca(n: String) -> void:
	if not fotos: return
	var sv := SubViewport.new(); sv.size = Vector2i(420, 320); sv.world_3d = root.world_3d
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new(); cam.fov = 40; sv.add_child(cam); root.add_child(sv)
	cam.look_at_from_position(Vector3(2.2, 3.6, 3.6), Vector3(0, 0.4, -0.6))
	for i in 3: await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png("user://f_%s.png" % n)
	sv.queue_free()
func correr() -> void:
	j = load("res://main.tscn").instantiate()
	root.add_child(j); current_scene = j
	j.set_process_unhandled_input(false)
	await esperar(0.6)
	var m = j.mago
	for con in [-1, 0, 1, 2, 3, 4, 7, 8]:
		for f in [2.0, 5.0, 8.0]:
			var b = await matar(con, f, con == 7)
			ver(b.muerto and b.nivel == [1, 2, 3][int(f / 3.0)] and cadaveres().size() == int(f == 2.0), "muerte %d con %d" % [con, f])
			await esperar(0.3 if f > 3 else 0.5); await cerca("k_%d_%d_a" % [con, f])
			await esperar(1.3); await cerca("k_%d_%d_b" % [con, f])
	# la estatua se parte
	await matar(7, 2.0, true); await esperar(0.5); tirar_en([F], Vector3(0, 0, 0)); await esperar(0.9)
	ver(cadaveres().is_empty(), "la estatua se parte al pegarle")
	var b = await matar(0, 2.0); ver(b.nivel == 1, "y otro sale"); b = bicho(0, Vector3(3, 0.1, 0)); await esperar(0.2)
	ver(not b.muerto and b.modelo.visible and cadaveres().size() == 1, "el bicho sale de nuevo y el cuerpo queda")
	b = bicho(2, Vector3(0, 0.1, -3)); b.recibir(999, Vector3.ZERO, 4, 5.0); ver(b.nivel == 1, "al pesado le hace falta más")
	# empujones
	await vaciar(); b = bicho(1, Vector3(0, 0.1, 0)); b.vida = 1e6; b.empujar(Vector3(0, 4, -9)); await esperar(0.2)
	ver(b.caido <= 0.0 and b.global_position.z < -0.6, "lo corre parado: %.1f" % b.global_position.z); await cerca("k_corre")
	b.empujar(Vector3(0, 4, -16)); ver(b.caido > 0.5, "lo tira al piso")
	await vaciar(); tirar([F, F, F]); await esperar(0.1); ver(m.caido <= 0.0 and m._tambaleo > 0.0, "tirar 3 te corre")
	await esperar(0.8); ver(m.destino.distance_to(m.global_position) < 0.3, "y se queda donde quedó")
	await vaciar(); tirar([F, F, F, F, F, F, F, F]); await esperar(0.1); ver(m.caido > 0.0, "tirar 8 te tumba")
	# fuego y electricidad
	await vaciar(); b = bicho(1, Vector3(0, 0.1, 0.5)); b.vida = 1e6; b.quemar(5.0); await esperar(1.5); await cerca("k_arde")
	await vaciar(); b = bicho(1, Vector3(0, 0.1, 0.5)); b.vida = 1e6; var otro = bicho(0, Vector3(2, 0.1, 0.5)); otro.vida = 1e6; b.electrocutar(1.2)
	var z0: float = b.global_position.z
	await esperar(0.4); await cerca("k_electro"); ver(absf(b.global_position.z - z0) < 0.1, "electrocutado no camina")
	await esperar(0.9); var v0: float = otro.vida; b.recibir(30.0, Vector3.UP, 0, 1.0)
	ver(otro.vida <= v0 - 14 and b.cargado <= 0.0, "la descarga salta"); v0 = otro.vida; b.recibir(30.0, Vector3.UP, 0, 1.0); ver(otro.vida > v0 - 1, "una sola vez")
	# mira al mouse caminando para otro lado
	await vaciar(); m.destino = Vector3(6, 0, 5); j.cursor_forzado = Vector3(-8, 0, 5); await esperar(0.6)
	ver((-m.global_basis.z).dot(Vector3.LEFT) > 0.95 and m.global_position.x > 1, "camina para un lado y mira para el otro")
	# el bebé
	await vaciar(); m._al_pifiar([8, 8], ""); await esperar(0.7); ver(m.bebe > 0 and m.modelo.scale.x < 0.6, "bebé"); await foto("k_bebe")
	m.bebe = 0.01; await esperar(0.6); ver(m.modelo.scale.x > 0.95, "y vuelve")
	# muertes del mago, y el altar
	await vaciar(); j.oleadas.alternar(); j.oleadas.calma = 99.0
	var a = j.magos[99]; a.set_process(false)
	for con in [0, 3, 7, 2, 8, 4, 6]:
		a._a_salvo = 0.0; a.global_position = Vector3(0, 0, 0); a.destino = a.global_position; await esperar(0.3)
		a._de = 0; a._perder_vida(999, Vector3(0, 4, -8), con, 2.0); await esperar(1.6); await cerca("k_mago_%d" % con)
		ver(a.espera_vida and a.nivel == 1, "mago muerto de %d" % con)
		a.revivir(50.0); await esperar(0.6)
		ver(not a.muerto and a.modelo.scale.x > 0.95 and a._cadaver == null and not a._cubierto, "   vuelve como era")
	await cerca("k_mago_vuelve")
	a._a_salvo = 0.0; a._perder_vida(999, Vector3.ZERO, 0, 9.0); await esperar(0.3); await foto("k_nada")
	m.mira = a.global_position; j.hechizos.lanzar(m, [9, 9], 2.4, a.global_position, 5); ver(a.muerto and a.nivel == 3, "Vida no alcanza")
	m.destino = a.global_position; await esperar(1.5); ver(a.portador == 1, "lo junto"); print("   yo ", m.global_position, " él ", a.global_position, " vida ", m.vida, " muerto ", m.muerto, " ronda ", j.oleadas.activa, " nivel ", a.nivel, " caido ", m.caido, " destino ", m.destino)
	m.destino = j.ALTAR; await esperar(1.5); await foto("k_altar"); await esperar(3.0)
	ver(not a.muerto and a.global_position.distance_to(j.ALTAR) < 3, "el altar lo revive: %.0f" % a.vida)
	# y al revés: el aprendiz me lleva
	a.set_process(true); m._a_salvo = 0.0; a._a_salvo = 99.0; m.destino = Vector3(5, 0, 5); await esperar(3.0); m._a_salvo = 0.0
	m._perder_vida(999, Vector3.ZERO, 0, 9.0); await esperar(9.0)
	ver(not m.muerto and m.global_position.distance_to(j.ALTAR) < 4, "el aprendiz me lleva al altar")
	j.oleadas.alternar(); await esperar(0.4)
	# bastón y gemas
	var inv = j.inventario; var M = load("res://scripts/mago.gd"); var B = load("res://scripts/mochila.gd")
	B.vestir({"t": "baston0", "n": 1}); ver(M.gemas == [0], "la ramita lleva una: %s" % [M.gemas])
	B.vestir({"t": "baston3", "n": 1}); ver(M.gemas == [0, -1, -1, -1], "el antiguo, cuatro"); inv._poner(1); inv._poner(9); inv._poner(3)
	ver(M.gemas == [0, 1, 9, 3], "se llenan: %s" % [M.gemas]); inv._poner(4); ver(M.gemas == [0, 1, 9, 3], "no entra otra")
	inv.visible = true; await foto("k_inventario"); inv._sacar(1); ver(M.gemas == [0, -1, 9, 3], "se sacan"); inv.visible = false
	m.global_position = Vector3(0, 0, 0); m.destino = m.global_position; j.cursor_forzado = Vector3(3, 0, 4); await esperar(0.6); await cerca("k_baston"); await foto("k_hueco")
	print("fallas: ", fallas)
	quit()
