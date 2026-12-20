extends "res://tests/ramas.gd"
## Fotos de los cuatro estilos de las ruinas.
func correr() -> void:
	create_timer(70.0).timeout.connect(func(): print("fallas: se colgó"); quit())
	await empezar(); Op.no_falla = false; X.valores = {3: [0, 0, 0, 0, 0]}; j.mover("R3"); await esperar(0.6)
	for e in [0, 1]:
		for k in 3 if e == 1 else 2:
			var r = j.ruinas[k]; ir(r.global_position + Vector3(-1.4, 0, 2.2)); await esperar(1.4); await jugar(r, 5 if k < 2 else 3); await esperar(0.15); await foto("e%d%d" % [e, k])
			if k == 0: sacar("z%d" % e, r._pesebres[2].global_position, 640, 400); await esperar(0.05)
		j.mover("F5"); await esperar(0.2); ver(X.valor(3, 4) == e + 1, "F5 cambia el estilo")
	print("fallas: ", fallas); quit()
