extends "res://tests/muertes.gd"
## El menú de Escape: frena, cambia el volumen y lo guarda.
func escape() -> void:
	for si in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = KEY_ESCAPE; e.pressed = si
		root.push_input(e)
	await process_frame
func correr() -> void:
	var O = load("res://scripts/opciones.gd")
	O.ruta = "user://opciones_prueba.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(O.ruta))
	j = load("res://main.tscn").instantiate()
	root.add_child(j); current_scene = j
	await esperar(0.6)
	j.inventario.show(); await escape(); ver(not j.inventario.visible and not j.pausa.visible, "primero cierra el inventario")
	await escape(); ver(j.pausa.visible and paused, "abre y frena"); await foto("menu")
	var b = j.pausa.find_child("general", true, false); b.value = 50; b.drag_ended.emit(true)
	ver(absf(AudioServer.get_bus_volume_db(0) + 12.04) < 0.1, "baja el general")
	b.value = 0; ver(AudioServer.is_bus_mute(0), "en cero no suena"); b.value = 50
	j.pausa.find_child("ritmo", true, false).value = 50
	ver(absf(j.sonidos.tocar("nota").volume_db + 12.04) < 0.1 and absf(j.sonidos.tocar("explosion").volume_db) < 0.1, "el ritmo va aparte")
	b.drag_ended.emit(true); O.ritmo = 1.0; O.general = 1.0; O._leidas = false; O.leer()
	ver(O.ritmo == 0.5 and O.general == 0.5, "queda guardado")
	var R = root.get_node("Red"); R.abrir(true); await esperar(0.3)
	ver(R.abierta and j.pausa.visible and not paused, "abro la partida desde el menú y no se frena"); await foto("menu_abierta")
	R.salir(); await esperar(0.2); ver(paused, "al salir vuelve a frenar")
	reload_current_scene(); await create_timer(0.6).timeout; j = current_scene; ver(not paused and not j.pausa.visible, "si la arena se rearma, no queda frenado")
	await escape(); ver(paused, "abre de nuevo")
	await escape(); ver(not j.pausa.visible and not paused, "cierra y sigue")
	var efectos := AudioServer.get_bus_effect_count(1)
	reload_current_scene(); await esperar(0.6)
	ver(AudioServer.bus_count == 2 and AudioServer.get_bus_effect_count(1) == efectos and efectos == 1, "el eco no se suma al rearmar la arena")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(O.ruta))
	print("fallas: ", fallas)
	quit()
