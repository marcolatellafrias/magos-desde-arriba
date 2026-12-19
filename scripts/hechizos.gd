class_name Hechizos
extends Node
## Convierte una cadena en un efecto. `lanzar` elige cómo viaja (según el primer poder) e
## `impacto` es lo que pasa donde llega, sumando lo que aporta cada poder de la cadena.

const MAX_ROCAS := 14
const DANO_A_MAGOS := 0.55  # un mago aguanta más que un dummy

## Lo que lleva un mago con la mente. Sólo lo sabe el que manda.
class Agarre:
	var cosas: Array[Node3D] = []
	var cadena: Array = []
	var potencia := 1.0
	var tiempo := 4.0
	var cursor := Vector3.ZERO
	var velocidad := Vector3.ZERO
	var gracia := 0.2  # que no se suelte antes de saber si tiene el clic apretado

var agarres := {}  # jugador -> Agarre
var _rocas: Array[Objeto] = []


## Corre en todas las máquinas: lo que se ve, en todas; lo que pega, sólo en la que manda.
func lanzar(mago: Mago, cadena: Array, potencia: float, mira: Vector3, hechizo: int) -> void:
	var j := Juego.actual
	var dir := mira - mago.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.05 else -mago.global_basis.z
	var mano := mago.global_position + Vector3.UP * (1.2 + mago.altura) + dir * 0.7

	# La patada: cuanto más grande, más te tira.
	if cadena[0] != Poderes.TELEQUINESIS:
		mago.empujar(-dir * minf(13.0, 1.0 + 1.35 * potencia) + Vector3.UP * clampf(potencia - 4.0, 0.0, 10.0) * 0.6)
		j.efectos.brote(int(cadena[0]), mano, 6 + int(potencia * 2), 4.0 + minf(potencia, 15.0), 0.5 + minf(potencia, 15.0) * 0.07, 0.35, dir)
	mago.sacudir(0.12 + potencia * 0.05)
	mago.sonar("lanzar", clampf(1.3 - potencia * 0.06, 0.55, 1.3), -8.0 + minf(potencia, 8.0))

	match int(cadena[0]):
		Poderes.FUEGO:
			var orbe := Orbe.new()
			orbe.cadena = cadena
			orbe.potencia = potencia
			orbe.direccion = dir
			orbe.mago = mago
			orbe.quien = mago.quien
			orbe.hechizo = hechizo
			j.add_child(orbe)
			orbe.global_position = mano
		Poderes.VIENTO:
			_rafaga(mago, dir, cadena, potencia)
		Poderes.RAYO:
			_descarga(mago, mano, mira, cadena, potencia)
		Poderes.PIEDRA:
			_roca_del_cielo(mago.quien, mira, cadena, potencia, hechizo)
		Poderes.TELEQUINESIS:
			if Red.manda():
				_agarrar(mago, mira, cadena, potencia)


# --- Cómo viaja cada uno ---------------------------------------------------

func _rafaga(mago: Mago, dir: Vector3, cadena: Array, potencia: float) -> void:
	var desde := mago.global_position
	var quien := mago.quien
	var alcance := minf(20.0, 8.0 + potencia * 0.8)
	mago.sonar("viento", clampf(1.2 - potencia * 0.05, 0.6, 1.2), -4.0)
	Juego.actual.efectos.rafaga(desde + Vector3.UP, dir, alcance, potencia)
	if not Red.manda():
		return
	for n in _moviles(quien):
		var hacia := n.global_position - desde
		hacia.y = 0.0
		if hacia.length() > alcance or (hacia.length() > 1.0 and hacia.normalized().dot(dir) < 0.75):
			continue
		_golpear(n, 4.0 * potencia, dir * (7.0 + 2.2 * potencia) + Vector3.UP * (3.0 + potencia * 0.7), quien)
	# Lo que se le haya sumado estalla en fila, acompañando la ráfaga.
	var extra := cadena.filter(func(p: int) -> bool: return p != Poderes.VIENTO)
	if extra.is_empty():
		return
	var golpes := 3 + extra.size()
	for i in golpes:
		await get_tree().create_timer(0.09).timeout
		impacto(desde + dir * (2.5 + alcance * i / golpes) + Vector3.UP * 0.4, extra, potencia * 0.4, quien)


func _descarga(mago: Mago, mano: Vector3, mira: Vector3, cadena: Array, potencia: float) -> void:
	var punto := mira + Vector3.UP * 0.3
	var cerca := _mas_cercanos(mira, 2.5, 1, true, mago.quien)
	if not cerca.is_empty():
		punto = cerca[0].global_position + Vector3.UP
	Juego.actual.efectos.rayo(mano, punto, Poderes.COLORES[Poderes.RAYO], 0.05 + potencia * 0.02)
	Juego.actual.efectos.rayo(punto + Vector3.UP * 14.0, punto, Color.WHITE, 0.03 + potencia * 0.02)
	impacto(punto, cadena, potencia, mago.quien)


func _roca_del_cielo(quien: int, mira: Vector3, cadena: Array, potencia: float, hechizo: int) -> void:
	var j := Juego.actual
	var lado := minf(3.4, 0.6 + potencia * 0.14)
	var caida := 0.5 + potencia * 0.025
	var falsa := MeshInstance3D.new()
	falsa.mesh = Efectos.piedra(hechizo)
	falsa.material_override = Efectos.mate(Color(0.6, 0.54, 0.5), "piedra")
	falsa.scale = Vector3.ONE * lado * 1.1
	j.add_child(falsa)
	for p in Poderes.CANTIDAD:
		if p in cadena:
			var cola := Efectos.estela(p, lado * 0.6, 30)
			cola.scale_amount_min /= lado  # la roca ya la agranda
			cola.scale_amount_max /= lado
			falsa.add_child(cola)
	falsa.global_position = mira + Vector3(-5, 16, 4)
	j.efectos.aviso(mira, 1.3 + potencia * 0.5, caida, Poderes.COLORES[cadena[0]])
	var t := falsa.create_tween().set_parallel()
	t.tween_property(falsa, "global_position", mira + Vector3.UP * lado * 0.5, caida).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(falsa, "rotation", Vector3(5, 3, 2), caida)
	await t.finished
	falsa.queue_free()
	if not Red.manda():
		return
	impacto(mira + Vector3.UP * 0.3, cadena, potencia, quien)
	var id: int = Red.nuevo_id()
	Red.mundo("rocas", [[[id, lado, 3.0 + potencia, 0.0, hechizo, mira + Vector3.UP * (lado * 0.5 + 0.1), Vector3.ZERO]]])
	(j.cosa(id) as Objeto).tirador = quien
	_rocas.append(j.cosa(id) as Objeto)
	if _rocas.size() > MAX_ROCAS:
		var vieja: Variant = _rocas.pop_front()
		if is_instance_valid(vieja):
			vieja.quitar()


func _agarrar(mago: Mago, mira: Vector3, cadena: Array, potencia: float) -> void:
	soltar(mago.quien)
	var a := Agarre.new()
	var cuantos: int = 1 + (Poderes.contar(cadena)[Poderes.TELEQUINESIS] - 1) * 2
	a.cosas = _mas_cercanos(mira, 2.5 + potencia * 0.4, cuantos, false, mago.quien)
	if a.cosas.is_empty():
		Red.mundo("nada", [mago.quien])
		return
	a.cadena = cadena
	a.potencia = potencia
	a.cursor = mira
	agarres[mago.quien] = a
	var ids := PackedInt32Array()
	for n in a.cosas:
		ids.append(Juego.actual.id_de(n))
		if n is Dummy:
			(n as Dummy).sostenido = true
	Red.mundo("agarra", [mago.quien, ids])


func soltar(quien: int) -> void:
	if not agarres.has(quien):
		return
	var a: Agarre = agarres[quien]
	agarres.erase(quien)
	var mago: Mago = Juego.actual.magos.get(quien)
	var v := a.velocidad * 1.1
	if v.length() < 5.0 and mago != null:
		v = mago.mira - mago.global_position
		v.y = 0.0
		v = v.normalized() * (16.0 + 2.0 * a.potencia)
	v = v.limit_length(20.0 + 3.0 * a.potencia) + Vector3.UP * 2.0
	var extra := a.cadena.filter(func(p: int) -> bool: return p != Poderes.TELEQUINESIS)
	var llevados := PackedInt32Array()
	for n: Variant in a.cosas:
		if not is_instance_valid(n):
			continue
		if n is Mago:  # a un mago lo mueve su dueño
			llevados.append(n.quien)
			continue
		n.tirador = quien
		n.carga = {} if extra.is_empty() else {"cadena": extra, "potencia": a.potencia * 0.8, "quien": quien}
		if n is Dummy:
			n.sostenido = false
			n.empuje = v
		else:
			n.linear_velocity = v
	Red.mundo("suelta", [quien, llevados, v, PackedInt32Array(extra), a.potencia * 0.8])


func _physics_process(delta: float) -> void:
	var j := Juego.actual
	if Engine.get_physics_frames() % 3 == 0:
		for m: Mago in j.magos.values():
			for id in m.sosteniendo:
				var n := j.cosa(id)
				if n != null and not (n is Cuerpo and (n as Cuerpo).muerto):
					j.efectos.rayo(m.mano(), n.global_position + Vector3.UP * 0.4, Poderes.COLORES[Poderes.TELEQUINESIS], 0.03, 0.06)
	for quien: int in agarres.keys():
		var mago: Mago = j.magos.get(quien)
		if mago == null:
			soltar(quien)
		else:
			_llevar(mago, agarres[quien], delta)


func _llevar(mago: Mago, a: Agarre, delta: float) -> void:
	a.velocidad = a.velocidad.lerp((mago.mira - a.cursor) / delta, minf(1.0, 14.0 * delta))
	a.cursor = mago.mira
	a.tiempo -= delta
	a.gracia -= delta
	for i in a.cosas.size():
		var n: Variant = a.cosas[i]
		if not is_instance_valid(n) or n is Mago or (n is Dummy and n.muerto):
			continue
		var giro := TAU * i / a.cosas.size() + a.tiempo * 1.5
		var radio := 0.0 if a.cosas.size() == 1 else 1.1
		var meta := mago.mira + Vector3(cos(giro) * radio, 1.6, sin(giro) * radio)
		var v: Vector3 = ((meta - n.global_position) * 10.0).limit_length(32.0)
		if n is Dummy:
			n.empuje = v
		else:
			n.linear_velocity = v
			n.angular_velocity = Vector3(1, 2, 1)
	if a.tiempo <= 0.0 or mago.muerto or (a.gracia <= 0.0 and not mago.agarra):
		soltar(mago.quien)


# --- Donde llega -----------------------------------------------------------

func impacto(donde: Vector3, cadena: Array, potencia: float, quien: int, es_pifia := false, hechizo := 0) -> void:
	if not Red.manda():
		return
	var c := Poderes.contar(cadena)
	var radio := minf(12.0, 1.4 + 0.5 * potencia)

	if c[Poderes.TELEQUINESIS] > 0 and not es_pifia:
		# Primero chupa todo hacia el centro.
		var alcance := radio + 2.0 * c[Poderes.TELEQUINESIS]
		Red.mundo("chupa", [donde, alcance, hechizo])
		for paso in 8:
			for n in _moviles(quien):
				var hacia := donde - n.global_position
				if hacia.length() < alcance and hacia.length() > 0.5:
					_empujar(n, hacia.normalized() * 2.6 + Vector3.UP * 0.6, quien)
			await get_tree().create_timer(0.05).timeout

	Red.mundo("explota", [donde, PackedInt32Array(cadena), potencia, radio, quien, hechizo])
	var dano := 15.0 * pow(potencia, 1.3)

	for n in _moviles(quien):
		var fuera := n.global_position - donde
		fuera.y = 0.0
		if fuera.length() > radio:
			continue
		var fuerza := 1.0 - 0.6 * fuera.length() / radio
		var dir := fuera.normalized() if fuera.length() > 0.15 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
		var impulso := dir * (3.0 + 1.7 * potencia + 4.0 * c[Poderes.VIENTO]) + Vector3.UP * (2.0 + 0.8 * potencia + 1.5 * c[Poderes.VIENTO])
		var quema: float = 1.5 + c[Poderes.FUEGO] if c[Poderes.FUEGO] > 0 else 0.0
		_golpear(n, dano * fuerza, impulso * fuerza, quien, quema)
		if quema > 0.0 and n is Dummy:
			(n as Dummy).quemar(quema)

	if c[Poderes.RAYO] > 0:
		var desde := donde + Vector3.UP * 0.6
		for n in _mas_cercanos(donde, radio + 5.0, 1 + c[Poderes.RAYO], true, quien):
			var hasta := n.global_position + Vector3.UP
			Red.mundo("rayo", [desde, hasta])
			_golpear(n, 9.0 * c[Poderes.RAYO] + potencia * 2.0, Vector3.UP * 3.0, quien)
			desde = hasta

	var esquirlas := []
	for i in mini(c[Poderes.PIEDRA] * 4, 16):
		var a := randf() * TAU
		esquirlas.append([Red.nuevo_id(), randf_range(0.2, 0.38), 0.8, 5.0, i, donde + Vector3(cos(a) * 0.5, 0.6, sin(a) * 0.5), Vector3(cos(a), randf_range(0.2, 0.7), sin(a)) * (9.0 + potencia)])
	if not esquirlas.is_empty():
		Red.mundo("rocas", [esquirlas])
		for e: Array in esquirlas:
			(Juego.actual.cosa(e[0]) as Objeto).tirador = quien


func _golpear(n: Node3D, dano: float, impulso: Vector3, quien: int, quema := 0.0) -> void:
	if n is Dummy:
		(n as Dummy).tirador = quien
		(n as Dummy).recibir(dano, impulso)
	elif n is Mago:
		pegar(n as Mago, dano, impulso, quien, quema)
	else:
		_empujar(n, impulso, quien)


## Fuego amigo: lo decide el que manda, y el golpeado se lo aplica en su máquina.
func pegar(m: Mago, dano: float, impulso: Vector3, quien: int, quema := 0.0) -> void:
	if Red.manda() and Red.fuego_amigo and not m.muerto:
		Red.mundo("golpea", [m.quien, dano * DANO_A_MAGOS, impulso, quien, quema])


func _empujar(n: Node3D, impulso: Vector3, quien: int) -> void:
	if n is Dummy:
		(n as Dummy).tirador = quien
		(n as Dummy).empujar(impulso)
	elif n is Mago:
		pegar(n as Mago, 0.0, impulso, quien)
	elif n is Objeto:
		var o := n as Objeto
		o.sleeping = false
		o.tirador = quien
		o.linear_velocity += impulso / maxf(1.0, sqrt(o.mass) * 0.8)
		o.angular_velocity += Vector3(randf(), randf(), randf()) * 5.0


## Todo lo que se puede golpear, menos el que tira.
func _moviles(quien: int) -> Array[Node3D]:
	var res: Array[Node3D] = []
	if Red.fuego_amigo:
		for m: Mago in Juego.actual.magos.values():
			if m.quien != quien and not m.muerto:
				res.append(m)
	for n in get_tree().get_nodes_in_group("movible"):
		if n is Dummy and (n as Dummy).muerto:
			continue
		if not n.is_queued_for_deletion():
			res.append(n as Node3D)
	return res


func _mas_cercanos(donde: Vector3, radio: float, cuantos: int, solo_vivos: bool, quien: int) -> Array[Node3D]:
	var lista: Array[Node3D] = []
	for n in _moviles(quien):
		if solo_vivos and not n is Cuerpo:
			continue
		if _plana(n.global_position - donde) <= radio:
			lista.append(n)
	lista.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return _plana(a.global_position - donde) < _plana(b.global_position - donde))
	return lista.slice(0, cuantos)


func _plana(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()
