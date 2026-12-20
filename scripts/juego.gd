class_name Juego
extends Node3D
## Arma el nivel, la cámara y la entrada. Todo lo demás se busca por Juego.actual.

const LADO := 34.0
const ALTAR := Vector3(0, 0, -13.0)  # donde vuelven los que quedaron en nada
const CAMARA := Vector3(0, 17.0, 10.4)

static var actual: Juego
static var _ya_eligio := false

var mago: Mago  # el mío
var magos := {}  # jugador -> Mago, el mío incluido
var dummies: Array[Dummy] = []
var frasco_en_mano := ""  # la poción cuya tecla está apretada
var _desde_frasco := 0.0
var cosas := {}  # id -> Objeto: lo suelto que comparten todos
var inventario: PanelInventario
var pausa: PanelPausa
var mochila: PanelMochila
var taller: PanelTaller
var cofres: Array[Cofre] = []
var tirados := {}  # número -> Tirado: los ítems del piso
var mirado: Usable  # sobre qué está el cursor
var _derecho := false  # el clic derecho apretado es para caminar: no cayó en una ventana ni en algo que se usa
var _voy_a: Usable  # lo voy a usar cuando llegue
var restos := {}  # número -> un muerto que se puede levantar: tipo, nivel, dónde, hasta cuándo
var _muertes := 0
var bajas := {}  # jugador -> a cuántos mató
var _ambiental: Environment
var _sol: DirectionalLight3D
var _penumbra := 0.0
var camara: Camera3D
var hechizos: Hechizos
var oleadas := Oleadas.new()
var efectos: Efectos
var sonidos: Sonidos
var hud: Hud
var cursor_forzado: Variant = null  # para las pruebas
var _marca := 0.0
var _zoom := 1.0


func _ready() -> void:
	actual = self
	Engine.time_scale = 1.0
	get_tree().paused = false
	if get_tree().get_script() == null:  # las pruebas no usan lo que eligió el jugador
		Opciones.leer()
	Mochila.empezar(get_tree().get_script() != null)
	_ambiente()
	_nivel()
	sonidos = Sonidos.new()
	add_child(sonidos)
	var orden: Array = Red.jugadores.keys()
	orden.sort()
	for i in orden.size():
		var m := Mago.new()
		m.quien = orden[i]
		m.es_mio = m.quien == Red.yo()
		m.nombre = Red.jugadores[m.quien].nombre
		m.aspecto = Red.jugadores[m.quien].aspecto
		m.vestir(m.aspecto)
		m.position = Vector3((i - (orden.size() - 1) / 2.0) * 2.6, 0.1, 5)
		magos[m.quien] = m
		if m.es_mio:
			mago = m
	camara = Camera3D.new()
	camara.fov = 45.0
	add_child(camara)
	camara.position = mago.position + CAMARA
	camara.look_at(mago.position)
	efectos = Efectos.new()
	hechizos = Hechizos.new()
	add_child(efectos)
	add_child(hechizos)
	add_child(oleadas)
	for m: Mago in magos.values():
		add_child(m)
	for m: Mago in magos.values():  # entre magos no se chocan
		for otro: Mago in magos.values():
			if otro != m:
				m.add_collision_exception_with(otro)
	var capa := CanvasLayer.new()
	add_child(capa)
	hud = Hud.new()
	capa.add_child(hud)
	if Red.activa or Red.estado != "Jugando solo":  # entró o se fue alguien, o se cortó
		hud.decir(Red.estado, Color.WHITE)
	inventario = PanelInventario.new()
	capa.add_child(inventario)
	mochila = PanelMochila.new()
	mochila.hide()
	capa.add_child(mochila)
	taller = PanelTaller.new()
	capa.add_child(taller)
	pausa = PanelPausa.new()
	capa.add_child(pausa)
	# La primera vez que se abre el juego, se eligen los elementos.
	inventario.visible = not _ya_eligio and get_tree().get_script() == null
	_ya_eligio = true
	for donde: Vector3 in [Vector3(0, 0.1, -2), Vector3(-4.5, 0.1, -4), Vector3(4.5, 0.1, -4), Vector3(-2.2, 0.1, -7.5), Vector3(2.2, 0.1, -7.5)]:
		var d := Dummy.new()
		d.casa = donde
		d.position = donde
		d.rotation.y = PI
		d.indice = dummies.size()
		dummies.append(d)
		add_child(d)
	for donde: Vector3 in [Vector3(-8, 0.5, 2), Vector3(-9, 0.5, 2.8), Vector3(-8.5, 1.5, 2.3), Vector3(8, 0.5, 1), Vector3(9, 0.5, 2)]:
		var caja := Objeto.crear(Vector3.ONE * 0.9, Color(0.5, 0.33, 0.18), 2.0)
		caja.position = donde
		add_child(caja)
		registrar(caja, cosas.size() + 1)


# --- Cofres, ítems en el piso y estaciones -------------------------------------

func _lugares_de_uso() -> void:
	for donde: Vector3 in [Vector3(-12.5, 0, -12), Vector3(12.5, 0, -12), Vector3(-12.5, 0, 12.5), Vector3(12.5, 0, 12.5)]:
		var c := Cofre.new()
		c.indice = cofres.size()
		c.position = donde
		c.rotation.y = -signf(donde.x) * 0.5
		cofres.append(c)
		add_child(c)
	for q: Array in [["caldero", Vector3(-12.5, 0, 2)], ["yunque", Vector3(12.5, 0, 2)]]:
		var e := Estacion.new()
		e.cual = q[0]
		e.position = q[1]
		add_child(e)


## Lo que cambia el mundo lo decide el que manda: se le pide.
func pedir(que: String, datos: Array) -> void:
	if Red.manda():
		atender(Red.yo(), que, datos)
	else:
		Red.contar("pide", [mago.conjuro.foto(), que, datos])


func atender(quien: int, que: String, d: Array) -> void:
	match que:
		"abre":
			if cofres[d[0]].abierto:
				return
			Red.mundo("cofre", [d[0], true])
			var c := cofres[d[0]]
			var cosas_de_adentro := Items.botin()
			for i in cosas_de_adentro.size():
				# En abanico, para el lado del centro de la arena.
				var a := atan2(-c.position.x, -c.position.z) + (i - (cosas_de_adentro.size() - 1) / 2.0) * 0.55
				_cae(cosas_de_adentro[i], c.position + Vector3.UP * 0.5, c.position + Vector3(sin(a), 0, cos(a)) * (1.9 + 0.5 * (i % 2)))
		"toma":
			if tirados.has(d[0]):
				Red.mundo("tomado", [d[0], quien])
		"tira":
			if Items.vale(d[0]):
				_cae(d[0], d[1], d[2])
		"frasco":  # qué poción, qué tan buena, desde dónde, hasta dónde
			Red.mundo("frasco", [Red.nuevo_id(), d[0], d[1], d[2], Frasco.tiro(d[2], d[3]), quien])
		"revive":
			if magos.has(d[0]):
				var m: Mago = magos[d[0]]
				Red.mundo("revive", [d[0], d[1] * (0.5 if m.nivel == Muertes.DESMEMBRADO else 1.0)])


func _cae(item: Dictionary, desde: Vector3, hasta: Vector3) -> void:
	if tirados.size() >= 60:  # el más viejo se pierde, si no es un bastón
		for n: int in tirados:
			if Items.de(tirados[n].item).clase != Items.BASTON:
				Red.mundo("tomado", [n, 0])
				break
	var l := LADO / 2.0 - 2.6
	Red.mundo("cae", [Red.nuevo_id(), item, desde, Vector3(clampf(hasta.x, -l, l), 0, clampf(hasta.z, -l, l))])


## Lo dejo en el piso: donde lo solté, si no es muy lejos.
func tirar_item(item: Dictionary, donde: Variant = null) -> void:
	var aca := mago.global_position * Vector3(1, 0, 1)
	var alli: Vector3 = donde if donde != null else aca - mago.global_basis.z * 1.5
	pedir("tira", [item, aca + Vector3.UP, aca + (alli - aca).limit_length(5.0)])


## Lo que se puede usar donde está el cursor.
func _usable_en(punto: Vector3) -> Usable:
	var mejor: Usable = null
	var menos := 1.0
	for u: Usable in Puesto.todos("usable"):
		# Lo alto tapa el piso de atrás: el cursor cae un poco más lejos.
		var lejos := (u.global_position + Vector3(0, 0, -0.35)).distance_to(punto) / u.blanco
		if u.se_puede() and lejos < menos:
			menos = lejos
			mejor = u
	return mejor


## Sin bastón, pasar por arriba de uno alcanza para juntarlo.
func _juntar_baston() -> void:
	if not Mochila.puesto.baston.is_empty() or mago.muerto:
		return
	for t: Tirado in tirados.values():
		if t.se_puede() and Items.de(t.item).clase == Items.BASTON and t.global_position.distance_to(mago.global_position) < 1.0:
			t.usar()
			return


func _ir_a_usar() -> void:
	if not is_instance_valid(_voy_a) or not _voy_a.se_puede() or mago.muerto:
		_voy_a = null
		return
	var hasta := (_voy_a.global_position - mago.global_position) * Vector3(1, 0, 1)
	if hasta.length() > _voy_a.alcance:
		mago.destino = mago.global_position + hasta.normalized() * (hasta.length() - _voy_a.alcance + 0.3)
	elif not mago.conjuro.activo():
		mago.destino = mago.global_position
		var u := _voy_a
		_voy_a = null
		u.usar()


# --- El aprendiz, para cuando juego solo --------------------------------------

func traer_aprendiz() -> void:
	if magos.has(Aprendiz.NUMERO):
		return
	var m := Aprendiz.new()
	m.vestir(m.aspecto)
	m.position = Vector3(2.6, 0.1, 3.0)
	magos[m.quien] = m
	add_child(m)
	m.add_collision_exception_with(mago)
	mago.add_collision_exception_with(m)
	efectos.humo(m.position + Vector3.UP, 12, 0.8)


func despedir_aprendiz() -> void:
	quitar_mago(Aprendiz.NUMERO)


# --- Lo compartido -----------------------------------------------------------

## `id` 0: cada máquina tiene la suya, y con amigos la telequinesis no la agarra.
func registrar(o: Objeto, id: int) -> void:
	if id == 0:
		if Red.activa:
			o.remove_from_group("movible")
		return
	o.red_id = id
	cosas[id] = o
	o.tree_exited.connect(func() -> void: cosas.erase(id))
	if not Red.manda():
		o.copia = Copia.new()
		o.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		o.freeze = true


## Los dummies van en negativo, y los magos de -100 para abajo.
func cosa(id: int) -> Node3D:
	if id <= -100:
		for m: Mago in magos.values():
			if id_de(m) == id:
				return m
		return null
	return dummies[-id - 1] if id < 0 else cosas.get(id)


func id_de(n: Node3D) -> int:
	if n is Mago:
		return -100 - (n as Mago).aspecto
	return -(n as Dummy).indice - 1 if n is Dummy else (n as Objeto).red_id


func mago_cercano(donde: Vector3) -> Mago:
	var mejor := mago
	for m: Mago in magos.values():
		if m.global_position.distance_squared_to(donde) < mejor.global_position.distance_squared_to(donde):
			mejor = m
	return mejor


## Para volver a entrar: lo más lejos posible de los demás.
func lugar_libre(quien: Mago) -> Vector3:
	var mejor := Vector3(0, 0.1, 8)
	var lejos := -1.0
	for p: Vector3 in [Vector3(-7, 0.1, 7), Vector3(7, 0.1, 7), Vector3(-7, 0.1, -8), Vector3(7, 0.1, -8), Vector3(0, 0.1, 9)]:
		var cerca := 99.0 + randf()
		for m: Mago in magos.values():
			if m != quien:
				cerca = minf(cerca, m.global_position.distance_to(p))
		if cerca > lejos:
			lejos = cerca
			mejor = p
	return mejor


func anotar_baja(de: int, a: int) -> void:
	if not magos.has(de) or not magos.has(a) or de == a:
		return
	bajas[de] = bajas.get(de, 0) + 1
	if a == Red.yo():
		hud.decir("Te mató " + magos[de].nombre, Color(1, 0.35, 0.3), 4)
	elif de == Red.yo():
		hud.decir("¡Mataste a " + magos[a].nombre + "!", Color(1, 0.85, 0.35), 4)
	else:
		hud.decir("%s mató a %s" % [magos[de].nombre, magos[a].nombre], Color.WHITE)


func quitar_mago(quien: int) -> void:
	var m: Mago = magos.get(quien)
	if m == null or m == mago:
		return
	hud.decir("Se fue " + m.nombre, Color.GRAY)
	efectos.humo(m.global_position + Vector3.UP, 12, 0.8)
	magos.erase(quien)
	if m._alma != null:
		m._alma.queue_free()
	for otro: Mago in magos.values():
		if otro._lo_lleva == quien:
			otro.llevado_por(0)
	m.queue_free()


## Lo que cambió de lugar, en tandas que entran en un paquete.
func foto_mundo(todo: bool) -> Array:
	var quietos := PackedFloat32Array()
	for d in dummies:
		quietos.append_array(d.foto())
	var tandas := []
	if dummies.size() > 8:  # con muchos bichos van aparte, para que entre en un paquete
		tandas.append([quietos, PackedInt32Array(), PackedFloat32Array()])
		quietos = PackedFloat32Array()
	var ids := PackedInt32Array()
	var lugares := PackedFloat32Array()
	for id: int in cosas:
		var o: Objeto = cosas[id]
		if o.sleeping and not todo:
			continue
		var p := o.global_position
		var q := o.global_basis.get_rotation_quaternion()
		ids.append(id)
		lugares.append_array(PackedFloat32Array([p.x, p.y, p.z, q.x, q.y, q.z, q.w]))
		if ids.size() == 25:
			tandas.append([quietos, ids, lugares])
			quietos = PackedFloat32Array()
			ids = PackedInt32Array()
			lugares = PackedFloat32Array()
	if not ids.is_empty() or not quietos.is_empty():
		tandas.append([quietos, ids, lugares])
	return tandas


func recibir_mundo(quietos: PackedFloat32Array, ids: PackedInt32Array, l: PackedFloat32Array) -> void:
	if quietos.size() == dummies.size() * 6:
		for i in dummies.size():
			dummies[i].recibir_foto(quietos.slice(i * 6, i * 6 + 6))
	for i in ids.size():
		var o: Objeto = cosas.get(ids[i])
		if o != null and o.copia != null:
			var k := i * 7
			o.copia.poner(Vector3(l[k], l[k + 1], l[k + 2]), Quaternion(l[k + 3], l[k + 4], l[k + 5], l[k + 6]).normalized())


func _sacar_orbe(hechizo: int) -> void:
	for o in get_tree().get_nodes_in_group("orbe"):
		if (o as Orbe).hechizo == hechizo:
			o.queue_free()


## Las muertes llegan en el mismo orden a todas las máquinas: alcanza con contarlas.
func _anotar_resto(d: Dummy, cuanto: int) -> void:
	_muertes += 1
	if d.bando != 0 or cuanto == Muertes.DESINTEGRADO:
		return
	restos[_muertes] = {"tipo": (d as Enemigo).tipo if d is Enemigo else Enemigo.MUNECO, "nivel": cuanto, "donde": d.global_position,
		"hasta": Time.get_ticks_msec() + 14000, "cadaver": d._cadaver if cuanto == Muertes.ENTERO else null}
	if restos.size() > 30:
		restos.erase(restos.keys()[0])


## Dónde está ese muerto; INF si ya no está.
func lugar_resto(k: int) -> Vector3:
	var r: Dictionary = restos[k]
	if r.nivel == Muertes.ENTERO:
		return r.cadaver.donde() if is_instance_valid(r.cadaver) and not r.cadaver.is_queued_for_deletion() else Vector3.INF
	return r.donde if Time.get_ticks_msec() < r.hasta else Vector3.INF


## Lo que decide el que manda y pasa en todas las máquinas.
func pasar(que: String, d: Array) -> void:
	match que:
		"cofre":  # cuál, si se abre
			cofres[d[0]].poner(d[1])
		"cae":  # número, ítem, de dónde, adónde
			var t := Tirado.new()
			t.armar(d[0], d[1], d[2], d[3])
			tirados[d[0]] = t
			add_child(t)
		"acerca":  # cuál, adónde: lo trae la telequinesis
			if tirados.has(d[0]):
				tirados[d[0]].volar(d[1])
		"tomado":  # cuál, quién (0: nadie)
			var t: Tirado = tirados.get(d[0])
			if t == null:
				return
			tirados.erase(d[0])
			if d[1] == Red.yo():
				if Mochila.juntar(t.item):
					hud.decir("+ " + t.titulo, Color(1, 0.9, 0.6))
					sonidos.tocar("chof", 1.4, -6.0)
				else:
					tirar_item(t.item)
			t.queue_free()
		"explota":  # dónde, cadena, potencia, radio, de quién, qué hechizo
			_sacar_orbe(d[5])
			var cadena := Array(d[1])
			var potencia: float = d[2]
			efectos.explosion(d[0], cadena, potencia, d[3], d[4] == Red.yo())
			for m: Muro in Puesto.todos("muro"):
				m.golpear(d[0], d[3], potencia)
			for c: Cadaver in Puesto.todos("cadaver"):
				c.golpear(d[0], d[3], cadena.size())
			sonidos.tocar("explosion", clampf(1.5 - potencia * 0.1, 0.5, 1.5), clampf(-16.0 + potencia * 2.2, -16.0, 2.0))
			if Poderes.RAYO in cadena:
				sonidos.tocar("rayo", randf_range(0.8, 1.1), -5.0)
		"bicho":  # cuál, de qué tipo, dónde
			if d[0] >= dummies.size():
				var nuevo := Enemigo.new()
				nuevo.tipo = d[1]
				nuevo.indice = dummies.size()
				dummies.append(nuevo)
				add_child(nuevo)
			(dummies[d[0]] as Enemigo).nacer(d[2])
		"zombi":  # cuál, tipo, dónde, de quién, cómo había quedado, cuánto dura, qué muerto era
			if d[0] >= dummies.size():
				var nuevo := Enemigo.new()
				nuevo.tipo = d[1]
				nuevo.indice = dummies.size()
				dummies.append(nuevo)
				add_child(nuevo)
			if restos.has(d[6]):
				if is_instance_valid(restos[d[6]].cadaver):
					restos[d[6]].cadaver.queue_free()
				restos.erase(d[6])
			(dummies[d[0]] as Enemigo).levantarse(d[2], d[3], d[4], d[5])
			sonidos.tocar("necro", randf_range(1.2, 1.6), -7.0)
		"espiritu":  # cuál, dónde, de quién, su cadena, con qué potencia, cuánto dura
			var e := Espiritu.new()
			e.golpe = Golpe.con(Array(d[3]), d[4])
			e.indice = d[0]
			if d[0] < dummies.size():
				dummies[d[0]].queue_free()
				dummies[d[0]] = e
			else:
				dummies.append(e)
			e.position = d[1]
			add_child(e)
			e.aparecer(d[1], d[2], d[5])
			sonidos.tocar("espiritu", clampf(1.3 - 0.15 * e.talla, 0.6, 1.3), -6.0 + e.talla)
		"espadazo":
			if d[0] < dummies.size() and dummies[d[0]] is Espiritu:
				(dummies[d[0]] as Espiritu).espadazo()
		"frasco":  # id, qué poción, qué tan buena, dónde, velocidad, de quién
			var f := Frasco.crear_frasco(d[1], d[2])
			f.position = d[3]
			f.tirador = d[5]
			f.linear_velocity = d[4]
			add_child(f)
			registrar(f, d[0])
			if magos.has(d[5]):
				f.add_collision_exception_with(magos[d[5]])
				magos[d[5]].pose = 1.3
			sonidos.tocar("lanzar", 1.5, -10.0)
		"rompe":
			Frasco.mojar(d[0], d[1], d[2], d[3])
		"sin_muertos":
			if magos.has(d[0]):
				magos[d[0]].decir("No hay muertos cerca del cursor", Poderes.COLORES[Poderes.NECROMANCIA].lightened(0.3), 1)
		"chispazo":
			efectos.brote(d[1], d[0], 12, 6.0, 0.5, 0.4)
			sonidos.tocar("fuego", 1.5, -8.0)
		"junta":  # a quién, cuánto lleva juntado
			if magos.has(d[0]):
				magos[d[0]].junta = d[1]
				efectos.brote(Poderes.VIDA, magos[d[0]].global_position + Vector3.UP * 0.6, 16, 3.0, 0.6, 0.7)
		"bicho_levanta":
			if d[0] < dummies.size():
				(dummies[d[0]] as Enemigo).levantar(d[1], d[2])
		"porrazo":
			efectos.onda(d[0] + Vector3.UP * 0.05, Color(0.7, 0.6, 0.5), 2.6, 0.35, 0.5)
			efectos.humo(d[0] + Vector3.UP * 0.3, 8, 0.8, Color(0.45, 0.42, 0.4))
			efectos.sacudir(0.25)
			sonidos.tocar("golpe", 0.5, 0.0)
		"dardo":  # número, dónde, para dónde, de quién (0: de un bicho)
			var dardo := Dardo.new()
			dardo.numero = d[0]
			dardo.direccion = d[2]
			dardo.quien = d[3]
			add_child(dardo)
			dardo.global_position = d[1]
			sonidos.tocar("lanzar", 1.5, -8.0)
		"rebota":  # cuál, dónde, para dónde, de quién
			for n: Dardo in Puesto.todos("dardo"):
				if n.numero == d[0]:
					n.rebotar(d[1], d[2], d[3])
		"pared":  # cuál, cuánto la gasta
			for m: Muro in Puesto.todos("muro"):
				if m.numero == d[0]:
					m.gastar(d[1])
					sonidos.tocar("hielo", 0.7, -4.0)
		"ronda":
			oleadas.empezar_ronda(d[0])
		"quedan":
			oleadas.quedan = d[0]
		"se_termina":
			oleadas.terminar(d[0])
		"cura", "revive", "da_tiempo":  # a quién, cuánto
			var m: Mago = magos.get(d[0])
			if m == null:
				return
			var poder := Poderes.TIEMPO if que == "da_tiempo" else Poderes.VIDA
			var ahi := m.global_position * Vector3(1, 0, 1)
			efectos.brote(poder, ahi + Vector3.UP, 30, 4.0, 0.7, 0.8)
			efectos.onda(ahi + Vector3.UP * 0.05, Poderes.COLORES[poder], 2.0, 0.5, 0.6)
			if que == "cura":
				m.curar(d[1])
			elif que == "revive":
				m.revivir(d[1])
			else:
				m.dar_tiempo(d[1])
		"sin_cuerpo":
			if magos.has(d[0]):
				magos[d[0]].decir("No quedó cuerpo: llevalo al altar", Poderes.COLORES[Poderes.VIDA], 2)
		"lleva":  # a quién, quién (0: se le cayó)
			if magos.has(d[0]):
				magos[d[0]].portador = d[1]
				if magos.has(d[1]):
					magos[d[1]].decir("Llevás a %s: al altar" % magos[d[0]].nombre, Poderes.COLORES[Poderes.VIDA], 2)
					sonidos.tocar("vida", 1.3, -6.0)
		"altar":
			if magos.has(d[0]):
				efectos.brote(Poderes.VIDA, ALTAR + Vector3.UP, 70, 8.0, 1.0, 1.2)
				efectos.onda(ALTAR + Vector3.UP * 0.1, Poderes.COLORES[Poderes.VIDA], 5.0, 0.8, 1.0)
				sonidos.tocar("vida", 0.7, 0.0)
				magos[d[0]].revivir(Mago.VIDA_MAX * 0.5, ALTAR + Vector3(0, 0.1, 1.6))
		"zona_lenta":
			efectos.onda(d[0] + Vector3.UP * 0.05, Poderes.COLORES[Poderes.TIEMPO], d[1], 0.6, 0.8)
			efectos.brote(Poderes.TIEMPO, d[0] + Vector3.UP * 0.5, 40, 7.0, 0.7, 0.9)
		"rayo":
			efectos.rayo(d[0], d[1], Poderes.COLORES[Poderes.RAYO], 0.06)
		"rocas":  # cada una: id, lado, masa, vida, forma, lugar, velocidad
			for r: Array in d[0]:
				var o := Objeto.roca(r[1], Color(0.62, 0.55, 0.5), r[2], r[3], r[4])
				add_child(o)
				o.global_position = r[5]
				registrar(o, r[0])
				o.linear_velocity = r[6]
		"quitar":
			if cosas.has(d[0]):
				cosas[d[0]].queue_free()
		"numero":
			hud.numero(d[0], d[1])
		"dummy_muere":
			dummies[d[0]].morir(d[1], d[2], d[3], d[4])
			_anotar_resto(dummies[d[0]], d[3])
			if Red.manda() and dummies[d[0]] is Enemigo and dummies[d[0]].bando == 0:
				var deja := Items.de_bicho((dummies[d[0]] as Enemigo).tipo)
				if not deja.is_empty():
					var ahi := dummies[d[0]].global_position * Vector3(1, 0, 1)
					_cae(deja, ahi + Vector3.UP, ahi + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))
		"dummy_vuelve":
			dummies[d[0]].volver()
		"dummy_pierde":
			dummies[d[0]].perder(d[1], d[2], d[3])
		"golpea":  # a quién, daño, impulso, de quién, cuánto lo prende, elemento, fuerza, descarga, ciega, clava
			if magos.has(d[0]):
				magos[d[0]].recibir(d[1], d[2], d[3], d[4], d[5], d[6], d[7], d[8], d[9])
		"nada", "agarra", "suelta":
			var m: Mago = magos.get(d[0])
			if m == null:
				return
			if que == "nada":
				m.decir("No hay nada que agarrar", Color.GRAY)
				m.sonar("puf", 1.3, -8.0)
			elif que == "agarra":
				m.sosteniendo = d[1]
				m.sonar("viento", 0.7, -8.0)
				for id: int in d[1]:
					var n := cosa(id)
					if n is Mago:
						(n as Mago).llevado_por(m.quien)
					if n != null:
						efectos.brote(Poderes.TELEQUINESIS, n.global_position + Vector3.UP * 0.5, 14, 3.0, 0.5, 0.5)
			else:
				m.sosteniendo = PackedInt32Array()
				for otro: int in d[1]:
					if magos.has(otro):
						magos[otro].soltado(d[2], m.quien, d[3])
				m.sacudir(0.2)
				m.sonar("lanzar", 0.8, -4.0)


# --- Entrada y cámara --------------------------------------------------------

## Punto del piso donde apunta el mouse.
func cursor() -> Vector3:
	if cursor_forzado != null:
		return cursor_forzado
	var m := get_viewport().get_mouse_position()
	var punto: Variant = Plane(Vector3.UP, 0.0).intersects_ray(camara.project_ray_origin(m), camara.project_ray_normal(m))
	if punto == null:
		return mago.global_position + Vector3.FORWARD
	var l := LADO / 2.0 - 0.8
	return Vector3(clampf(punto.x, -l, l), 0.0, clampf(punto.z, -l, l))


func agarre_apretado() -> bool:
	return cursor_forzado != null or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


## Con el menú abierto no llegan las teclas: al cerrarlo se suelta lo que ya no está apretado.
func soltar_lo_que_no_aprieta() -> void:
	for i in Mago.gemas.size():
		if Mago.gemas[i] != -1 and not Input.is_physical_key_pressed(Poderes.TECLAS[i]):
			mago.soltar_poder(Mago.gemas[i])


func _unhandled_input(evento: InputEvent) -> void:
	if pausa.visible:
		return
	if taller.visible and evento is InputEventKey and not evento.echo and evento.physical_keycode == KEY_SPACE:
		taller.tecla(evento.pressed)
		return
	if evento is InputEventKey and not evento.pressed and frasco_en_mano != "" and evento.physical_keycode == KEY_1 + Items.POCIONES.find(frasco_en_mano):
		_soltar_frasco()
		return
	if evento is InputEventKey and not evento.echo:
		var lugar := Poderes.TECLAS.find(evento.physical_keycode)
		if lugar != -1:
			if lugar < Mago.gemas.size() and Mago.gemas[lugar] != -1:
				if evento.pressed:
					mago.apretar_poder(Mago.gemas[lugar])
				else:
					mago.soltar_poder(Mago.gemas[lugar])
		elif not evento.pressed:
			return
		elif evento.physical_keycode == KEY_ENTER:
			oleadas.alternar()
		elif evento.physical_keycode == KEY_I:
			mochila.visible = not mochila.visible
			inventario.hide()
		elif evento.physical_keycode >= KEY_1 and evento.physical_keycode < KEY_1 + Items.POCIONES.size():
			frasco_en_mano = Items.POCIONES[evento.physical_keycode - KEY_1]
			_desde_frasco = 0.0
		elif evento.physical_keycode == KEY_TAB:
			inventario.visible = not inventario.visible
			mochila.hide()
		elif evento.physical_keycode == KEY_H:
			hud.ayuda = not hud.ayuda
		elif evento.physical_keycode == KEY_L:
			Mochila.sin_tope = not Mochila.sin_tope
			mago.ajustar()
			hud.decir("Maná infinito, para probar" if Mochila.sin_tope else "Maná según tu equipo: %d" % Mochila.mana(), Color.WHITE)
		elif evento.physical_keycode == KEY_C:  # cómo se ve el ritmo; con Shift, para atrás
			Opciones.circulo = _otro("Piso", Circulo.ESTILOS, Opciones.circulo, evento)
			mago.circulo.visible = true
			Opciones.guardar()
		elif evento.physical_keycode == KEY_V:  # cómo se oye
			Opciones.oido = _otro("Oído", Sonidos.SENIALES, Opciones.oido, evento)
			Opciones.guardar()
		elif evento.physical_keycode == KEY_B:  # qué hace el mago
			Opciones.gesto = _otro("Cuerpo", MagoCuerpo.GESTOS, Opciones.gesto, evento)
			Opciones.guardar()
		elif evento.physical_keycode == KEY_T:  # probar a tocar de oído
			mago.circulo.visible = not mago.circulo.visible
			hud.decir("Círculo en el piso" if mago.circulo.visible else "Sin círculo: de oído", Color.WHITE)
	elif evento is InputEventMouseButton and evento.pressed:
		if apunta_frasco() and evento.button_index == MOUSE_BUTTON_RIGHT:  # se arrepintió
			frasco_en_mano = ""
			return
		if not mago.conjuro.activo() and evento.button_index == MOUSE_BUTTON_LEFT and hud.clic(evento.position):
			return
		if evento.button_index == MOUSE_BUTTON_LEFT:
			if not mago.conjuro.activo() and mago.sosteniendo.is_empty() and _usable_en(cursor()) != null:
				_voy_a = _usable_en(cursor())
			else:
				mago.apretar_lanzar()
		elif evento.button_index == MOUSE_BUTTON_RIGHT:
			_marca = 0.0
			_voy_a = _usable_en(cursor()) if not mago.conjuro.activo() else null
			_derecho = _voy_a == null


## El que sigue de una lista de formas, o el de antes con Shift. Lo dice en pantalla.
func _otro(que: String, lista: Array, va: int, evento: InputEventKey) -> int:
	va = posmod(va + (-1 if evento.shift_pressed else 1), lista.size())
	hud.callar()
	hud.decir("%s %d de %d · %s: %s" % [que, va + 1, lista.size(), lista[va][0], lista[va][1]], Color.WHITE)
	return va


## Un toque la toma; manteniendo se apunta, y al soltar vuela.
func _soltar_frasco() -> void:
	var g := Mochila.pocion(frasco_en_mano)
	if apunta_frasco():
		mago.tirar_frasco(g, cursor())
	else:
		mago.tomar(g)
	frasco_en_mano = ""


func apunta_frasco() -> bool:
	return frasco_en_mano != "" and _desde_frasco > 0.2 and not mago.muerto and not Mochila.pocion(frasco_en_mano).is_empty()


func _process(delta: float) -> void:
	_desde_frasco += delta
	if pausa.visible:
		frasco_en_mano = ""
	_marca -= delta
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_derecho = false
	var antes := mirado
	mirado = _usable_en(cursor())
	if is_instance_valid(antes) and antes != mirado:
		antes.marcado = 0.0
	if mirado != null:
		mirado.marcado = 1.0
	_juntar_baston()
	if _voy_a != null:
		_ir_a_usar()
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not mago.muerto and not pausa.visible and _derecho:
		mago.destino = cursor()
		if _marca <= 0.0:
			_marca = 0.3
			efectos.onda(mago.destino + Vector3.UP * 0.06, Color(0.4, 0.9, 0.5), 0.5, 0.3, 0.12)
	# La cámara se corre hacia donde apuntás, para ver dónde cae lo que tirás.
	var sigo := mago
	if mago.espera_vida:  # caído, miro a otro
		for m: Mago in magos.values():
			if not m.muerto:
				sigo = m
	var foco := sigo.global_position.lerp(cursor(), 0.25) * Vector3(1, 0, 1) + Vector3(0, 0, 0.8)
	# y se acerca con cada cadena, hasta que el mago es demasiado grande para la pantalla.
	_zoom = lerpf(_zoom, [1.0, 0.95, 0.91, 0.87, 0.93, 1.08][mini(mago.conjuro.cadena.size(), 5)], minf(1.0, 2.5 * delta))
	# Cuando alguien se desata, el mundo se oscurece.
	var oscuro := 0.0
	for m: Mago in magos.values():
		oscuro = maxf(oscuro, m.ascenso.desatado * 0.35 + m.ascenso.ascendido * 0.25)
		if m.ascenso.ascendido > 0.5:
			efectos.temblar(0.3 if m.es_mio else 0.18)
	_penumbra = lerpf(_penumbra, oscuro, minf(1.0, 4.0 * delta))
	_ambiental.ambient_light_energy = 0.55 * (1.0 - _penumbra * 0.75)
	_sol.light_energy = 0.9 * (1.0 - _penumbra)
	camara.position = camara.position.lerp(foco + CAMARA * _zoom, minf(1.0, 4.0 * delta))


func _ambiente() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.05, 0.09)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.52, 0.75)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.glow_enabled = true
	e.glow_intensity = 0.7
	e.glow_bloom = 0.05
	_ambiental = e
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, 35, 0)
	sol.light_color = Color(1, 0.93, 0.82)
	sol.light_energy = 0.9
	sol.shadow_enabled = true
	_sol = sol
	add_child(sol)


func _nivel() -> void:
	_lugares_de_uso()
	_altar()
	# Piso damero, para que se lea el movimiento.
	var img := Image.create(2, 2, false, Image.FORMAT_RGB8)
	for x in 2:
		for y in 2:
			img.set_pixel(x, y, Color(0.27, 0.29, 0.33) if (x + y) % 2 == 0 else Color(0.23, 0.25, 0.29))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.25
	mat.roughness = 1.0
	_bloque(Vector3(0, -0.5, 0), Vector3(LADO, 1, LADO), mat)
	var muro := Efectos.mate(Color(0.3, 0.27, 0.36))
	for s: float in [-1.0, 1.0]:
		_bloque(Vector3(s * LADO / 2, 0.15, 0), Vector3(0.8, 0.3, LADO), muro)
		_bloque(Vector3(0, 0.15, s * LADO / 2), Vector3(LADO, 0.3, 0.8), muro)
		_tope(Vector3(s * (LADO / 2 - 0.4), 0, 0), Vector3(-s, 0, 0))
		_tope(Vector3(0, 0, s * (LADO / 2 - 0.4)), Vector3(0, 0, -s))
		for z: float in [-9.0, 10.0]:
			_bloque(Vector3(s * 10.0, 1.2, z), Vector3(1.4, 2.4, 1.4), muro)


## Dos escalones y cuatro velas. No estorba: se camina por encima.
func _altar() -> void:
	var piedra := Efectos.mate(Color(0.42, 0.42, 0.48), "piedra")
	for i in 2:
		var m := MeshInstance3D.new()
		m.mesh = Efectos.cono(2.0 - 0.6 * i, 1.9 - 0.6 * i, 0.12)
		m.material_override = piedra
		m.position = ALTAR + Vector3.UP * (0.05 + 0.1 * i)
		add_child(m)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var vela := MeshInstance3D.new()
		vela.mesh = Efectos.cono(0.12, 0.09, 0.7)
		vela.material_override = Efectos.mate(Color(0.85, 0.82, 0.7))
		vela.position = ALTAR + Vector3(cos(a) * 1.75, 0.4, sin(a) * 1.75)
		add_child(vela)
		var llama := Efectos.estela(Poderes.VIDA, 0.12, 5)
		llama.position.y = 0.45
		vela.add_child(llama)
	var luz := OmniLight3D.new()
	luz.light_color = Poderes.COLORES[Poderes.VIDA]
	luz.light_energy = 0.8
	luz.omni_range = 4.0
	luz.position = ALTAR + Vector3.UP * 1.5
	add_child(luz)


## Pared invisible hasta arriba: nada sale volando de la arena.
func _tope(donde: Vector3, normal: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var plano := WorldBoundaryShape3D.new()
	plano.plane = Plane(normal, 0.0)
	c.shape = plano
	b.add_child(c)
	b.position = donde
	add_child(b)


func _bloque(donde: Vector3, tamano: Vector3, mat: Material) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = tamano
	c.shape = f
	b.add_child(c)
	var m := MeshInstance3D.new()
	m.mesh = Efectos.caja(tamano)
	m.material_override = mat
	b.add_child(m)
	b.position = donde
	add_child(b)
