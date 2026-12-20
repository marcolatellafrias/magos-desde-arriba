class_name Bolas
extends Node3D
## Bending: cada bola que vas a tirar ya está girando alrededor tuyo, del tamaño y con el viento que
## va a tener. Al lanzar salen de a una, desde donde están, y cada una va adonde apuntás en ese momento.

const ENTRE := 0.22  # entre una y otra
const TODAS := 2.4  # si son muchas, la tanda entera no tarda más que esto

var _listas: Array[Dictionary] = []  # {"nodo", "golpe": Array}, una por golpe de la cadena
var _salen: Array[Dictionary] = []  # {"nodo", "golpe": Golpe, "id"}
var _falta := 0.0
var _entre := ENTRE
var _vuelta := 0.0


func _ready() -> void:
	top_level = true


func _process(delta: float) -> void:
	var mago := get_parent() as Mago
	if mago.muerto or not Experimentos.de_bolas():
		vaciar()
		return
	_poner(mago, Poderes.golpes(mago.conjuro.cadena))
	_falta -= delta
	while not _salen.is_empty() and _falta <= 0.0:
		_falta += _entre
		_disparar(mago, _salen.pop_front())
	_girar(mago, delta)


func vaciar() -> void:
	for b: Dictionary in _listas + _salen:
		b.nodo.queue_free()
	_listas.clear()
	_salen.clear()


## Que haya una por golpe. La que cambió se arma de nuevo, en el mismo lugar.
func _poner(mago: Mago, golpes: Array) -> void:
	while _listas.size() > golpes.size():
		_listas.pop_back().nodo.queue_free()
	for i in golpes.size():
		if i < _listas.size() and _listas[i].golpe == golpes[i]:
			continue
		var donde := mago.mano()
		if i < _listas.size():
			donde = _listas[i].nodo.global_position
			_listas[i].nodo.queue_free()
		else:
			_listas.append({})
		var n := _armar(golpes[i])
		add_child(n)
		n.global_position = donde
		n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.25).from(Vector3.ONE * 1.7).set_ease(Tween.EASE_OUT)
		_listas[i] = {"nodo": n, "golpe": golpes[i].duplicate()}


func _armar(golpe: Array) -> Node3D:
	var forma: int = golpe[0]
	var r := 0.1 + 0.045 * minf(golpe.count(forma), 12.0)
	var n := Efectos.nucleo(forma, r)
	var viento := 0 if forma == Poderes.VIENTO else golpe.count(Poderes.VIENTO)
	if viento > 0:  # envuelta: cuanto más viento, más grande el remolino
		var aire := Efectos.nucleo(Poderes.VIENTO, r * (0.8 + 0.2 * minf(viento, 6.0)))
		(aire.get_child(0) as Node3D).visible = false  # sin su brillo: la bola tiene que seguir viéndose de fuego
		n.add_child(aire)
	return n


func _girar(mago: Mago, delta: float) -> void:
	var todas := _salen + _listas
	var n := todas.size()
	_vuelta += delta * (1.6 + minf(n, 8.0) * 0.25)
	var radio := 1.0 + 0.06 * minf(n, 12.0)
	for i in n:
		var a := _vuelta + TAU * i / n
		var nodo: Node3D = todas[i].nodo
		var lugar := mago.global_position + Vector3(cos(a) * radio, 1.15 + mago.altura + sin(_vuelta * 2.0 + i) * 0.1, sin(a) * radio)
		nodo.global_position = nodo.global_position.lerp(lugar, minf(1.0, 14.0 * delta))


## Se lanzó la cadena: las que estaban listas se ponen en fila.
func soltar(golpes: Array, factor: float, hechizo: int) -> void:
	var mago := get_parent() as Mago
	_poner(mago, golpes)
	if _salen.is_empty():
		_falta = 0.0
	for i in golpes.size():
		_salen.append({"nodo": _listas[i].nodo, "golpe": Golpe.de(golpes[i], factor), "id": hash([hechizo, i])})
	_listas.clear()
	_entre = minf(ENTRE, TODAS / _salen.size())


func _disparar(mago: Mago, b: Dictionary) -> void:
	var g: Golpe = b.golpe
	var desde: Vector3 = b.nodo.global_position
	b.nodo.queue_free()
	var dir := ((mago.mira - mago.global_position) * Vector3(1, 0, 1)).normalized()
	if dir == Vector3.ZERO:
		dir = -mago.global_basis.z
	mago.mirar(dir)
	mago.pose = 1.3
	mago.empujar(-dir * minf(14.0, 0.5 + 0.9 * g.potencia))
	mago.sacudir(0.05 + minf(g.potencia, 12.0) * 0.03)
	mago.sonar("lanzar", clampf(1.35 - g.potencia * 0.06 + 0.06 * g.mod(Poderes.VIENTO), 0.55, 1.7), -8.0 + minf(g.potencia, 6.0))
	Juego.actual.hechizos._soltar_golpe(mago.quien, desde, mago.mira, g, b.id)
