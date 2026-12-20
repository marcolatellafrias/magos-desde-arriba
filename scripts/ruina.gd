class_name Ruina
extends Node3D
## Una ruina que se activa casteando: cada piedra tiene grabado un elemento, y la prende el que lo
## tenga, a tiempo. Las del círculo las prende cualquiera, pero uno solo.
## Lo de afuera (cómo se prende) y lo de adentro (qué te da, ver Arca) no se conocen: cada renglón de
## RECETAS junta uno con otro. Afuera hay dos formas:
##   CIRCULO   una bola de piedra da la vuelta por un surco; donde falta una piedra, es silencio.
##             Hay un surco por vuelta: la bola va por el de afuera y en cada una se corre al siguiente.
##             Puede haber dos filas de piedras a la vez, pegadas, cada una con su bola en el medio
##   MENHIRES  pilares salteados: un aro se cierra alrededor del que toca; algunos no tienen nada
## Lo decide el que manda; cada uno juzga sus toques con lo que ve en su pantalla.

enum { ESPERA, SUENA, SELLADA, ABIERTA }
enum { CIRCULO, MENHIRES }
const PIDEN := [Poderes.FUEGO, Poderes.VIENTO, Poderes.TIEMPO]
const CUALQUIERA := Hoguera.CUALQUIERA
const PULSO := 0.8
const DESCANSO := 4.0  # lo que tarda en armarse de nuevo
const PIEDRAS := 10  # menhires
const PARADOS := 7  # cuántos quedan enteros
const PIEDRA := Pesebre.PIEDRA
const TALLA := 1.35  # todas las piedras miden lo mismo
const APURA := 0.82  # lo que dura cada vuelta, al lado de la anterior
## `nivel` es qué tan bueno es lo de adentro: 0 a 3, o POR_AZAR. De cada anillo: `r` radio, `huecos` lugares,
## `llenos` cuántos tienen piedra, `paso` segundos de un lugar al otro, `vueltas` (POR_NIVEL: una más que
## el nivel), `apura`, `sentido`, `tarde` cuántos lugares del primero espera para salir, y `juntos`
## cuántas piedras suenan a la vez que una del primero. Todos los anillos terminan juntos.
const POR_AZAR := -1
const POR_NIVEL := -1
const RECETAS := [
	{"nombre": "Una vuelta", "donde": Vector3(-9.5, 0, 18), "adentro": Arca.ARCA, "nivel": 1,
		"anillos": [{"r": 6.8, "huecos": 12, "llenos": 8, "paso": 0.55}]},
	{"nombre": "Pilares, con el premio a la vista", "donde": Vector3(9.5, 0, 18), "adentro": Arca.PEDESTAL, "nivel": 2},
	{"nombre": "Una vuelta, chica", "donde": Vector3(-6.2, 0, 3.6), "adentro": Arca.ARCA, "nivel": 0,
		"anillos": [{"r": 3.7, "huecos": 6, "llenos": 4, "paso": 0.85}]},
	{"nombre": "Varias vueltas", "donde": Vector3(-28.5, 0, 18), "adentro": Arca.ARCA, "nivel": POR_AZAR,
		"anillos": [{"r": 6.8, "huecos": 10, "llenos": 5, "paso": 0.62, "vueltas": POR_NIVEL, "apura": APURA}]},
	{"nombre": "Dos filas, al revés", "donde": Vector3(-28.5, 0, -2), "adentro": Arca.ARCA, "nivel": 2,
		"anillos": [{"r": 8.6, "huecos": 12, "llenos": 7, "paso": 0.65}, {"r": 5.5, "huecos": 12, "llenos": 5, "paso": 0.65, "sentido": -1, "juntos": 3}]},
	{"nombre": "Dos filas, 2 vueltas contra 3", "donde": Vector3(-10.5, 0, -29), "adentro": Arca.ARCA, "nivel": 3,
		"anillos": [{"r": 8.6, "huecos": 8, "llenos": 5, "paso": 0.75, "vueltas": 2}, {"r": 5.5, "huecos": 4, "llenos": 2, "paso": 1.0, "vueltas": 3}]},
	{"nombre": "Dos filas, uno sale tarde", "donde": Vector3(10.5, 0, -29), "adentro": Arca.ARCA, "nivel": 2,
		"anillos": [{"r": 8.6, "huecos": 12, "llenos": 7, "paso": 0.65}, {"r": 5.5, "huecos": 6, "llenos": 4, "paso": 0.65, "tarde": 6, "juntos": 3}]},
	{"nombre": "Pilares, con el premio encerrado", "donde": Vector3(28.5, 0, 18), "adentro": Arca.RELICARIO, "nivel": 2},
	{"nombre": "Dos vueltas, y un guardián", "donde": Vector3(28.5, 0, -2), "adentro": Arca.GUARDIAN, "nivel": 3,
		"anillos": [{"r": 6.8, "huecos": 12, "llenos": 6, "paso": 0.6, "vueltas": 2, "apura": APURA}]},
]

var indice := 0
var forma := CIRCULO
var receta := {}
var nivel := 1
var radio := 4.0
var estado := ESPERA
var tiempo := 0.0
var notas: Array[Dictionary] = []  # {"t", "p", "m", "s"}: cuándo, qué elemento, cuánto margen, en qué piedra
var semilla := 1
var _piedras: Array[Dictionary] = []  # {"p", "donde", "talla", "alto"}
var _vacios: Array[Dictionary] = []  # los lugares sin nada: {"donde", "talla"}
var _anillos: Array[Dictionary] = []  # {"r", "desde", "dura": [cada vuelta], "sentido"}
var _total := 1.0  # lo que dura todo
var _dadas := {}  # nota -> con qué calidad
var _de := {}  # nota -> quién la tocó
var _mias := {}  # las que ya toqué desde esta máquina
var _fallas := 0
var _falta := 0.0
var _perdona := false  # si no se puede fallar: vale lo que tenga puesto el que manda
var _guardian := -1  # cuál es, entre los dummies; lo sabe el que manda
var _vencido := false
var _vestido: Node3D  # lo que cambia cada vez
var _pesebres: Array[Pesebre] = []  # uno por piedra
var _aros: Array[MeshInstance3D] = []
var _surcos := []  # [material, anillo, vuelta]
var _bolas: Array[Node3D] = []  # una por anillo
var _arca: Arca


static func de(cual: int) -> Ruina:
	var q := Ruina.new()
	q.indice = cual
	q.receta = RECETAS[cual]
	q.position = q.receta.donde
	q.forma = CIRCULO if q.receta.has("anillos") else MENHIRES
	q.radio = q.receta.anillos[0].r if q.forma == CIRCULO else 6.8
	return q


func _ready() -> void:
	_armar()
	_nueva(indice + 1)


func nombre() -> String:
	var v: int = _anillos[0].dura.size() if _anillos.size() == 1 else 1
	return receta.get("nombre", "") + (": %d" % v if receta.get("nivel") == POR_AZAR else "")


# --- La música ---------------------------------------------------------------

func sin_apuro() -> bool:
	return Experimentos.valor(Experimentos.RUINAS, Experimentos.RITMO) == 2


static func _mezclar(lista: Array, azar: RandomNumberGenerator) -> Array:
	for k in range(lista.size() - 1, 0, -1):
		var q := azar.randi_range(0, k)
		var x: Variant = lista[k]
		lista[k] = lista[q]
		lista[q] = x
	return lista


## La misma semilla da lo mismo en todas las máquinas.
func _componer() -> void:
	notas.clear()
	_piedras.clear()
	_vacios.clear()
	_anillos.clear()
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	nivel = receta.nivel if receta.nivel != POR_AZAR else azar.randi_range(1, 3)
	if forma == MENHIRES:
		_componer_pilares(azar)
	else:
		for k in receta.anillos.size():
			_componer_anillo(k, azar)
		notas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s < b.s if is_equal_approx(a.t, b.t) else a.t < b.t)
	# Algunas son de cualquiera: ni la primera ni las que suenan junto con otra.
	var sueltas := range(_piedras.size()).filter(func(s: int) -> bool: return s != notas[0].s and not notas.any(func(n: Dictionary) -> bool: return n.s == s and _par(notas.find(n)) != -1))
	for s: int in _mezclar(sueltas, azar).slice(0, 2 if _piedras.size() > 5 else 1):
		_piedras[s].p = CUALQUIERA
	for n in notas:
		n.p = _piedras[n.s].p
	# El margen, según cuánto falta para otra con la que se pueda confundir.
	var ancho := PULSO * (0.35 if nivel == 0 else 0.25)
	for i in notas.size():
		var hueco := 9.0
		for k in notas.size():
			var lejos := absf(notas[k].t - notas[i].t)
			if lejos > 0.02 and (_es(k, notas[i].p) or notas[i].p == CUALQUIERA):
				hueco = minf(hueco, lejos)
		notas[i].m = clampf(hueco * 0.35, 0.1, ancho)


func _componer_pilares(azar: RandomNumberGenerator) -> void:
	var lugares := [0] + _mezclar(range(1, PIEDRAS), azar)
	var t := 0.0
	for i in PIEDRAS:
		var a: float = -PI / 2.0 + TAU * lugares[i] / PIEDRAS
		var donde := Vector3(cos(a), 0, sin(a)) * (radio - 0.1 + 0.09 * radio * sin(lugares[i] * 2.4))
		if i >= PARADOS:
			_vacios.append({"donde": donde, "talla": TALLA})
			continue
		if i > 0:
			t += PULSO * [0.5, 0.75, 1.0, 1.0, 1.5][azar.randi() % 5]
		_piedras.append({"p": PIDEN[azar.randi() % PIDEN.size()], "donde": donde, "talla": TALLA, "alto": 0.7 + 0.3 * (lugares[i] % 3)})
		notas.append({"t": t, "p": 0, "m": 0.0, "s": i})
	_total = t


func _componer_anillo(cual: int, azar: RandomNumberGenerator) -> void:
	var q: Dictionary = receta.anillos[cual]
	var vueltas: int = q.get("vueltas", 1)
	if vueltas == POR_NIVEL:
		vueltas = nivel + 1
	var tarde: int = q.get("tarde", 0)
	var a: Dictionary = {"r": q.r, "desde": tarde * q.paso, "dura": [], "sentido": q.get("sentido", 1)}
	for v in vueltas:
		a.dura.append(q.huecos * q.paso * pow(q.get("apura", 1.0), v))
	_anillos.append(a)
	# En qué lugares hay piedra. El primero empieza siempre en el de arriba.
	var lugares := [0]
	var iguales := {}  # lugar -> el elemento de la del primer anillo que suena a la vez
	if cual > 0:
		for n in notas:
			var k := roundi(n.t / q.paso) - tarde
			if n.t > 0.0 and k >= 0 and k < q.huecos:
				iguales[k] = _piedras[n.s].p
		var juntos: int = q.get("juntos", 0)
		lugares = _mezclar(iguales.keys(), azar).slice(0, juntos) if juntos > 0 else []
	var resto := range(1, q.huecos).filter(func(k: int) -> bool: return not k in lugares and (q.get("juntos", 0) == 0 or not iguales.has(k)))
	lugares += _mezclar(resto, azar).slice(0, q.llenos - lugares.size())
	for k: int in q.huecos:
		var angulo: float = -PI / 2.0 + TAU * k / q.huecos * a.sentido
		var donde := Vector3(cos(angulo), 0, sin(angulo)) * float(q.r)
		if not k in lugares:
			_vacios.append({"donde": donde, "talla": TALLA})
			continue
		var p: int = PIDEN[azar.randi() % PIDEN.size()]
		if q.get("juntos", 0) > 0 and iguales.has(k):
			# La primera pareja pide el mismo elemento dos veces: hacen falta dos magos. Las otras, distintos.
			p = iguales[k] if lugares[0] == k else PIDEN[(PIDEN.find(iguales[k]) + azar.randi_range(1, 2)) % 3]
		var empieza: float = a.desde
		for v in vueltas:
			notas.append({"t": empieza + a.dura[v] * k / q.huecos, "p": 0, "m": 0.0, "s": _piedras.size()})
			empieza += a.dura[v]
		_piedras.append({"p": p, "donde": donde, "talla": TALLA, "alto": 0.0})
	if cual == 0:
		_total = 0.0
		for d: float in a.dura:
			_total += d


## La que suena al mismo tiempo que ésa, o -1.
func _par(i: int) -> int:
	for k: int in [i - 1, i + 1]:
		if k >= 0 and k < notas.size() and absf(notas[k].t - notas[i].t) < 0.02:
			return k
	return -1


## Las dos a la vez y del mismo elemento: no las puede poner la misma persona.
func _gemela(i: int) -> int:
	var k := _par(i)
	return k if k != -1 and notas[k].p == notas[i].p and notas[i].p != CUALQUIERA else -1


## Para el mapa: dónde hay filas de piedras.
func radios() -> Array:
	return receta.anillos.map(func(q: Dictionary) -> float: return q.r) if receta.has("anillos") else [radio]


## Por dónde corre la bola de esa fila en esa vuelta. Con dos filas, las dos van por el medio, cada una
## del lado de sus piedras: se miran juntas.
func _surco(cual: int, v: int) -> float:
	if _anillos.size() == 1:
		return _anillos[0].r - 1.35 - 0.5 * v
	return _anillos[0].r - 1.14 - 0.24 * v if cual == 0 else _anillos[1].r + 1.14 + 0.24 * v


## Cuántas vueltas lleva ese anillo. Va de 0 a todas.
func _fase(a: Dictionary, t: float) -> float:
	t -= a.desde
	if t <= 0.0:
		return 0.0
	for v: int in a.dura.size():
		if t < a.dura[v]:
			return v + t / a.dura[v]
		t -= a.dura[v]
	return a.dura.size()


func _margenes() -> void:
	for i in notas.size():
		var hueco := minf(notas[i].t - notas[i - 1].t if i > 0 else 9.0, notas[i + 1].t - notas[i].t if i < notas.size() - 1 else 9.0)
		notas[i].m = clampf(hueco * 0.35, 0.1, PULSO * 0.25)


func _nueva(cual: int) -> void:
	semilla = cual
	estado = ESPERA
	tiempo = 0.0
	_fallas = 0
	_vencido = false
	_guardian = -1
	_dadas.clear()
	_de.clear()
	_mias.clear()
	_componer()
	_vestir()


func _completa(i: int) -> bool:
	return _dadas.has(i)


func _primera() -> int:
	for i in notas.size():
		if not _completa(i):
			return i
	return notas.size()


func _no_falla() -> bool:
	return Opciones.no_falla if Red.manda() else _perdona


func adentro(m: Mago) -> bool:
	return ((m.global_position - global_position) * Vector3(1, 0, 1)).length() < radio + 0.8


func _es(i: int, poder: int) -> bool:
	return notas[i].p == poder or notas[i].p == CUALQUIERA


## Si se puede empezar.
func puede() -> bool:
	return receta.adentro != Arca.GUARDIAN or not Juego.actual.oleadas.activa


## Alguien de esta máquina suelta un elemento. Devuelve si lo tenía apretado para la ruina.
func soltar(_m: Mago, _poder: int) -> bool:
	return false


## Alguien de esta máquina toca un elemento. Devuelve si fue para la ruina.
func tocar(m: Mago, poder: int) -> bool:
	if m.conjuro.activo() or not (adentro(m) or m.bot):
		return false
	if estado == ESPERA:
		if not puede():
			return false
		if _es(0, poder):
			_pedir(m, ["empieza"])
		else:
			m.negar()
		return true
	if estado != SUENA:
		return false
	var perdona := _no_falla() and not m.bot
	var i := _cual(poder)
	if sin_apuro() or perdona:  # la que viene, si es ésa
		var sigue := _primera()
		while _mias.has(sigue):
			sigue += 1
		if sigue < notas.size() and not _es(sigue, poder) and _par(sigue) == sigue + 1 and not _mias.has(sigue + 1) and not _completa(sigue + 1):
			sigue += 1  # de las dos que suenan juntas, la otra
		if sigue < notas.size() and _es(sigue, poder) and (sin_apuro() or tiempo > notas[sigue].t - PULSO * 0.5):
			i = sigue
		elif perdona:
			return true
	if m.bot and i != -1 and _gemela(i) > i:
		i = _gemela(i)  # el aprendiz toma la segunda
	if i != -1 and _gemela(i) != -1 and (_mias.has(_gemela(i)) or _de.get(_gemela(i), 0) == m.quien) and not m.bot:
		return true  # la otra le toca a otro
	if i == -1:
		for k in notas.size():  # uno de cualquiera que ya prendió otro: nos pisamos
			if notas[k].p == CUALQUIERA and _completa(k) and _de.get(k, m.quien) != m.quien and absf(tiempo - notas[k].t) < 0.3:
				_pedir(m, ["pisa", k])
				return true
		var j := _primera()
		if j < notas.size() and (sin_apuro() or absf(tiempo - notas[j].t) < PULSO * 0.5):  # no era ése
			_pedir(m, ["erra", j])
		return true
	var error: float = absf(tiempo - notas[i].t)
	var calidad := Conjuro.PERFECTO if error < notas[i].m * 0.45 else Conjuro.BIEN if error <= notas[i].m or perdona or sin_apuro() else Conjuro.MAL
	if calidad == Conjuro.MAL:
		_pedir(m, ["erra", i])
	else:
		if not m.bot:
			_mias[i] = true
		_pedir(m, ["da", i, calidad])
	return true


## De ese elemento, la que está más cerca de sonar.
func _cual(poder: int) -> int:
	var mejor := -1
	var menos := PULSO * 0.5
	for i in notas.size():
		var lejos := absf(tiempo - notas[i].t)
		if lejos < menos - 0.001 and not _completa(i) and not _mias.has(i) and _es(i, poder):
			mejor = i
			menos = lejos
	return mejor


func _pedir(m: Mago, d: Array) -> void:
	if m.bot:
		decidir(m.quien, d)
	else:
		Juego.actual.pedir("ruina", [indice] + d)


func contar(d: Array) -> void:
	Red.mundo("ruina", [indice] + d)


## En la máquina que manda.
func decidir(quien: int, d: Array) -> void:
	match d[0]:
		"empieza":
			if estado == ESPERA and puede():
				contar(["empieza", quien, Opciones.no_falla])
				contar(["da", 0, quien, Conjuro.PERFECTO])
		"da":
			# Dos tocaron a la vez una pareja igual, y los dos dijeron la misma: la otra es del segundo.
			var gemela := _gemela(d[1])
			if estado == SUENA and gemela != -1:
				if _de.get(d[1], quien) != quien and not _completa(gemela):
					d[1] = gemela
				elif _de.get(gemela, 0) == quien:
					return
			if estado == SUENA and _completa(d[1]):
				if notas[d[1]].p == CUALQUIERA and _de.get(d[1], quien) != quien and not _no_falla():
					_errar(d[1])
			elif estado == SUENA:
				contar(["da", d[1], quien, d[2]])
				if _primera() == notas.size():
					_abrir()
		"erra":
			if estado == SUENA and not _completa(d[1]):
				_errar(d[1])
		"pisa":  # dos en el mismo
			if estado == SUENA:
				_errar(d[1])


func _errar(i: int) -> void:
	match Experimentos.valor(Experimentos.RUINAS, Experimentos.SI_FALLAN):
		0:
			contar(["sella"])
		1:
			contar(["vuelve"])
		_:
			contar(["pasa", i])
			if _primera() == notas.size():
				_abrir()


## Se abre lo del medio. Si hubo errores, trae menos.
func _abrir() -> void:
	if _arca.tipo == Arca.GUARDIAN and _guardian == -1:
		_guardian = Juego.actual.llamar_guardian(global_position + Vector3(0, 0.1, 3.0))
		contar(["llama"])
		return
	var cosas: Array = [_arca.premio]
	if _arca.tipo in [Arca.ARCA, Arca.GUARDIAN]:
		cosas = Items.botin_de(nivel)
		cosas = cosas.slice(0, clampi(cosas.size() - _fallas, 1, cosas.size()))
	elif _arca.tipo == Arca.RELICARIO:
		cosas = [Items.nuevo(Items.RAROS.pick_random())]
	if _arca.tipo in [Arca.PEDESTAL, Arca.RELICARIO] and _fallas > 2:
		contar(["sella"])
		return
	Red.mundo("botin", [_arca.clave, cosas])
	contar(["abre"])


## Lo que pasa en todas las máquinas.
func suceder(d: Array) -> void:
	var j := Juego.actual
	var medio := centro() + Vector3.UP * 0.1
	match d[0]:
		"empieza":
			estado = SUENA
			tiempo = 0.0
			_perdona = d[2]
		"da":
			_dadas[d[1]] = d[3]
			_de[d[1]] = d[2]
			var c := Pesebre.tono(notas[d[1]].p)
			j.efectos.chispas(lugar(d[1]), c, 2 + 2 * int(d[3]), 2.0, 0.07, Vector3.UP)
			var tono: float = [1.0, 1.2, 1.335, 1.5, 1.8, 2.0, 2.4, 2.67][d[1] % 8]
			j.sonidos.tocar("nota", tono * (1.0 + 0.12 * (d[1] / 8)), -4.0)
			j.sonidos.tocar("fuego", 1.3, -12.0)
			if d[3] == Conjuro.PERFECTO:
				j.sonidos.tocar("perfecto", 1.0, -9.0)
		"pasa":
			_fallas += 1
			_dadas[d[1]] = Conjuro.MAL
			j.sonidos.tocar("puf", 0.8, -3.0)
		"vuelve":
			estado = ESPERA
			tiempo = 0.0
			_dadas.clear()
			_mias.clear()
			j.sonidos.tocar("puf", 0.7, -2.0)
		"sella":
			estado = SELLADA
			_falta = DESCANSO
			j.sonidos.tocar("golpe", 0.5, 0.0)
			j.efectos.humo(medio + Vector3.UP * 0.4, 24, 1.1)
			j.efectos.sacudir(0.35)
		"llama":  # se levanta el guardián: hasta que no caiga, sigue cerrado
			estado = ABIERTA
			_falta = DESCANSO
			j.sonidos.tocar("golpe", 0.35, 2.0)
			j.sonidos.tocar("necro", 0.6, 0.0)
			j.efectos.humo(medio + Vector3(0, 0.5, 3.0), 40, 1.6, Color(0.3, 0.28, 0.26))
			j.efectos.sacudir(0.6)
		"abre":
			_vencido = true
			estado = ABIERTA
			_falta = DESCANSO
			_al_abrir(medio)
		"nueva":
			_nueva(d[1])


## Piedra que se corre, y polvo.
func _al_abrir(medio: Vector3) -> void:
	var j := Juego.actual
	if _arca.tipo == Arca.RELICARIO:
		_arca.exhibir(j.botines[_arca.clave][0])
	_arca.abrir(true)
	j.sonidos.tocar("golpe", 0.45, 1.0)
	j.sonidos.tocar("perfecto", 0.5, -4.0)
	j.efectos.humo(medio + Vector3.UP * 0.5, 22, 0.8, Color(0.45, 0.41, 0.36))
	j.efectos.sacudir(0.3)


func _process(delta: float) -> void:
	if Red.manda() and estado == ABIERTA and _guardian != -1 and not _vencido:
		var g: Dummy = Juego.actual.dummies[_guardian]
		if Juego.actual.oleadas.activa:  # se lo llevaron las rondas
			_guardian = -1
			contar(["sella"])
		elif g.muerto:
			_abrir()
	if estado == SUENA:
		_sonar(delta)
	elif estado != ESPERA and _terminada():
		_falta -= delta
		if _falta <= 0.0 and Red.manda():
			contar(["nueva", randi()])
	_mostrar(delta)


## Si ya se puede armar de nuevo: abierta, espera a que se lleven todo.
func _terminada() -> bool:
	if estado == ABIERTA and not _vencido:
		return false
	return estado == SELLADA or Juego.actual.botines.get(_arca.clave, []).is_empty()


func _sonar(delta: float) -> void:
	# Acelerando, todo va cada vez más rápido.
	tiempo += delta * (1.0 + 0.6 * tiempo / _total if receta.has("nombre") and Experimentos.valor(Experimentos.RUINAS, Experimentos.RITMO) == 1 else 1.0)
	var i := _primera()
	if i >= notas.size():
		return
	var n: Dictionary = notas[i]
	if sin_apuro():
		tiempo = minf(tiempo, n.t)
	elif tiempo <= n.t + n.m:
		return
	elif _no_falla():
		tiempo = n.t + n.m  # te espera
	elif Red.manda() and tiempo > n.t + n.m + (0.3 if Red.activa else 0.02):
		_errar(i)


# --- Cómo se ve --------------------------------------------------------------

## Dónde pasa lo importante: el arca, o el que vuelve.
func centro() -> Vector3:
	return global_position


## Dónde está lo que se toca en esa nota.
func lugar(i: int) -> Vector3:
	return _pesebres[notas[i].s].global_position + Vector3.UP * 0.6


func _pieza(malla: Mesh, color: Color, donde: Vector3, padre: Node3D = self, textura := "") -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = Efectos.mate(color, textura)
	m.position = donde
	padre.add_child(m)
	return m


static func _aro(adentro_: float, afuera: float, lados := 48) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = adentro_
	t.outer_radius = afuera
	t.rings = lados
	t.ring_segments = 4
	return t


static func _redondo(radio: float, alto: float, lados := 24) -> CylinderMesh:
	var c := Efectos.cono(radio, radio, alto)
	c.radial_segments = lados
	return c


## El surco de una vuelta, alrededor del arca: se va llenando con la bola. Arranca arriba.
static func _malla_surco(r: float, ancho: float, sentido: int) -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	const LADOS := 72
	for k in LADOS:
		var v: Array[Array] = []
		for q: Vector2 in [Vector2(k, 0), Vector2(k + 1, 0), Vector2(k + 1, 1), Vector2(k, 0), Vector2(k + 1, 1), Vector2(k, 1)]:
			var a := -PI / 2.0 + TAU * q.x / LADOS * sentido
			var lejos := r + (q.y - 0.5) * ancho * (1.0 + 0.35 * sin(q.x * 2.3 + r * 5.0))
			t.set_normal(Vector3.UP)
			t.set_uv(Vector2(q.x / LADOS, q.y))
			t.add_vertex(Vector3(cos(a), 0, sin(a)) * lejos)
	return t.commit()


## Lo que está siempre.
func _armar() -> void:
	var adentro_ := 1.0  # qué tan grande va lo del medio
	if forma == CIRCULO:
		var afuera: float = receta.anillos[0].r + 1.05
		var borde: float = receta.anillos[-1].r - 1.05  # de acá para adentro es donde te parás
		_pieza(_redondo(afuera, 0.08, 36), Color(0.2, 0.2, 0.215), Vector3(0, 0.04, 0))
		_pieza(_redondo(borde, 0.08, 36), Color(0.15, 0.15, 0.163), Vector3(0, 0.05, 0))
		for k: int in receta.anillos[0].huecos:  # las juntas de las losas, de lado a lado
			var a: float = -PI / 2.0 + TAU * (k + 0.5) / receta.anillos[0].huecos
			var corte := _pieza(Efectos.caja(Vector3(afuera - borde, 0.01, 0.03)), Color(0.12, 0.12, 0.13), Vector3(cos(a), 0, sin(a)) * (afuera + borde) / 2.0 + Vector3.UP * 0.079)
			corte.rotation.y = -a
		for q: Dictionary in receta.anillos:
			var bola := Node3D.new()
			add_child(bola)
			var e := SphereMesh.new()
			e.radius = 0.25
			e.height = 0.5
			e.radial_segments = 10
			e.rings = 5
			_pieza(e, Color(0.6, 0.57, 0.5), Vector3.ZERO, bola)
			_pieza(_aro(0.22, 0.27, 10), Color(0.3, 0.29, 0.27), Vector3.ZERO, bola)
			_bolas.append(bola)
		adentro_ = 0.75 if radio < 5.0 else 1.28
	else:
		for k in 5:  # losas rotas
			var l := _pieza(Efectos.caja(Vector3(1.5, 0.06, 1.3)), Color(0.21, 0.21, 0.22).lightened(0.02 * (k % 3)), Vector3(cos(k * 1.26), 0.02 + 0.005 * k, sin(k * 1.26)) * Vector3(1.3, 1, 1.3))
			l.rotation.y = k * 1.1
		adentro_ = 1.28
	_arca = Arca.new()
	_arca.tipo = receta.adentro
	_arca.clave = "r%d" % indice
	_arca.scale = Vector3.ONE * adentro_
	add_child(_arca)


## Lo que cambia con la semilla: las piedras, los huecos y lo que se exhibe.
func _vestir() -> void:
	if _vestido != null:
		_vestido.queue_free()
	_vestido = Node3D.new()
	add_child(_vestido)
	_pesebres.clear()
	_aros.clear()
	_surcos.clear()
	var estilo := Experimentos.valor(Experimentos.RUINAS, Experimentos.ESTILO)
	if _anillos.size() > 1:  # chatas: así la fila de adelante no tapa a la de atrás
		estilo = Pesebre.LOSAS
	for q in _piedras:
		var b := Pesebre.de(q.p, estilo, q.alto)
		b.position = q.donde + Vector3.UP * (0.08 if forma == CIRCULO else 0.0)
		b.scale = Vector3.ONE * float(q.talla)
		_vestido.add_child(b)
		_pesebres.append(b)
		if forma == MENHIRES:
			var aro := _pieza(_aro(0.965, 1.0), Color.WHITE, q.donde + Vector3.UP * 0.1, _vestido)
			var ma: StandardMaterial3D = aro.material_override
			ma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_aros.append(aro)
	for k in _vacios.size():
		var donde: Vector3 = _vacios[k].donde
		var talla: float = _vacios[k].talla
		if forma == CIRCULO:  # quedó la marca de donde estaba
			_pieza(_redondo(0.4 * talla, 0.04, 8), Color(0.2, 0.19, 0.21), donde + Vector3.UP * 0.08, _vestido)
			_pieza(Efectos.piedra(k), PIEDRA, donde + Vector3(0.22, 0.14, 0.1), _vestido).scale = Vector3.ONE * 0.24
		else:  # pilar roto
			var roto := _pieza(Efectos.cono(0.44 * talla, 0.3 * talla, 1.5), PIEDRA.darkened(0.15), donde + Vector3.UP * 0.7, _vestido)
			roto.rotation = Vector3(0.1 * sin(k * 2.0), k, 0.12 * cos(k * 2.0))
			_pieza(Efectos.piedra(k), PIEDRA.darkened(0.1), donde + Vector3(0.6, 0.15, 0.3), _vestido).scale = Vector3.ONE * 0.45
	# Un surco por cada vuelta: antes de empezar se ve cuántas son.
	for k in _anillos.size():
		for v: int in _anillos[k].dura.size():
			var surco := _pieza(_malla_surco(_surco(k, v), 0.2 if _anillos.size() == 1 else 0.13, _anillos[k].sentido), Color.WHITE, Vector3.UP * 0.096, _vestido)
			surco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat := Pesebre.tallado(CUALQUIERA)
			mat.set_shader_parameter("tono", Pesebre.tono(CUALQUIERA).darkened(0.45))
			mat.set_shader_parameter("hueco", Color(0.07, 0.07, 0.075))
			surco.material_override = mat
			_surcos.append([mat, k, v])
	_arca.abrir(false)
	Juego.actual.botines.erase(_arca.clave)
	if _arca.tipo == Arca.PEDESTAL:
		_arca.exhibir(Items.nuevo(Items.RAROS[semilla % Items.RAROS.size()]))


func _mostrar(_delta: float) -> void:
	var suena := estado == SUENA
	# Cada piedra se llena un poco por vuelta.
	for s in _pesebres.size():
		var van := 0
		var son := 0
		for i in notas.size():
			if notas[i].s == s:
				son += 1
				van += int(_dadas.get(i, Conjuro.MAL) != Conjuro.MAL)
		_pesebres[s].llenar(0.0 if estado == SELLADA else van / float(son))
	if forma == MENHIRES:
		for i in notas.size():
			var falta: float = notas[i].t - tiempo
			var aro := _aros[i]
			aro.visible = not _completa(i) and estado in [ESPERA, SUENA] and falta < 2.2 and (suena or i == 0)
			aro.scale = Vector3.ONE * _piedras[i].talla * (0.62 + maxf(0.0, falta) * 1.25)
			(aro.material_override as StandardMaterial3D).albedo_color = Color(Pesebre.tono(notas[i].p).lerp(Pesebre.tono(CUALQUIERA), 0.5), clampf(0.85 - falta * 0.35, 0.1, 0.85))
	for q: Array in _surcos:
		(q[0] as ShaderMaterial).set_shader_parameter("va", 0.0 if estado == SELLADA else clampf(_fase(_anillos[q[1]], tiempo) - q[2], 0.0, 1.0))
	for k in _bolas.size():
		var a := _anillos[k]
		var bola := _bolas[k]
		bola.visible = estado != SELLADA
		var angulo: float = -PI / 2.0 + TAU * _fase(a, tiempo) * a.sentido
		# Al terminar cada vuelta se corre al surco que sigue.
		var fase := _fase(a, tiempo)
		var v := mini(int(fase), a.dura.size() - 1)
		var lejos := lerpf(_surco(k, v), _surco(k, mini(v + 1, a.dura.size() - 1)), smoothstep(0.93, 1.0, fase - v))
		bola.position = Vector3(cos(angulo), 0, sin(angulo)) * lejos + Vector3.UP * 0.3
		bola.rotation = Vector3(0, -angulo, 0)
		bola.rotate_object_local(Vector3.RIGHT, -_fase(a, tiempo) * TAU * a.r * 2.5 * a.sentido)
