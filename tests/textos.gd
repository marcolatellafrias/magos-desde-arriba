extends "res://tests/magia.gd"
## Los toggles de arriba a la izquierda y la ayuda de la H.
func tecla_de(k: int) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = true; j._unhandled_input(e)
func correr() -> void:
	create_timer(15.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	var O = load("res://scripts/opciones.gd"); O.ruta = "user://opciones_prueba.cfg"
	j = load("res://main.tscn").instantiate(); root.add_child(j); current_scene = j
	await esperar(0.4); O.circulo = 0; O.oido = 2; O.gesto = 1; ver(not j.hud.ayuda, "la ayuda arranca cerrada")
	tecla_de(KEY_C); ver(j.hud._textos.is_empty(), "los toggles no tiran carteles"); tecla_de(KEY_B); await process_frame; ver(j.mago.circulo.visible, "hay círculo")
	O.circulo = 6; tecla_de(KEY_C); await process_frame; ver(O.circulo == 7 and not j.mago.circulo.visible, "la última: nada"); tecla_de(KEY_T); await process_frame; ver(O.circulo == 7, "la T ya no hace nada")
	await process_frame; await process_frame; await foto("t_a"); tecla_de(KEY_H); await process_frame; await process_frame; await foto("t_b")
	print("fallas: ", fallas); quit()
