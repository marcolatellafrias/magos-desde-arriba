class_name Hechizos
extends Node
## Convierte una cadena en golpes y los suelta. Cada forma dice cómo viaja; lo que pasa al llegar
## es igual para todas (`impacto`), y lo que le pasa al que toca, también (`tocar`). Por eso un
## elemento nuevo anda con todos los demás sin escribir parejas.

const MAX_ROCAS := 14
const MAX_ORBES := 60
const DANO_A_MAGOS := 0.55  # un mago aguanta más que un dummy
const ENTRE_GOLPES := 0.17
const MAX_MUERTOS := 8  # cuántos levantados andan a la vez
const MAX_ESPIRITUS := 5  # de cada mago; si invoca otro, se va el que menos le queda

## Lo que lleva un mago con la mente. Sólo lo sabe el que manda.
class Agarre:
	var cosas: Array[Node3D] = []
	var golpe: Golpe
	var tiempo := 4.0
	var cursor := Vector3.ZERO
	var velocidad := Vector3.ZERO
	var gracia := 0.2  # que no se suelte antes de saber si tiene el clic apretado

var agarres := {}  # jugador -> Agarre
var _rocas: Array[Objeto] = []


## Corre en todas las máquinas: lo que se ve, en todas; lo que pega, sólo en la que manda.
func lanzar(mago: Mago, cadena: Array, potencia: float, mira: Vector3, hechizo: int, modo := Poderes.TOQUE) -> void:
	var factor := potencia / cadena.size()
	var golpes := Poderes.golpes(cadena)
	var forma: int = cadena[0]
	var dir := _plano(mira - mago.global_position, -mago.global_basis.z)
	if modo == Poderes.RAYO_SEGUIDO:
		impacto(mago.punta_del_rayo(), Golpe.con(cadena, potencia), mago.quien, hechizo, dir)
		return
	if modo == Poderes.MANTENIDO:
		_apagar_sostenido(mago, cadena, factor, dir, hechizo)
		return
	if not Poderes.es_ayuda(forma) and forma != Poderes.TELEQUINESIS and forma != Poderes.ESPIRITU:
		# La patada: cuanto más grande, más te tira.
		mago.empujar(-dir * minf(17.0, 1.0 + 1.35 * potencia) + Vector3.UP * clampf(potencia - 4.0, 0.0, 10.0) * 0.6)
		Juego.actual.efectos.brote(forma, mago.mano(), 6 + int(minf(potencia, 25.0) * 2), 4.0 + minf(potencia, 15.0), 0.5 + minf(potencia, 15.0) * 0.07, 0.35, dir)
	mago.sacudir(0.12 + minf(potencia, 12.0) * 0.05)
	mago.sonar("lanzar", clampf(1.3 - potencia * 0.06, 0.55, 1.3), -8.0 + minf(potencia, 8.0))
	if Poderes.es_ayuda(forma):
		_ayudar(mago, forma, potencia, mira, dir, cadena.size(), hechizo)
		return
	_tanda(mago.quien, null, mira, golpes, factor, hechizo)
	# Los dobles repiten los ataques, menos agarrar.
	if forma != Poderes.TELEQUINESIS:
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
		_soltar_golpe(quien, origen, mago.mira if i > 0 and desde == null else mira, g, hash([hechizo, i]), i)
		if i > 0 and desde == null:
			mago.sonar("lanzar", 1.2 + 0.05 * i, -9.0)
			mago.pose = 1.3


func _soltar_golpe(quien: int, origen: Vector3, mira: Vector3, g: Golpe, id: int, lugar := 0) -> void:
	var dir := _plano(mira - origen, Vector3.FORWARD)
	match g.forma:
		Poderes.FUEGO:
			if Puesto.todos("orbe").size() >= MAX_ORBES:
				return
			var orbe := Orbe.new()
			orbe.golpe = g
			orbe.direccion = dir
			orbe.quien = quien
			orbe.hechizo = id
			Juego.actual.add_child(orbe)
			orbe.global_position = origen + dir * 0.7
		Poderes.VIENTO:
			_rafaga(quien, origen, dir, mira, g)
		Poderes.RAYO:
			_descarga(quien, origen, mira, g, id)
		Poderes.PIEDRA:
			_roca_del_cielo(quien, mira, dir, g, id)
		Poderes.LUZ:  # varios golpes, varios haces en abanico
			var haz := Haz.new()
			haz.golpe = g
			haz.quien = quien
			haz.abre = 0.3 * _lado(lugar)
			haz.dir = dir.rotated(Vector3.UP, haz.abre)
			var m: Mago = Juego.actual.magos[quien]
			if _plana(origen - m.global_position) > 0.4:  # sale de un doble
				haz.desde = origen
			Juego.actual.add_child(haz)
			haz.armar()
		Poderes.PLANTA:
			var r := Raices.new()
			r.golpe = g
			r.quien = quien
			r.dir = dir.rotated(Vector3.UP, 0.28 * _lado(lugar))
			Juego.actual.add_child(r)
			r.global_position = origen * Vector3(1, 0, 1) + r.dir * 0.9
			r.armar()
		Poderes.TELEQUINESIS:
			if Red.manda():
				_agarrar(quien, mira, g)
		Poderes.ESPIRITU:
			if Red.manda():
				_invocar(quien, mira + dir.cross(Vector3.UP) * 1.8 * _lado(lugar), g)


## 0, 1, -1, 2, -2…
func _lado(i: int) -> float:
	return ceilf(i / 2.0) * (1.0 if i % 2 == 1 else -1.0)


func _plano(v: Vector3, si_no: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.05 else si_no


# --- Cómo viaja cada uno ---------------------------------------------------

func _rafaga(quien: int, origen: Vector3, dir: Vector3, mira: Vector3, g: Golpe) -> void:
	var alcance := minf(20.0, 7.5 + g.potencia * 0.9)
	Juego.actual.sonidos.tocar("viento", clampf(1.2 - g.potencia * 0.05, 0.6, 1.2), -5.0)
	Juego.actual.efectos.rafaga(origen, dir, alcance, g.potencia)
	for c: Cadaver in Puesto.todos("cadaver"):
		var hacia := (c.donde() - origen) * Vector3(1, 0, 1)
		if hacia.length() < alcance and hacia.normalized().dot(dir) > 0.75:
			c.golpear(c.donde(), 1.0, minf(6.0, g.potencia), dir)
	for p in Poderes.ATAQUES:
		if g.mod(p) > 0:
			Juego.actual.efectos.brote(p, origen + dir * 1.2, mini(50, 10 + g.mod(p) * 6), alcance * 1.6, 0.6, 0.7, dir)
	if not Red.manda():
		return
	# Lo que venía volando, vuelve.
	for d: Dardo in Puesto.todos("dardo"):
		var hacia := (d.global_position - origen) * Vector3(1, 0, 1)
		if d.quien == 0 and hacia.length() < alcance and (hacia.length() < 1.5 or hacia.normalized().dot(dir) > 0.6):
			Red.mundo("rebota", [d.numero, d.global_position, dir, quien])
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


func _descarga(quien: int, origen: Vector3, mira: Vector3, g: Golpe, id: int) -> void:
	var punto := mira + Vector3.UP * 0.3
	var cerca := _mas_cercanos(mira, 2.0 + 2.5 * g.mod(Poderes.TELEQUINESIS), 1, true, quien)
	if not cerca.is_empty():
		punto = cerca[0].global_position + Vector3.UP
	var grueso := 0.05 + minf(g.potencia, 14.0) * 0.02
	Juego.actual.efectos.rayo(origen, punto, Poderes.COLORES[Poderes.RAYO], grueso)
	Juego.actual.efectos.rayo(punto + Vector3.UP * 14.0, punto, Color.WHITE, grueso)
	impacto(punto, g, quien, id, _plano(punto - origen, Vector3.FORWARD))


func _roca_del_cielo(quien: int, mira: Vector3, dir: Vector3, g: Golpe, id: int) -> void:
	var j := Juego.actual
	var lado := minf(3.6, 0.6 + g.potencia * 0.17)
	var caida := (0.5 + minf(0.5, g.potencia * 0.025)) / (1.0 + 0.7 * g.mod(Poderes.VIENTO))
	var falsa := MeshInstance3D.new()
	falsa.mesh = Efectos.piedra(id % 50)
	falsa.material_override = Efectos.mate(Color(0.6, 0.54, 0.5), "piedra")
	falsa.scale = Vector3.ONE * lado * 1.1
	j.add_child(falsa)
	for p in Poderes.ATAQUES:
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
	impacto(punto + Vector3.UP * 0.3, g, quien, id, dir)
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


# --- Lo que se sostiene -------------------------------------------------------

## El clic lo termina: las bolas del anillo salen disparadas, o un último latido más fuerte.
func _apagar_sostenido(mago: Mago, cadena: Array, factor: float, dir: Vector3, hechizo: int) -> void:
	mago.sacudir(0.3)
	if cadena[0] == Poderes.VIDA:
		if Red.manda():
			latido(mago, cadena.size(), 2.0)
		return
	mago.sonar("lanzar", 0.7, -2.0)
	var n := Anillo.cuantas(cadena)
	for i in n:
		var g := Golpe.con(cadena, factor * (0.8 + 0.3 * cadena.count(Poderes.FUEGO)))
		g.fuerza = cadena.size() * 0.6
		var va := dir.rotated(Vector3.UP, TAU * i / n)
		_soltar_golpe(mago.quien, mago.global_position + Vector3.UP * 1.2 + va * 2.0, mago.global_position + va * 20.0, g, hash([hechizo, i]))


## La curación alrededor: cada pulso acertado cura más, y al caído le va juntando hasta que vuelve.
func latido(mago: Mago, n: int, veces: float) -> void:
	var cuanto := (5.0 + 1.5 * n) * veces
	for m: Mago in Juego.actual.magos.values():
		if _plana(m.global_position - mago.global_position) > Aura.RADIO + 0.3:
			continue
		if not m.muerto:
			if m.vida < Mago.VIDA_MAX:
				Red.mundo("cura", [m.quien, cuanto])
		elif m.espera_vida and m.nivel != Muertes.DESINTEGRADO:
			m.junta += cuanto * (0.7 if m.nivel == Muertes.DESMEMBRADO else 1.5)
			if m.junta >= Mago.JUNTA:
				Red.mundo("revive", [m.quien, m.junta])
			else:
				Red.mundo("junta", [m.quien, m.junta])


# --- Ayudas -----------------------------------------------------------------

## Cada eslabón de más la hace más grande o más larga, y nada más.
func _ayudar(mago: Mago, forma: int, potencia: float, mira: Vector3, dir: Vector3, n: int, id: int) -> void:
	var j := Juego.actual
	var piso := mago.global_position * Vector3(1, 0, 1)
	match forma:
		Poderes.ECO:
			# Uno por cada eco; más de cuatro, duran más.
			var costado := dir.cross(Vector3.UP)
			for i in mini(4, n):
				var d := Doble.new()
				d.quien = mago.quien
				d.vida = 6.0 + 1.2 * potencia + maxi(0, n - 4) * 2.0
				j.add_child(d)
				d.global_position = _adentro(piso + costado * 1.5 * _lado(i + 1) - dir * 0.3 * i)
				d.armar(mago)
				d.apuntar(mira)
				j.efectos.brote(Poderes.ECO, d.mano(), 16, 4.0, 0.5, 0.5)
			mago.sonar("eco", 0.8, -4.0)
		Poderes.PORTAL:
			var p := Puertas.new()
			p.quien = mago.quien
			p.vida = 6.0 + 3.0 * potencia
			p.lugares = [_adentro(piso + dir * 1.9), _adentro(mira)]
			j.add_child(p)
			p.armar()
			mago.sonar("portal", 0.8, -3.0)
		Poderes.HIELO:
			var m := Muro.new()
			m.numero = id
			m.quien = mago.quien
			m.ancho = minf(16.0, 2.6 + 1.1 * potencia)
			m.vida = 7.0 + potencia
			m.aguante = 8.0 + 3.0 * potencia
			m.rumbo = dir
			j.add_child(m)
			m.global_position = _adentro(mira)
			m.armar()
		Poderes.TIEMPO:
			mago.sonar("tiempo", 0.9, -2.0)
			if Red.manda():
				_frenar(mago, potencia, mira)
		Poderes.VIDA:
			mago.sonar("vida", 0.9, -2.0)
			if Red.manda():
				_dar_vida(mago, potencia, mira)
		Poderes.NECROMANCIA:
			mago.sonar("necro", 0.9, 0.0)
			j.efectos.brote(Poderes.NECROMANCIA, mira + Vector3.UP * 0.2, 24, 3.0, 0.9, 1.0)
			if Red.manda():
				_levantar(mago, potencia, mira, n)


## Un muerto por eslabón, los que estén más cerca del cursor. El entero pelea y el que quedó en
## pedazos se arrastra; del desintegrado no hay nada que levantar. Si sobran eslabones, duran más.
func _levantar(mago: Mago, potencia: float, mira: Vector3, n: int) -> void:
	var j := Juego.actual
	var hay: Array = j.restos.keys().filter(func(k: int) -> bool:
		var donde := j.lugar_resto(k)
		return donde != Vector3.INF and _plana(donde - mira) < 3.5 + 0.5 * n)
	hay.sort_custom(func(a: int, b: int) -> bool: return _plana(j.lugar_resto(a) - mira) < _plana(j.lugar_resto(b) - mira))
	var andan := j.dummies.filter(func(d: Dummy) -> bool: return d.bando != 0 and not d.muerto and not d is Espiritu).size()
	hay = hay.slice(0, maxi(0, mini(n, MAX_MUERTOS - andan)))
	if hay.is_empty():
		Red.mundo("sin_muertos", [mago.quien])
		return
	var dura := 9.0 + 2.0 * potencia + 2.0 * (n - hay.size())
	for k: int in hay:
		var r: Dictionary = j.restos[k]
		var cual := j.dummies.size()
		for d in j.dummies:
			if d is Enemigo and d.muerto and (d as Enemigo).tipo == r.tipo:
				cual = d.indice
				break
		Red.mundo("zombi", [cual, r.tipo, _adentro(j.lugar_resto(k)) + Vector3.UP * 0.1, mago.quien, r.nivel, dura, k])


## Un soldado por golpe. Los que ya se fueron dejan su número libre para el que viene.
func _invocar(quien: int, donde: Vector3, g: Golpe) -> void:
	var j := Juego.actual
	var mios := j.dummies.filter(func(d: Dummy) -> bool: return d is Espiritu and not d.muerto and d.bando == quien)
	if mios.size() >= MAX_ESPIRITUS:
		mios.sort_custom(func(a: Espiritu, b: Espiritu) -> bool: return a.dura < b.dura)
		(mios[0] as Espiritu)._morir(Vector3.ZERO)
	var cual := j.dummies.size()
	for d in j.dummies:
		if d is Espiritu and d.muerto:
			cual = d.indice
			break
	Red.mundo("espiritu", [cual, _adentro(donde) + Vector3.UP * 0.1, quien, PackedInt32Array(g.cadena), g.potencia, 14.0 + 2.0 * g.potencia])


## Al aliado que apuntás le alarga el pulso; si no hay, frena a los bichos de la zona; si no hay
## ninguno, es para vos.
func _frenar(mago: Mago, potencia: float, mira: Vector3) -> void:
	var dura := 4.0 + 2.5 * potencia
	var quien := _aliado(mago, mira, false)
	var radio := 2.2 + 0.4 * potencia
	if quien == mago:
		var frenados := moviles(mago.quien).filter(func(n: Node3D) -> bool: return n is Dummy and _plana(n.global_position - mira) < radio)
		for d: Dummy in frenados:
			d.lento = maxf(d.lento, dura)
		if not frenados.is_empty():
			Red.mundo("zona_lenta", [mira, radio])
			return
	Red.mundo("da_tiempo", [quien.quien, dura])


## Revive al caído que apuntás, o cura al aliado; si no hay, a vos.
func _dar_vida(mago: Mago, potencia: float, mira: Vector3) -> void:
	var cuanto := 18.0 * potencia
	var caido := _aliado(mago, mira, true)
	if caido != mago and caido.nivel == Muertes.DESINTEGRADO:
		Red.mundo("sin_cuerpo", [mago.quien])
	elif caido != mago:  # en pedazos, cuesta el doble
		Red.mundo("revive", [caido.quien, cuanto * (0.5 if caido.nivel == Muertes.DESMEMBRADO else 1.0)])
	else:
		Red.mundo("cura", [_aliado(mago, mira, false).quien, cuanto])


func _aliado(mago: Mago, mira: Vector3, caido: bool) -> Mago:
	var mejor := mago
	var menos := 3.0
	for m: Mago in Juego.actual.magos.values():
		var d := _plana(m.global_position - mira)
		if m != mago and d < menos and (m.espera_vida if caido else not m.muerto):
			menos = d
			mejor = m
	return mejor


func _adentro(v: Vector3) -> Vector3:
	var l := Juego.LADO / 2.0 - 1.4
	return Vector3(clampf(v.x, -l, l), 0.0, clampf(v.z, -l, l))


# --- Telequinesis -----------------------------------------------------------

func _agarrar(quien: int, mira: Vector3, g: Golpe) -> void:
	soltar(quien)
	if _traer_baston(quien, mira):
		return
	var a := Agarre.new()
	var cuantos := mini(12, g.cadena.count(Poderes.TELEQUINESIS))
	a.cosas = _mas_cercanos(mira, 2.5 + minf(6.0, g.potencia * 0.4), cuantos, false, quien)
	# Una poción en el aire se ataja antes que cualquier otra cosa.
	var vuelan := _mas_cercanos(mira, 4.5 + minf(4.0, g.potencia * 0.4), 200, false, quien).filter(func(n: Node3D) -> bool: return n is Frasco)
	if not vuelan.is_empty():
		a.cosas.assign(vuelan.slice(0, cuantos))
	if a.cosas.is_empty():
		Red.mundo("nada", [quien])
		return
	a.golpe = g
	a.cursor = mira
	agarres[quien] = a
	var ids := PackedInt32Array()
	for n in a.cosas:
		ids.append(Juego.actual.id_de(n))
		if n is Dummy:
			(n as Dummy).sostenido = true
	Red.mundo("agarra", [quien, ids])


## Un bastón tirado vuela a los pies del que lo perdió (el más cercano con las manos vacías).
func _traer_baston(quien: int, mira: Vector3) -> bool:
	var j := Juego.actual
	for t: Tirado in j.tirados.values():
		if Items.de(t.item).clase != Items.BASTON or not t.se_puede() or _plana(t.global_position - mira) > 2.5:
			continue
		var para: Mago = null
		for m: Mago in j.magos.values():
			if not m.muerto and Red.jugadores.has(m.quien) and Red.jugadores[m.quien].baston == -1 and (para == null or _plana(m.global_position - t.global_position) < _plana(para.global_position - t.global_position)):
				para = m
		if para == null:
			para = j.magos[quien]
		Red.mundo("acerca", [t.numero, para.global_position * Vector3(1, 0, 1)])
		return true
	return false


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
		carga = {"cadena": g.cadena, "potencia": g.potencia, "quien": quien}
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
			n.empuje = v / sqrt(n.peso)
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
		var v: Vector3 = ((meta - n.global_position) * 10.0).limit_length(32.0 / (n.peso if n is Dummy else 1.0))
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
	impacto(donde, Golpe.con(carga.cadena, carga.potencia), carga.quien)


func impacto(donde: Vector3, g: Golpe, quien: int, hechizo := 0, dir := Vector3.ZERO) -> void:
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
		tocar(n, g, dano * fuerza, (sale * (3.0 + 1.7 * g.potencia) + Vector3.UP * (2.0 + minf(14.0, 0.8 * g.potencia))) * fuerza, quien, lleva, g.fuerza * (1.0 if fuera.length() < radio * 0.55 else 0.6))
	_saltar(donde + Vector3.UP * 0.6, null, g, quien)


## Lo que los modificadores le hacen al que tocan, venga de donde venga. `hacia`: para dónde lo
## lleva el viento.
func tocar(n: Node3D, g: Golpe, dano: float, impulso: Vector3, quien: int, hacia := Vector3.ZERO, fuerza := -1.0) -> void:
	if fuerza < 0.0:
		fuerza = g.fuerza
	var v := g.mod(Poderes.VIENTO)
	impulso += hacia * 5.0 * v + Vector3.UP * minf(7.0, 1.2 * v)
	impulso = (impulso * (1.0 + 0.25 * g.mod(Poderes.PIEDRA))).limit_length(60.0)
	if n is Dummy:
		var d := n as Dummy
		d.tirador = quien
		d.recibir(dano, impulso, g.muerte(), fuerza)
		d.quemar(g.quema())
		d.electrocutar(g.descarga())
		if not d.muerto:
			d.ciego = maxf(d.ciego, g.ciega())
			d.raiz = maxf(d.raiz, g.clava() / sqrt(d.peso))
		if g.mod(Poderes.PIEDRA) > 0:
			d.caido = maxf(d.caido, minf(3.0, 0.5 + 0.35 * g.mod(Poderes.PIEDRA)) / d.peso)
	elif n is Mago:
		pegar(n as Mago, dano, impulso, quien, g.quema(), g.muerte(), fuerza, g.descarga(), g.ciega(), g.clava())
	elif n is Objeto:
		var o := n as Objeto
		o.sleeping = false
		o.tirador = quien
		o.linear_velocity += impulso / maxf(1.0, sqrt(o.mass) * 0.8)
		o.angular_velocity += Vector3(randf(), randf(), randf()) * 5.0


## Fuego amigo: lo decide el que manda, y el golpeado se lo aplica en su máquina.
func pegar(m: Mago, dano: float, impulso: Vector3, quien: int, quema := 0.0, con := -1, fuerza := 1.0, descarga := 0.0, ciega := 0.0, clava := 0.0) -> void:
	if Red.manda() and Red.se_lastiman() and not m.muerto:
		Red.mundo("golpea", [m.quien, dano * DANO_A_MAGOS, impulso, quien, quema, con, fuerza, descarga, ciega, clava])


## Lo que le hace un bicho.
func lastimar(m: Mago, dano: float, impulso: Vector3, con := -1, fuerza := 1.0) -> void:
	if Red.manda() and not m.muerto:
		Red.mundo("golpea", [m.quien, dano, impulso, 0, 0.0, con, fuerza, 0.0, 0.0, 0.0])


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
		tocar(mejor, g, 9.0 + 3.0 * g.potencia, Vector3.UP * 2.0, quien, _plano(hasta - desde, Vector3.ZERO), g.fuerza * 0.5)
		desde = hasta
		await get_tree().create_timer(0.08).timeout


# --- A quién ----------------------------------------------------------------

## Todo lo que se puede golpear, menos el que tira.
func moviles(quien: int) -> Array[Node3D]:
	var res: Array[Node3D] = []
	if Red.se_lastiman():
		for m: Mago in Juego.actual.magos.values():
			if m.quien != quien and not m.muerto:
				res.append(m)
	for n in get_tree().get_nodes_in_group("movible"):
		if n is Dummy and ((n as Dummy).muerto or (n as Dummy).bando != 0):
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
