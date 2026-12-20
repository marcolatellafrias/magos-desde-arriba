class_name AltarPoligonos
extends RuinaVida
## La llama sale del triángulo del medio, pasa al cuadrado y después al pentágono; y otra vez, más
## rápido. Cada vuelta dura lo mismo, así que con más lados el ritmo cambia. Cada lado se mantiene
## apretado, y en la punta se suelta y se vuelve a apretar. Con una tecla alcanza.

const FIGURAS := [[3, 2.1], [4, 3.6], [5, 5.2]]  # lados, radio
const VUELTA := [4.4, 3.5]  # cuánto dura cada una: la primera pasada y la segunda
const PASA := 0.45  # entre una figura y la otra
const CORTA := 0.8  # qué parte del lado se mantiene

var _agarradas := {}  # nota -> quién la está sosteniendo
var _sostengo := {}  # poder -> la nota que sostiene esa tecla en esta máquina
var _lados: Array[ShaderMaterial] = []
var _puntas: Array[StandardMaterial3D] = []


func _componer() -> void:
	notas.clear()
	var t := 0.0
	for v in VUELTA.size():
		for f in FIGURAS.size():
			var n: int = FIGURAS[f][0]
			var dura: float = VUELTA[v] / n
			for k in n:
				# "h": cuándo se suelta. "s": cuál lado es, de los doce.
				notas.append({"t": t, "h": t + dura * CORTA, "fin": t + dura, "p": CUALQUIERA, "m": clampf(dura * 0.24, 0.13, 0.2), "s": _lado(f, k), "f": f, "k": k})
				t += dura
			t += PASA
	_plazo = (t * 1.12 + 1.5) * (1.0 + 0.2 * ofrendas)
	_queda = _plazo


static func _lado(f: int, k: int) -> int:
	return [0, 3, 7][f] + k


func avance() -> float:
	return _dadas.size() / float(notas.size())


# --- Tocar y sostener --------------------------------------------------------------

## Hasta cuándo hay tiempo para hacer lo que falta en esa nota.
func _limite(i: int) -> float:
	return notas[i].h + notas[i].m * 1.4 if _agarradas.has(i) else notas[i].t + notas[i].m


func _sonar(delta: float) -> void:
	tiempo += delta
	_gastar(delta)
	if estado != SUENA:
		return
	for i in notas.size():
		if _completa(i):
			continue
		if notas[i].t > tiempo:
			break
		if _no_falla():  # te espera
			tiempo = minf(tiempo, _limite(i))
		elif Red.manda() and tiempo > _limite(i) + (0.3 if Red.activa else 0.02):
			_errar(i)
			return


func tocar(m: Mago, poder: int) -> bool:
	if m.conjuro.activo() or not adentro(m) or m.bot:
		return false
	if estado == ESPERA:
		if not puede():
			return false
		_mias[0] = true
		_sostengo[poder] = 0
		_pedir(m, ["empieza"])
		return true
	if estado != SUENA:
		return false
	var i := -1
	var menos := PULSO * 0.5
	for k in notas.size():
		var lejos := absf(tiempo - notas[k].t)
		if lejos < menos and not _completa(k) and not _mias.has(k) and not _agarradas.has(k):
			i = k
			menos = lejos
	if i == -1:
		return true
	if menos > notas[i].m and not _no_falla():
		for k: int in _de:  # la puso otro recién: no es un error
			if _de[k] != m.quien and absf(tiempo - notas[k].t) < 0.35:
				return true
		_pedir(m, ["erra", i])
		return true
	_mias[i] = true
	_sostengo[poder] = i
	_pedir(m, ["agarra", i])
	return true


func soltar(m: Mago, poder: int) -> bool:
	if not _sostengo.has(poder):
		return false
	var i: int = _sostengo[poder]
	_sostengo.erase(poder)
	if estado == SUENA:
		var error := absf(notas[i].h - tiempo)
		if error <= notas[i].m * 1.4 or _no_falla():
			_pedir(m, ["da", i, Conjuro.PERFECTO if error < notas[i].m * 0.6 else Conjuro.BIEN])
		else:
			_pedir(m, ["erra", i])
	return true


func decidir(quien: int, d: Array) -> void:
	match d[0]:
		"empieza":
			if estado == ESPERA and puede():
				super(quien, d)
				contar(["agarra", 0, quien])
		"agarra":
			if estado == SUENA and not _completa(d[1]) and not _agarradas.has(d[1]):
				contar(["agarra", d[1], quien])
		"da":
			if estado == SUENA and not _completa(d[1]):
				contar(["da", d[1], quien, d[2]])
				if _primera() == notas.size():
					_abrir()
		"erra":
			if estado == SUENA and not _completa(d[1]):
				_errar(d[1])
		_:
			super(quien, d)


## Errar cuesta sangre: hay que volver a hacer las últimas tres.
func _errar(_i: int) -> void:
	contar(["atrasa"])


func suceder(d: Array) -> void:
	var j := Juego.actual
	match d[0]:
		"agarra":
			_agarradas[d[1]] = d[2]
			j.sonidos.tocar("nota", 0.75, -9.0)
			return
		"da":
			_agarradas.erase(d[1])
		"nueva":
			_agarradas.clear()
			_sostengo.clear()
		"atrasa":  # vuelve tres atrás, y toma aire
			var hasta := maxi(0, _primera() - 3)
			for i in range(hasta, notas.size()):
				_dadas.erase(i)
				_de.erase(i)
				_mias.erase(i)
			_agarradas.clear()
			_sostengo.clear()
			tiempo = notas[hasta].t - PULSO * 1.0
			j.sonidos.tocar("puf", 0.6, 0.0)
			j.efectos.sacudir(0.25)
			return
	super(d)


# --- Cómo se ve ------------------------------------------------------------------

func _vertice_de(f: int, k: int) -> Vector2:
	return RuinaVida.esquina(k, FIGURAS[f][0], FIGURAS[f][1])


func lugar(i: int) -> Vector3:
	var p := _vertice_de(notas[i].f, notas[i].k + 1)
	return to_global(Vector3(p.x, 0.4, p.y))


func _vestir() -> void:
	super()
	_lados.clear()
	_puntas.clear()
	for f in FIGURAS.size():
		for k: int in FIGURAS[f][0]:
			_lados.append(_tinta(PackedVector2Array([_vertice_de(f, k), _vertice_de(f, k + 1)]), 0.32))
		for k: int in FIGURAS[f][0]:
			_puntas.append(_punto(_vertice_de(f, k), 0.28))


func _mostrar(delta: float) -> void:
	super(delta)
	# Por dónde va: el lado de ahora, o saltando a la figura que sigue.
	var i := 0
	while i < notas.size() - 1 and tiempo >= notas[i + 1].t:
		i += 1
	var n: Dictionary = notas[i]
	var u: float = (tiempo - n.t) / (n.fin - n.t)
	var en := _vertice_de(n.f, n.k).lerp(_vertice_de(n.f, n.k + 1), clampf(u, 0.0, 1.0))
	if u > 1.0 and i < notas.size() - 1:
		en = en.lerp(_vertice_de(notas[i + 1].f, 0), smoothstep(0.0, 1.0, (tiempo - n.fin) / (notas[i + 1].t - n.fin)))
	_llama.position = Vector3(en.x, 0.14, en.y)
	_llama.prender(estado in [ESPERA, SUENA] and puede())
	_llama.scale = Vector3.ONE * (1.5 if not _agarradas.is_empty() else 1.0)
	# Cada lado se juega dos veces: en la segunda pasada la tiza ya está manchada.
	var pasada := 1 if i >= 12 else 0
	for s in 12:
		var k := s + 12 * pasada
		var va := 0.0
		if estado != SELLADA:
			if _completa(k):
				va = 1.0
			elif _agarradas.has(k):
				va = clampf((tiempo - notas[k].t) / (notas[k].fin - notas[k].t), 0.0, 1.0)
		_lados[s].set_shader_parameter("va", va)
		_lados[s].set_shader_parameter("hueco", TIZA.lerp(Color(0.3, 0.06, 0.05), 0.75 * pasada))
		var falta := absf(notas[k].t - tiempo)
		_puntas[s].albedo_color = CERA.darkened(0.25).lerp(Color(1, 0.75, 0.4), clampf(1.0 - falta / 0.35, 0.0, 1.0) if estado in [ESPERA, SUENA] else 0.0)
