class_name Hechizos
extends Node
## Convierte una cadena en golpes y los suelta. Cada forma dice cómo viaja; lo que pasa al llegar
## es igual para todas (`impacto`), y lo que le pasa al que toca, también (`tocar`). Por eso un
## elemento nuevo anda con todos los demás sin escribir parejas.

const MAX_ROCAS := 14
const MAX_ORBES := 60
const DANO_A_MAGOS := 0.55  # un mago aguanta más que un dummy
const ENTRE_GOLPES := 0.17

## Lo que lleva un mago con la mente. Sólo lo sabe el que manda.
class Agarre:
	var cosas: Array[Node3D] = []
	var golpe: Golpe
	var resto := []
	var factor := 1.0
	var tiempo := 4.0
	var cursor := Vector3.ZERO
	var velocidad := Vector3.ZERO
	var gracia := 0.2  # que no se suelte antes de saber si tiene el clic apretado

var agarres := {}  # jugador -> Agarre
var _rocas: Array[Objeto] = []


## Corre en todas las máquinas: lo que se ve, en todas; lo que pega, sólo en la que manda.
func lanzar(mago: Mago, cadena: Array, potencia: float, mira: Vector3, hechizo: int) -> void:
	var factor := potencia / cadena.size()
	var golpes := Poderes.golpes(cadena)
	var forma: int = cadena[0]
	var dir := _plano(mira - mago.global_position, -mago.global_basis.z)
	if forma not in [Poderes.TELEQUINESIS, Poderes.ECO, Poderes.PORTAL, Poderes.HIELO]:
		# La patada: cuanto más grande, más te tira.
		mago.empujar(-dir * minf(13.0, 1.0 + 1.35 * potencia) + Vector3.UP * clampf(potencia - 4.0, 0.0, 10.0) * 0.6)
		Juego.actual.efectos.brote(forma, mago.mano(), 6 + int(minf(potencia, 25.0) * 2), 4.0 + minf(potencia, 15.0), 0.5 + minf(potencia, 15.0) * 0.07, 0.35, dir)
	mago.sacudir(0.12 + minf(potencia, 12.0) * 0.05)
	mago.sonar("lanzar", clampf(1.3 - potencia * 0.06, 0.55, 1.3), -8.0 + minf(potencia, 8.0))
	_tanda(mago.quien, null, mira, golpes, factor, hechizo)
	# Los dobles repiten todo, menos hacer más dobles o agarrar.
	if forma != Poderes.ECO and forma != Poderes.TELEQUINESIS:
		var cual := 0
		for d: Doble in Puesto.todos("doble"):
			if d.quien == mago.quien:
				cual += 1
				d.apuntar(mira)
				_tanda(mago.quien, d.mano(), mira, golpes, factor * Doble.FUERZA, hash([hechizo, "doble", cual]))


## Los golpes, uno atrás del otro. Desde el mago (`desde` null) o desde un punto fijo.
func _tanda(quien: int, desde: Variant, mira: Vector3, golpes: Array, factor: float, hechizo: int) -> void:
	for i in golpes.size():
		if i > 0:
			await get_tree().create_timer(ENTRE_GOLPES).timeout
		var mago: Mago = Juego.actual.magos.get(quien)
		if mago == null or (desde == null and mago.muerto):
			return
		var g := Golpe.de(golpes[i], factor)
		var origen: Vector3 = desde if desde != null else mago.global_position + Vector3.UP * (1.2 + mago.altura)
		var adonde := mira
		if i > 0 and desde == null:
			if g.forma in [Poderes.HIELO, Poderes.PORTAL]:
				# Lo que se queda tiene que caer en el mismo lugar en todas las máquinas.
				adonde = mira + _plano(mira - origen, Vector3.FORWARD) * 2.0 * i
			else:
				adonde = mago.mira
		# Con portal, los golpes que faltan salen de donde pegue éste. Si no falta ninguno, sale
		# de nuevo el mismo, más chico: un rebote.
		var resto := []
		var f := factor
		if g.mod(Poderes.PORTAL) > 0:
			resto = golpes.slice(i + 1)
			if resto.is_empty():
				resto = [golpes[i].filter(func(p: int) -> bool: return p != Poderes.PORTAL)]
				f *= 0.7
		_soltar_golpe(quien, origen, adonde, g, hash([hechizo, i]), resto, f)
		if i > 0 and desde == null:
			mago.sonar("lanzar", 1.2 + 0.05 * i, -9.0)
			mago.pose = 1.3
		if not resto.is_empty():
			return


func _soltar_golpe(quien: int, origen: Vector3, mira: Vector3, g: Golpe, id: int, resto: Array, factor: float) -> void:
	var dir := _plano(mira - origen, Vector3.FORWARD)
	var k := g.copias()
	var parte := g.potencia * Golpe.reparto(k)
	match g.forma:
		Poderes.FUEGO:
			var abre := minf(0.2, 2.8 / k)
			for i in k:
				if Puesto.todos("orbe").size() >= MAX_ORBES:
					break
				var orbe := Orbe.new()
				orbe.golpe = Golpe.con(g.cadena, parte)
				orbe.direccion = dir.rotated(Vector3.UP, abre * _lado(i))
				orbe.quien = quien
				orbe.hechizo = hash([id, i])
				orbe.factor = factor
				if i == 0:  # el portal lo lleva sólo la del medio
					orbe.resto = resto
				Juego.actual.add_child(orbe)
				orbe.global_position = origen + orbe.direccion * 0.7
		Poderes.VIENTO:
			for i in k:
				if i > 0:
					await get_tree().create_timer(0.2).timeout
				_rafaga(quien, origen, dir, mira, Golpe.con(g.cadena, parte), resto if i == 0 else [], factor, id)
		Poderes.RAYO:
			for i in k:
				if i > 0:
					await get_tree().create_timer(0.07).timeout
				_descarga(quien, origen, mira + _alrededor(i, 1.7), Golpe.con(g.cadena, parte), resto if i == 0 else [], factor, id)
		Poderes.PIEDRA:
			for i in k:
				_roca_del_cielo(quien, mira + _alrededor(i, 1.9), dir, Golpe.con(g.cadena, parte), hash([id, i]), resto if i == 0 else [], factor, i * 0.12)
		Poderes.TELEQUINESIS:
			if Red.manda():
				_agarrar(quien, mira, g, resto, factor)
		_:
			_plantar(quien, origen, mira, dir, g)
			if not resto.is_empty():
				_abrir(quien, mira + Vector3.UP * 1.2, dir, resto, g.mod(Poderes.PORTAL), factor, id)


## 0, 1, -1, 2, -2…
func _lado(i: int) -> float:
	return ceilf(i / 2.0) * (1.0 if i % 2 == 1 else -1.0)


## La primera en el centro; las demás, en espiral.
func _alrededor(i: int, paso: float) -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * paso * sqrt(float(i))


func _plano(v: Vector3, si_no: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.05 else si_no


# --- Cómo viaja cada uno ---------------------------------------------------

func _rafaga(quien: int, origen: Vector3, dir: Vector3, mira: Vector3, g: Golpe, resto: Array, factor: float, id: int) -> void:
	var alcance := minf(20.0, 7.5 + g.potencia * 0.9)
	Juego.actual.sonidos.tocar("viento", clampf(1.2 - g.potencia * 0.05, 0.6, 1.2), -5.0)
	Juego.actual.efectos.rafaga(origen, dir, alcance, g.potencia)
	for p in Poderes.CANTIDAD:
		if g.mod(p) > 0 and p != Poderes.ECO:
			Juego.actual.efectos.brote(p, origen + dir * 1.2, mini(50, 10 + g.mod(p) * 6), alcance * 1.6, 0.6, 0.7, dir)
	if not Red.manda():
		return
	var primero: Node3D = null
	for n in moviles(quien):
		var hacia := (n.global_position - origen) * Vector3(1, 0, 1)
		if hacia.length() > alcance or (hacia.length() > 1.0 and hacia.normalized().dot(dir) < 0.75):
			continue
		# Con telequinesis no empuja para adelante: los lleva al cursor.
		var va := dir
		if g.mod(Poderes.TELEQUINESIS) > 0:
			va = dir.lerp(_plano(mira - n.global_position, dir), minf(1.0, 0.5 * g.mod(Poderes.TELEQUINESIS)))
		tocar(n, g, 4.0 * g.potencia * (1.0 + 0.3 * g.mod(Poderes.PIEDRA)), va * (7.0 + 2.4 * g.potencia) + Vector3.UP * (3.0 + minf(9.0, g.potencia * 0.7)), quien, va)
		if primero == null and n is Cuerpo:
			primero = n
	if primero != null:
		_saltar(primero.global_position + Vector3.UP, primero, g, quien)
	if not resto.is_empty():
		_abrir(quien, origen + dir * alcance * 0.6, dir, resto, g.mod(Poderes.PORTAL), factor, id)


func _descarga(quien: int, origen: Vector3, mira: Vector3, g: Golpe, resto: Array, factor: float, id: int) -> void:
	var punto := mira + Vector3.UP * 0.3
	var cerca := _mas_cercanos(mira, 2.0 + 2.5 * g.mod(Poderes.TELEQUINESIS), 1, true, quien)
	if not cerca.is_empty():
		punto = cerca[0].global_position + Vector3.UP
	var grueso := 0.05 + minf(g.potencia, 14.0) * 0.02
	Juego.actual.efectos.rayo(origen, punto, Poderes.COLORES[Poderes.RAYO], grueso)
	Juego.actual.efectos.rayo(punto + Vector3.UP * 14.0, punto, Color.WHITE, grueso)
	impacto(punto, g, quien, id, _plano(punto - origen, Vector3.FORWARD), resto, factor)


func _roca_del_cielo(quien: int, mira: Vector3, dir: Vector3, g: Golpe, id: int, resto: Array, factor: float, espera: float) -> void:
	var j := Juego.actual
	if espera > 0.0:
		await get_tree().create_timer(espera).timeout
	var lado := minf(3.6, 0.6 + g.potencia * 0.17)
	var caida := (0.5 + minf(0.5, g.potencia * 0.025)) / (1.0 + 0.7 * g.mod(Poderes.VIENTO))
	var falsa := MeshInstance3D.new()
	falsa.mesh = Efectos.piedra(id % 50)
	falsa.material_override = Efectos.mate(Color(0.6, 0.54, 0.5), "piedra")
	falsa.scale = Vector3.ONE * lado * 1.1
	j.add_child(falsa)
	for p in Poderes.CANTIDAD:
		if p in g.cadena:
			var cola := Efectos.estela(p, lado * 0.6, 30)
			cola.scale_amount_min /= lado  # la roca ya la agranda
			cola.scale_amount_max /= lado
			falsa.add_child(cola)
	j.efectos.aviso(mira, g.radio(), caida, Poderes.COLORES[Poderes.PIEDRA])
	var t := 0.0
	var punto := mira
	while t < caida:
		var delta := get_physics_process_delta_time()
		t += delta
		var mago: Mago = j.magos.get(quien)
		if g.mod(Poderes.TELEQUINESIS) > 0 and mago != null:
			punto = punto.move_toward(mago.mira, 5.0 * g.mod(Poderes.TELEQUINESIS) * delta)
		var f := minf(1.0, t / caida)
		falsa.global_position = (punto + Vector3(-5, 16, 4)).lerp(punto + Vector3.UP * lado * 0.5, f * f)
		falsa.rotation = Vector3(5, 3, 2) * f
		await get_tree().physics_frame
	falsa.queue_free()
	if not Red.manda():
		return
	impacto(punto + Vector3.UP * 0.3, g, quien, id, dir, resto, factor)
	var roca: int = Red.nuevo_id()
	var sale := dir * 7.0 * g.mod(Poderes.VIENTO)  # con viento, sigue de largo rodando
	Red.mundo("rocas", [[[roca, lado, 3.0 + minf(g.potencia, 12.0) + g.mod(Poderes.PIEDRA), 0.0, id % 50, punto + Vector3.UP * (lado * 0.5 + 0.1), sale.limit_length(45.0)]]])
	var o := j.cosa(roca) as Objeto
	o.tirador = quien
	_rocas.append(o)
	if _rocas.size() > MAX_ROCAS:
		var vieja: Variant = _rocas.pop_front()
		if is_instance_valid(vieja):
			vieja.quitar()


## Lo que se queda: dobles, puertas y paredes.
func _plantar(quien: int, origen: Vector3, mira: Vector3, dir: Vector3, g: Golpe) -> void:
	var j := Juego.actual
	var mago: Mago = j.magos[quien]
	var dura := 5.0 + 1.2 * g.potencia
	var piso := origen * Vector3(1, 0, 1)
	var costado := dir.cross(Vector3.UP)
	match g.forma:
		Poderes.ECO:
			# Uno por cada eco; más de cuatro, duran más.
			var n := g.cadena.count(Poderes.ECO)
			for i in mini(4, n):
				var d := Doble.new()
				d.golpe = g
				d.quien = quien
				d.vida = dura + maxi(0, n - 4) * 2.0
				j.add_child(d)
				d.global_position = _adentro(piso + costado * 1.5 * _lado(i + 1) - dir * 0.3 * i)
				d.armar(mago)
				d.apuntar(mira)
				j.efectos.brote(Poderes.ECO, d.mano(), 16, 4.0, 0.5, 0.5)
			mago.sonar("eco", 0.8, -4.0)
		Poderes.PORTAL:
			var p := Puertas.new()
			p.golpe = g
			p.quien = quien
			p.vida = dura + 2.0
			p.lugares = [_adentro(piso + dir * 1.9)]
			for i in g.copias():
				p.lugares.append(_adentro(mira + _alrededor(i, 2.6)))
			j.add_child(p)
			p.armar()
			mago.sonar("portal", 0.8, -3.0)
		Poderes.HIELO:
			for i in mini(8, g.copias()):
				var m := Muro.new()
				m.golpe = g
				m.quien = quien
				m.ancho = minf(16.0, 2.2 + 0.9 * g.potencia)
				m.vida = dura * (1.0 + 0.5 * g.mod(Poderes.PIEDRA))
				m.aguante = 5.0 + g.potencia + 6.0 * g.mod(Poderes.PIEDRA)
				m.rumbo = dir
				j.add_child(m)
				m.global_position = _adentro(mira + dir * 1.6 * i)
				m.armar()


func _adentro(v: Vector3) -> Vector3:
	var l := Juego.LADO / 2.0 - 1.4
	return Vector3(clampf(v.x, -l, l), 0.0, clampf(v.z, -l, l))


# --- Telequinesis -----------------------------------------------------------

func _agarrar(quien: int, mira: Vector3, g: Golpe, resto: Array, factor: float) -> void:
	soltar(quien)
	var a := Agarre.new()
	var cuantos := mini(12, g.cadena.count(Poderes.TELEQUINESIS) + g.mod(Poderes.ECO))
	a.cosas = _mas_cercanos(mira, 2.5 + minf(6.0, g.potencia * 0.4), cuantos, false, quien)
	if a.cosas.is_empty():
		Red.mundo("nada", [quien])
		return
	a.golpe = g
	a.resto = resto
	a.factor = factor
	a.cursor = mira
	agarres[quien] = a
	var ids := PackedInt32Array()
	for n in a.cosas:
		ids.append(Juego.actual.id_de(n))
		if n is Dummy:
			(n as Dummy).sostenido = true
	Red.mundo("agarra", [quien, ids])


func soltar(quien: int) -> void:
	if not agarres.has(quien):
		return
	var a: Agarre = agarres[quien]
	agarres.erase(quien)
	var g := a.golpe
	var mago: Mago = Juego.actual.magos.get(quien)
	var v := a.velocidad * 1.1
	if v.length() < 5.0 and mago != null:
		v = _plano(mago.mira - mago.global_position, Vector3.FORWARD) * (16.0 + 2.0 * g.potencia)
	v = v.limit_length(20.0 + 3.0 * g.potencia) * (1.0 + 0.4 * g.mod(Poderes.VIENTO))
	v = v.limit_length(90.0) + Vector3.UP * 2.0
	var carga := {}
	if g.tiene_mods():
		carga = {"cadena": g.cadena, "potencia": g.potencia, "quien": quien, "resto": a.resto, "factor": a.factor}
	var llevados := PackedInt32Array()
	for n: Variant in a.cosas:
		if not is_instance_valid(n):
			continue
		if n is Mago:  # a un mago lo mueve su dueño
			llevados.append(n.quien)
			continue
		n.tirador = quien
		n.carga = carga.duplicate()
		if n is Dummy:
			n.sostenido = false
			n.empuje = v
		else:
			n.linear_velocity = v
	Red.mundo("suelta", [quien, llevados, v, carga])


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
	if Red.manda() and Engine.get_physics_frames() % 24 == 0:
		_contagiar()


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


## El fuego pasa de uno a otro, cada vez con menos cuerda.
func _contagiar() -> void:
	var todos := moviles(0).filter(func(n: Node3D) -> bool: return n is Cuerpo)
	for n: Cuerpo in todos:
		if n.fuego < 1.4:
			continue
		for otro: Cuerpo in todos:
			if otro == n or otro.fuego > 0.3 or _plana(otro.global_position - n.global_position) > 2.3:
				continue
			if otro is Mago:
				if (otro as Mago).quien != n.tirador:
					pegar(otro as Mago, 0.0, Vector3.ZERO, n.tirador, n.fuego - 0.9)
			else:
				otro.tirador = n.tirador
				(otro as Dummy).quemar(n.fuego - 0.9)


# --- Donde llega -----------------------------------------------------------

func pifia(donde: Vector3, cadena: Array, potencia: float, quien: int) -> void:
	impacto(donde, Golpe.con(cadena, potencia, true), quien)


## Lo que llevaba encima algo que tiraron con telequinesis.
func estallar(donde: Vector3, carga: Dictionary) -> void:
	impacto(donde, Golpe.con(carga.cadena, carga.potencia), carga.quien, 0, Vector3.ZERO, carga.resto, carga.factor)


func impacto(donde: Vector3, g: Golpe, quien: int, hechizo := 0, dir := Vector3.ZERO, resto := [], factor := 1.0) -> void:
	if not Red.manda():
		return
	var radio := g.radio()
	Red.mundo("explota", [donde, PackedInt32Array(g.cadena), g.potencia, radio, quien, hechizo])
	var dano := g.dano()
	for n in moviles(quien):
		var fuera := (n.global_position - donde) * Vector3(1, 0, 1)
		if fuera.length() > radio:
			continue
		var fuerza := 1.0 - 0.6 * fuera.length() / radio
		var sale := _plano(fuera, dir if dir != Vector3.ZERO else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU))
		# El viento se lo lleva para donde iba el hechizo.
		var lleva := (sale + dir * 2.0).normalized()
		tocar(n, g, dano * fuerza, (sale * (3.0 + 1.7 * g.potencia) + Vector3.UP * (2.0 + minf(14.0, 0.8 * g.potencia))) * fuerza, quien, lleva)
	_saltar(donde + Vector3.UP * 0.6, null, g, quien)
	if not resto.is_empty():
		_abrir(quien, donde, dir, resto, maxi(1, g.mod(Poderes.PORTAL)), factor, hash([hechizo, Red.nuevo_id()]))


## Lo que los modificadores le hacen al que tocan, venga de donde venga. `hacia`: para dónde lo
## lleva el viento.
func tocar(n: Node3D, g: Golpe, dano: float, impulso: Vector3, quien: int, hacia := Vector3.ZERO) -> void:
	var v := g.mod(Poderes.VIENTO)
	impulso += hacia * 5.0 * v + Vector3.UP * minf(7.0, 1.2 * v)
	impulso = (impulso * (1.0 + 0.25 * g.mod(Poderes.PIEDRA))).limit_length(60.0)
	if n is Dummy:
		var d := n as Dummy
		d.tirador = quien
		d.recibir(dano, impulso)
		d.quemar(g.quema())
		d.enfriar(g.frio())
		if g.mod(Poderes.PIEDRA) > 0:
			d.caido = maxf(d.caido, minf(3.0, 0.5 + 0.35 * g.mod(Poderes.PIEDRA)))
	elif n is Mago:
		pegar(n as Mago, dano, impulso, quien, g.quema(), g.frio())
	elif n is Objeto:
		var o := n as Objeto
		o.sleeping = false
		o.tirador = quien
		o.linear_velocity += impulso / maxf(1.0, sqrt(o.mass) * 0.8)
		o.angular_velocity += Vector3(randf(), randf(), randf()) * 5.0


## Fuego amigo: lo decide el que manda, y el golpeado se lo aplica en su máquina.
func pegar(m: Mago, dano: float, impulso: Vector3, quien: int, quema := 0.0, frio := 0.0) -> void:
	if Red.manda() and Red.fuego_amigo and not m.muerto:
		Red.mundo("golpea", [m.quien, dano * DANO_A_MAGOS, impulso, quien, quema, frio])


## El rayo salta de uno a otro, y lleva los demás modificadores. Vuelve a pasar por el mismo si
## no hay nadie más, pero nunca dos veces seguidas.
func _saltar(desde: Vector3, ultimo: Node3D, g: Golpe, quien: int) -> void:
	var veces := {}
	var anterior := ultimo.get_instance_id() if ultimo != null else 0
	for i in mini(30, g.mod(Poderes.RAYO)):
		var mejor: Node3D = null
		var menos := 99999.0
		for n in _mas_cercanos(desde, 8.0, 20, true, quien):
			var cuesta: float = _plana(n.global_position - desde) + 50.0 * veces.get(n.get_instance_id(), 0)
			if n.get_instance_id() != anterior and cuesta < menos:
				menos = cuesta
				mejor = n
		if mejor == null:
			return
		anterior = mejor.get_instance_id()
		veces[anterior] = veces.get(anterior, 0) + 1
		var hasta := mejor.global_position + Vector3.UP
		Red.mundo("rayo", [desde, hasta])
		tocar(mejor, g, 9.0 + 3.0 * g.potencia, Vector3.UP * 2.0, quien, _plano(hasta - desde, Vector3.ZERO))
		desde = hasta
		await get_tree().create_timer(0.08).timeout


## Se abre un portal donde pegó, y los golpes que faltaban salen de ahí: una salida por portal,
## cada una hacia un enemigo.
func _abrir(quien: int, donde: Vector3, dir: Vector3, golpes: Array, salidas: int, factor: float, hechizo: int) -> void:
	if not Red.manda():
		return
	salidas = mini(salidas, 12)
	var cerca := _mas_cercanos(donde, 14.0, 12, true, quien)
	var lejos := cerca.filter(func(n: Node3D) -> bool: return _plana(n.global_position - donde) > 1.5)
	if not lejos.is_empty():  # al que acaba de pegarle, sólo si no hay otro
		cerca = lejos
	var miras := PackedVector3Array()
	for i in salidas:
		if i < cerca.size() or (not cerca.is_empty() and i % 2 == 0):
			miras.append(cerca[i % cerca.size()].global_position)
		else:
			miras.append(donde + _plano(dir, Vector3.FORWARD).rotated(Vector3.UP, 2.4 * i) * 6.0)
	Red.mundo("portal", [quien, donde, miras, golpes, factor * Golpe.reparto(salidas), hechizo])


## Corre en todas las máquinas.
func salir_del_portal(quien: int, donde: Vector3, miras: PackedVector3Array, golpes: Array, factor: float, hechizo: int) -> void:
	var lugar := Vector3(donde.x, 1.2, donde.z)
	Juego.actual.efectos.abrir_puerta(lugar, 0.5 + ENTRE_GOLPES * golpes.size())
	Juego.actual.sonidos.tocar("portal", 1.0, -5.0)
	await get_tree().create_timer(0.22).timeout
	for i in miras.size():
		_tanda(quien, lugar, miras[i] * Vector3(1, 0, 1), golpes, factor, hash([hechizo, i]))


## Lo que irradia algo que se queda en la arena, dos veces por segundo.
func aura(donde: Vector3, g: Golpe, alcance: float, quien: int) -> void:
	var v := g.mod(Poderes.VIENTO)
	for n in moviles(quien):
		var fuera := (n.global_position - donde) * Vector3(1, 0, 1)
		if fuera.length() > alcance or not n is Cuerpo:
			continue
		var sale := _plano(fuera, Vector3.RIGHT) * 5.0 * v
		if n is Dummy:
			var d := n as Dummy
			d.tirador = quien
			d.quemar(g.quema())
			d.enfriar(g.frio())
			d.empujar(sale)
		else:
			pegar(n as Mago, 0.0, sale, quien, g.quema(), g.frio())
	if g.mod(Poderes.RAYO) > 0:
		_saltar(donde + Vector3.UP, null, g, quien)


# --- A quién ----------------------------------------------------------------

## Todo lo que se puede golpear, menos el que tira.
func moviles(quien: int) -> Array[Node3D]:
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
	for n in moviles(quien):
		if solo_vivos and not n is Cuerpo:
			continue
		if _plana(n.global_position - donde) <= radio:
			lista.append(n)
	lista.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return _plana(a.global_position - donde) < _plana(b.global_position - donde))
	return lista.slice(0, cuantos)


func _plana(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()
