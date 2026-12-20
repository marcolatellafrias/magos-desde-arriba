class_name Oleadas
extends Node
## Las rondas de bichos. Enter las empieza y las corta. Mientras hay rondas, el que muere queda
## caído hasta que lo revivan o termine la ronda; si caen todos, se terminó.
## Decide el que manda; `empezar_ronda`, `terminar` y `quedan` pasan en todas las máquinas.

const CALMA := 5.0  # entre ronda y ronda
const A_LA_VEZ := 12
const PRECIOS := [1, 2, 5]  # duende, brujo, ogro

var activa := false
var ronda := 0
var quedan := 0
var calma := 0.0
var _cola: Array[int] = []
var _proximo := 0.0


func alternar() -> void:
	if not Red.manda():
		Red.contar("rondas", [Juego.actual.mago.conjuro.foto()])
	elif activa:
		Red.mundo("se_termina", ["Se cortó en la ronda %d" % ronda])
	else:
		Red.mundo("ronda", [1])


func empezar_ronda(n: int) -> void:
	var j := Juego.actual
	if not activa:
		activa = true
		for d in j.dummies:
			d.esconder()
		if not Red.activa:
			j.traer_aprendiz()
	ronda = n
	quedan = 0
	calma = CALMA
	_cola.clear()
	j.sonidos.tocar("perfecto", 0.5, 0.0)
	_levantar_caidos(0.5)


func terminar(_motivo: String) -> void:
	var j := Juego.actual
	activa = false
	_cola.clear()
	for d in j.dummies:
		if d is Enemigo:
			d.esconder()
		else:
			d.vida = d.vida_max
			d.volver()
	for q: StringName in [&"dardo"]:
		for n in Puesto.todos(q):
			n.queue_free()
	_levantar_caidos(1.0)
	j.despedir_aprendiz()


## Cada máquina levanta a los suyos.
func _levantar_caidos(con: float) -> void:
	if Experimentos.puesto == Experimentos.REVIVIR:  # ahí se revive en un altar
		return
	for m: Mago in Juego.actual.magos.values():
		if m.es_mio and m.espera_vida:
			m.revivir(m.vida_max * con)


## De un desintegrado sólo queda el alma: hay que pasar a juntarla y llevarla al altar.
func _al_altar() -> void:
	var magos := Juego.actual.magos
	for m: Mago in magos.values():
		if not m.espera_vida or m.nivel != Muertes.DESINTEGRADO:
			continue
		var lleva := m.magos_portador()
		if lleva != null and not lleva.muerto:
			if (lleva.global_position - Juego.ALTAR).length() < 2.3:
				Red.mundo("altar", [m.quien])
			continue
		if m.portador != 0:
			Red.mundo("lleva", [m.quien, 0])
		for otro: Mago in magos.values():
			if not otro.muerto and (otro.global_position - m.global_position).length() < 1.4:
				Red.mundo("lleva", [m.quien, otro.quien])
				break


func _armar() -> void:
	var magos := Juego.actual.magos.size()
	var plata := int((3 + 3 * ronda) * (0.6 + 0.4 * magos))
	while plata > 0:
		var cual := Enemigo.DUENDE
		if ronda >= 3 and plata >= PRECIOS[Enemigo.OGRO] and randf() < 0.3:
			cual = Enemigo.OGRO
		elif ronda >= 2 and plata >= PRECIOS[Enemigo.BRUJO] and randf() < 0.4:
			cual = Enemigo.BRUJO
		plata -= PRECIOS[cual]
		_cola.append(cual)
	_proximo = 0.0


func _physics_process(delta: float) -> void:
	if not activa or not Red.manda():
		return
	var j := Juego.actual
	if Experimentos.puesto != Experimentos.REVIVIR:
		_al_altar()
	if j.magos.values().all(func(m: Mago) -> bool: return m.espera_vida):
		Red.mundo("se_termina", ["Cayeron todos en la ronda %d" % ronda])
		return
	if calma > 0.0:
		calma -= delta
		if calma > 0.0:
			return
		_armar()
	var vivos := 0
	for d in j.dummies:
		vivos += int(d is Enemigo and not d.muerto and d.bando == 0)
	_proximo -= delta
	if not _cola.is_empty() and _proximo <= 0.0 and vivos < A_LA_VEZ:
		_proximo = 0.5
		_sacar(_cola.pop_back())
		vivos += 1
	if quedan != vivos + _cola.size():
		Red.mundo("quedan", [vivos + _cola.size()])
	if vivos == 0 and _cola.is_empty():
		Red.mundo("ronda", [ronda + 1])


## En un borde, lejos de los magos.
func _sacar(cual: int) -> void:
	var j := Juego.actual
	var l := 15.2
	var lugar := Vector3.ZERO
	for intento in 12:
		var a := randf_range(-l, l)
		lugar = [Vector3(a, 0.1, -l), Vector3(a, 0.1, l), Vector3(-l, 0.1, a), Vector3(l, 0.1, a)].pick_random()
		if j.magos.values().all(func(m: Mago) -> bool: return m.global_position.distance_to(lugar) > 9.0):
			break
	var donde := j.dummies.size()
	for d in j.dummies:
		if d is Enemigo and d.muerto and (d as Enemigo).tipo == cual:
			donde = d.indice
			break
	Red.mundo("bicho", [donde, cual, lugar])
