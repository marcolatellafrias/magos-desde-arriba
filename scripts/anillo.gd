class_name Anillo
extends Node3D
## Fuego, manteniendo: bolas que giran alrededor del mago mientras la cadena siga viva. No hay que
## avisarle nada a nadie: sale de la cadena, que ya la tienen todas las máquinas.
## Cada eslabón acertado las acelera, y cada fuego suma una. Al lanzar salen disparadas.

const RADIO := 3.1  # afuera del círculo del ritmo
const CADA := 0.4  # segundos entre golpes al mismo

var mago: Mago
var _cadena: Array = []
var _golpe: Golpe
var _bolas: Array[Node3D] = []
var _radio := 0.5
var _giro := 0.0
var _rapidez := 2.0
var _pegado := {}


static func cuantas(cadena: Array) -> int:
	return mini(12, 1 + cadena.count(Poderes.FUEGO))


func seguir(cadena: Array) -> void:
	if cadena == _cadena:
		return
	_cadena = cadena.duplicate()
	var n := cadena.size()
	_golpe = Golpe.con(_cadena, minf(7.0, 0.8 + 0.3 * n))
	for b in _bolas:
		b.queue_free()
	_bolas.clear()
	var lado := 0.2 + minf(0.16, 0.015 * n) + 0.04 * mini(5, _golpe.mod(Poderes.PIEDRA))
	var otros := Poderes.ATAQUES.filter(func(p: int) -> bool: return _golpe.mod(p) > 0)
	for i in cuantas(cadena):
		var b := Efectos.nucleo(Poderes.FUEGO, lado)
		b.add_child(Efectos.estela(Poderes.FUEGO, lado * 1.3, 14))
		if not otros.is_empty():
			b.add_child(Efectos.nucleo(otros[i % otros.size()], lado * 0.6))
		add_child(b)
		_bolas.append(b)
	if n > 1:
		mago.sonar("fuego", 0.8 + 0.05 * n, -6.0)
	_poner()


func _poner() -> void:
	for i in _bolas.size():
		var a := _giro + TAU * i / _bolas.size()
		_bolas[i].position = Vector3(cos(a) * _radio, 1.0, sin(a) * _radio)


func _physics_process(delta: float) -> void:
	if _golpe == null:
		return
	global_basis = Basis()
	var n := _cadena.size()
	_rapidez = lerpf(_rapidez, minf(11.0, 2.2 + 0.45 * n + 0.8 * _golpe.mod(Poderes.VIENTO)), minf(1.0, 3.0 * delta))
	_giro += _rapidez * delta
	_radio = lerpf(_radio, minf(5.2, RADIO + 0.35 * _golpe.mod(Poderes.TELEQUINESIS)), minf(1.0, 7.0 * delta))
	_poner()
	if not Red.manda():
		return
	var ahora := Time.get_ticks_msec() / 1000.0
	var h := Juego.actual.hechizos
	for otro in h.moviles(mago.quien):
		if ahora < _pegado.get(otro.get_instance_id(), 0.0):
			continue
		for b in _bolas:
			var v := (otro.global_position - b.global_position) * Vector3(1, 0, 1)
			if v.length() > 0.85:
				continue
			_pegado[otro.get_instance_id()] = ahora + CADA
			var afuera := ((otro.global_position - mago.global_position) * Vector3(1, 0, 1)).normalized()
			Red.mundo("chispazo", [b.global_position, Poderes.FUEGO])
			h.tocar(otro, _golpe, (9.0 + 2.2 * n) * (1.0 + 0.3 * _golpe.mod(Poderes.PIEDRA)), afuera * (4.0 + 0.6 * n) + Vector3.UP * 2.0, mago.quien, afuera * 0.5)
			h._saltar(otro.global_position + Vector3.UP, otro, _golpe, mago.quien)
			break
