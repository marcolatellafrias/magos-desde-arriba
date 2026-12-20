class_name AltarCamino
extends RuinaVida
## Elegís por dónde va la llama. En cada punta se van encendiendo, de a una, las líneas que quedan: se
## aprieta en la que querés, y se mantiene hasta llegar; si soltás antes, vuelve para atrás. Hay que quemarlas
## todas sin repetir. Si te encerrás, la figura empieza de nuevo. Son tres, y hay que hacerlas antes de que se acabe la sangre.

const RAPIDEZ := 6.5
const PAUSA := 1.1

var _puntas := PackedVector2Array()
var _aristas: Array[Vector2i] = []
var _quemadas := {}
var _nodo := 0
var _corre := -1  # por cuál línea va
var _hacia := 0
var _va := 0.0  # metros
var _firme := false  # alguien la está sosteniendo
var _reloj := 0.0  # de cuál se enciende
var _pausa := 0.0
var _tecla := -1  # la que apreté yo
var _mats: Array[ShaderMaterial] = []
var _marcas: Array[StandardMaterial3D] = []


func _componer() -> void:
	_puntas.clear()
	_aristas.clear()
	_quemadas.clear()
	_nodo = 0
	_corre = -1
	_va = 0.0
	_firme = false
	_reloj = 0.0
	_pausa = 0.0
	match ronda:
		0:  # un triángulo con otro adentro
			for k in 3:
				_puntas.append(esquina(k, 3, GRANDE))
			for k in 3:
				_puntas.append((_puntas[k] + _puntas[(k + 1) % 3]) / 2.0)
			for k in 3:
				_aristas.append(Vector2i(k, 3 + k))
				_aristas.append(Vector2i(3 + k, (k + 1) % 3))
				_aristas.append(Vector2i(3 + k, 3 + (k + 1) % 3))
		1:  # la estrella de cinco, cerrada
			for k in 5:
				_puntas.append(esquina(k, 5, GRANDE))
			for k in 5:
				_aristas.append(Vector2i(k, (k + 1) % 5))
				_aristas.append(Vector2i(k, (k + 2) % 5))
		_:  # la de seis, cerrada
			for k in 6:
				_puntas.append(esquina(k, 6, GRANDE))
			for k in 6:
				_aristas.append(Vector2i(k, (k + 1) % 6))
				_aristas.append(Vector2i(k, (k + 2) % 6))
	if ronda == 0:
		_plazo = 52.0 * (1.0 + 0.2 * ofrendas)
		_queda = _plazo


func avance() -> float:
	return minf(1.0, (ronda + (_quemadas.size() / float(_aristas.size()) if _pausa <= 0.0 else 0.0)) / RONDAS)


## Las líneas que quedan desde donde está, en el orden en que se encienden.
func _opciones() -> Array[int]:
	var res: Array[int] = []
	for k in _aristas.size():
		if not _quemadas.has(k) and (_aristas[k].x == _nodo or _aristas[k].y == _nodo):
			res.append(k)
	res.sort_custom(func(a: int, b: int) -> bool: return _rumbo(a) < _rumbo(b))
	return res


func _otra(arista: int, punta: int) -> int:
	return _aristas[arista].y if _aristas[arista].x == punta else _aristas[arista].x


func _rumbo(arista: int) -> float:
	return (_puntas[_otra(arista, _nodo)] - _puntas[_nodo]).angle()


func _senalada() -> int:
	var o := _opciones()
	return -1 if o.is_empty() else o[int(_reloj / (0.62 - 0.07 * ronda)) % o.size()]


func _largo(arista: int) -> float:
	return _puntas[_aristas[arista].x].distance_to(_puntas[_aristas[arista].y])


# --- Jugar -------------------------------------------------------------------------

func tocar(m: Mago, poder: int) -> bool:
	if m.conjuro.activo() or not adentro(m) or m.bot:
		return false
	if estado == ESPERA:
		if not puede():
			return false
		_pedir(m, ["empieza"])
		return true
	if estado != SUENA:
		return false
	if _pausa <= 0.0:
		_tecla = poder
		_pedir(m, ["corre", _corre if _corre != -1 else _senalada()])
	return true


func soltar(m: Mago, poder: int) -> bool:
	if _tecla != poder:
		return false
	_tecla = -1
	if estado == SUENA:
		_pedir(m, ["afloja"])
	return true


func decidir(quien: int, d: Array) -> void:
	match d[0]:
		"corre":
			if estado == SUENA and _pausa <= 0.0 and (d[1] == _corre or (_corre == -1 and d[1] in _opciones())):
				contar(["corre", d[1]])
		"afloja":
			if estado == SUENA and _corre != -1:
				contar(["afloja"])
		_:
			super(quien, d)


func _sonar(delta: float) -> void:
	tiempo += delta
	if _pausa > 0.0:
		_pausa -= delta
		if _pausa <= 0.0:
			_componer()
			_vestir()
		return
	if _corre == -1:
		_reloj += delta
	else:
		_va += RAPIDEZ * delta * (1.0 if _firme else -1.4)
		if _va <= 0.0 and not _firme:  # volvió
			_corre = -1
			_reloj = 0.0
		elif _va >= _largo(_corre):
			_va = _largo(_corre)
			if Red.manda():
				contar(["llega", _corre])
				if _quemadas.size() == _aristas.size():
					var ultima := ronda + 1 >= RONDAS
					contar(["ronda"])
					if ultima:
						_abrir()
						return
				elif _opciones().is_empty():
					contar(["encierra"])
	_gastar(delta)


func suceder(d: Array) -> void:
	var j := Juego.actual
	match d[0]:
		"corre":
			if _corre == -1:
				_corre = d[1]
				_hacia = _otra(d[1], _nodo)
				_va = 0.0
				j.sonidos.tocar("nota", 0.75, -8.0)
			_firme = true
			return
		"afloja":
			_firme = false
			return
		"llega":
			_quemadas[d[1]] = true
			_nodo = _otra(d[1], _nodo)
			_corre = -1
			_firme = false
			_reloj = 0.0
			var p := _puntas[_nodo]
			j.efectos.chispas(to_global(Vector3(p.x, 0.3, p.y)), Color(1, 0.4, 0.15), 8, 3.0, 0.08, Vector3.UP)
			j.sonidos.tocar("nota", [1.0, 1.2, 1.335, 1.5, 1.8, 2.0][_quemadas.size() % 6], -4.0)
			return
		"encierra":
			_quemadas.clear()
			_nodo = 0
			j.sonidos.tocar("puf", 0.6, 0.0)
			j.efectos.sacudir(0.2)
			return
		"ronda":
			ronda += 1
			_pausa = PAUSA
			j.sonidos.tocar("perfecto", 0.6, -4.0)
			j.efectos.sacudir(0.2)
			return
	super(d)


# --- Cómo se ve ------------------------------------------------------------------

func _vestir() -> void:
	super()
	_mats.clear()
	_marcas.clear()
	for a in _aristas:
		_mats.append(_tinta(PackedVector2Array([_puntas[a.x], _puntas[a.y]]), 0.3))
	for p in _puntas:
		_marcas.append(_punto(p, 0.32))


func _mostrar(delta: float) -> void:
	super(delta)
	var vivo := estado in [ESPERA, SUENA] and puede()
	var en := _puntas[_nodo]
	if _corre != -1:
		en = en.lerp(_puntas[_hacia], _va / _largo(_corre))
	var cual := _senalada() if vivo and _corre == -1 and _pausa <= 0.0 else -1
	for k in _aristas.size():
		_mats[k].set_shader_parameter("hueco", Color(1.0, 0.62, 0.25) if k == cual else TIZA)
		var va := 0.0
		if estado != SELLADA:
			if _quemadas.has(k):
				va = 1.0
			elif k == _corre:
				va = _va / _largo(k)
				_mats[k].set_shader_parameter("al_reves", _aristas[k].x != _nodo)
		_mats[k].set_shader_parameter("va", va)
	for k in _puntas.size():
		_marcas[k].albedo_color = CERA.darkened(0.25) if k != _nodo else Color(1, 0.75, 0.4)
	_llama.position = Vector3(en.x, 0.14, en.y)
	_llama.prender(vivo)
	_llama.scale = Vector3.ONE * (1.5 if _firme else 1.0)
