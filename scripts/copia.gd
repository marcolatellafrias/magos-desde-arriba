class_name Copia
extends RefCounted
## Dónde está algo que simula otra máquina. Guarda lo último que llegó y lo muestra un pelito
## atrasado, para que entre paquete y paquete se vea parejo.

const ATRASO := 0.09

var _t := PackedFloat64Array()
var _p := PackedVector3Array()
var _q: Array[Quaternion] = []


func poner(p: Vector3, q: Quaternion) -> void:
	var ya := Time.get_ticks_usec() / 1000000.0
	if not _t.is_empty():
		if _p[-1].distance_to(p) > 4.0:  # se teletransportó
			_t.clear()
			_p.clear()
			_q.clear()
		elif ya - _t[-1] > 0.2:  # estaba quieto: que no se deslice desde entonces
			_sumar(ya - 0.034, _p[-1], _q[-1])
	_sumar(ya, p, q)
	while _t.size() > 8:
		_t.remove_at(0)
		_p.remove_at(0)
		_q.remove_at(0)


func _sumar(t: float, p: Vector3, q: Quaternion) -> void:
	_t.append(t)
	_p.append(p)
	_q.append(q)


func vacia() -> bool:
	return _t.is_empty()


func leer() -> Transform3D:
	var t := Time.get_ticks_usec() / 1000000.0 - ATRASO
	for i in range(_t.size() - 1, 0, -1):
		if _t[i - 1] <= t:
			var k := clampf((t - _t[i - 1]) / maxf(0.0001, _t[i] - _t[i - 1]), 0.0, 1.0)
			return Transform3D(Basis(_q[i - 1].slerp(_q[i], k)), _p[i - 1].lerp(_p[i], k))
	return Transform3D(Basis(_q[0]), _p[0])
