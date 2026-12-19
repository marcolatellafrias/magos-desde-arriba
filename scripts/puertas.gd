class_name Puertas
extends Puesto
## Portal, primero en la cadena: una puerta al lado tuyo y otra donde apuntás. Todo lo que entra
## por una sale por la otra: magos, muñecos, rocas y hechizos. Con eco hay más salidas.

const RADIO := 0.85

var lugares: Array[Vector3] = []
var _salio := {}  # los que cruzaron y todavía no se alejaron de la puerta
var _turno := 0


func armar() -> void:
	add_to_group("puertas")
	for l in lugares:
		var p := Efectos.puerta(1.1 + 0.05 * minf(golpe.potencia, 10.0))
		add_child(p)
		p.global_position = l + Vector3.UP * 1.15
		p.scale = Vector3.ONE * 0.05
		p.create_tween().tween_property(p, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		adornar(p, 0.7)


func focos() -> Array[Vector3]:
	return lugares


func terminar() -> void:
	for l in lugares:
		Juego.actual.efectos.brote(Poderes.PORTAL, l + Vector3.UP, 14, 4.0, 0.5, 0.5)
	queue_free()


## Si ese punto está en una puerta, por dónde sale; si no, null.
func cruzar(que: Object, donde: Vector3) -> Variant:
	var id := que.get_instance_id()
	for i in lugares.size():
		var d := donde - lugares[i]
		if Vector2(d.x, d.z).length() > RADIO or d.y > 3.0:
			continue
		if _salio.has(id):
			return null
		_salio[id] = true
		_turno += 1
		# Con varias salidas, van de a una por vez.
		var sale := lugares[(i + 1 + _turno % (lugares.size() - 1)) % lugares.size()]
		for l: Vector3 in [lugares[i], sale]:
			Juego.actual.efectos.brote(Poderes.PORTAL, l + Vector3.UP, 12, 4.0, 0.5, 0.4)
		Juego.actual.sonidos.tocar("portal", randf_range(1.1, 1.4), -9.0)
		return Vector3(sale.x, maxf(0.05, donde.y), sale.z)
	_salio.erase(id)
	return null


func _physics_process(delta: float) -> void:
	# A cada mago lo cruza su máquina; lo demás, la que manda.
	var mio := Juego.actual.mago
	if not mio.muerto and not mio.sostenido:
		var sale: Variant = cruzar(mio, mio.global_position)
		if sale != null:
			mio.global_position = sale
			mio.destino = sale
			if mio.quien != quien:
				mio.empujar(mio.velocity.normalized() * 6.0 * golpe.mod(Poderes.VIENTO))
	if Red.manda():
		for n in get_tree().get_nodes_in_group("movible"):
			if (n is Dummy and (n as Dummy).muerto) or n.is_queued_for_deletion():
				continue
			var sale: Variant = cruzar(n, (n as Node3D).global_position)
			if sale != null:
				(n as Node3D).global_position = sale
				if n is Dummy:
					(n as Dummy)._calma = -2.0  # que no vuelva enseguida
	super(delta)
