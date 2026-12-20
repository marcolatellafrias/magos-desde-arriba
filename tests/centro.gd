extends "res://tests/textos.gd"
func correr() -> void:
	create_timer(12.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	j = load("res://main.tscn").instantiate(); root.add_child(j); current_scene = j; await esperar(0.3)
	var E = load("res://scripts/efectos.gd")
	for arreglada in [false, true]:
		var p = E.estela(F, 0.3, 20) if arreglada else E.materia(F, 20, 0.45, 0.5)
		j.add_child(p); p.global_position = Vector3(12, 1, 5)
		await process_frame; await process_frame; await process_frame
		var lejos: float = p.capture_aabb().size.length(); print("tamaño de la nube: ", lejos)
		ver(lejos < 4.0 if arreglada else lejos > 8.0, "sin nada en el centro" if arreglada else "antes: una quedaba en el centro")
		ver(p.emitting, "sigue prendida"); p.queue_free()
	var apagada = E.estela(F, 0.3, 5); apagada.emitting = false; j.add_child(apagada); await process_frame; await process_frame; ver(not apagada.emitting, "la apagada no se prende sola")
	print("fallas: ", fallas); quit()
