class_name Conjuro
extends RefCounted
## El ritmo y las cadenas, sin teclado ni dibujos. Cada tecla a tiempo es un ESLABÓN y cada poder
## es una CADENA de eslabones (su figura rítmica), que se cierra cuando están todos. Cerrada una,
## se puede seguir con otra en el pulso siguiente, o lanzar. Lanzar con una abierta sale peor.
## Errar una nota, o esperar demasiado, es pifia.

signal nota(poder: int, calidad: int, indice: int)  # cada tecla acertada
signal cerrada(poder: int, calidad: int)  # cadena completa
signal lanzado(cadena: Array, potencia: float, calidad: int, abierta: bool, modo: int)
signal pifia(cadena: Array, motivo: String)
signal pulso(fuerte: bool)
signal llena
signal no_va(poder: int)  # no se mezcla con lo que hay
signal flojo  # le erró al empujar el rayo
signal apagado  # soltó lo que mantenía, sin pifiar

enum { MAL, BIEN, PERFECTO }
enum { TOCAR, SOLTAR, EMPUJAR }  # empujar es el clic a ritmo; sólo sirve para dibujarlo

## Las notas de cada poder después de la primera: [en qué pulso, qué hay que hacer].
const FIGURAS: Array[Array] = [
	[],  # fuego: un toque
	[[1.0, SOLTAR]],  # viento: mantener un pulso
	[[0.5, TOCAR], [1.5, SOLTAR]],  # telequinesis: toque y mantener
	[[0.5, TOCAR], [1.0, TOCAR]],  # rayo: tres rápidos
	[[1.0, TOCAR]],  # piedra: dos pesados
	[[0.5, TOCAR]],  # eco: ta-ta, pegados
	[[2.0, TOCAR]],  # portal: dos bien separados, entrada y salida
	[[2.0, SOLTAR]],  # hielo: mantener dos pulsos
	[[1.0, TOCAR], [2.0, TOCAR]],  # tiempo: un péndulo, parejo
	[[0.5, TOCAR], [1.5, TOCAR], [2.0, TOCAR]],  # vida: dos latidos
	[[1.0, SOLTAR], [1.5, TOCAR]],  # luz: mantener, y un toque que la suelta
	[[1.0, TOCAR], [1.5, TOCAR]],  # planta: lento, y brota
	[[1.5, TOCAR], [2.0, TOCAR]],  # necromancia: golpean la puerta, y contestan
	[[0.5, TOCAR], [1.0, TOCAR], [2.0, TOCAR]]]  # espíritu: un redoble de marcha
## La variante que se mantiene: se suelta a tiempo y queda prendida. De ahí en más, cada eslabón de
## ese elemento es un toque por pulso, y así se sostiene.
const MANTENER := {Poderes.FUEGO: [[1.0, SOLTAR]], Poderes.VIDA: [[1.0, SOLTAR]]}

## Los rayos: pasado un pulso sin soltar, se prenden, y viven mientras no se suelte la tecla.
const PRENDER := [[1.0, SOLTAR]]
const RAYO_CRECE := 0.5  # por segundo, el que crece solo
const RAYO_AGUANTA := 9.0  # segundos hasta que se recalienta
const RAYO_TOPE := 12.0

const PULSOS_DE_ESPERA := 3  # pulsos que aguanta la cadena sin que hagas nada
const PERIODO := 0.85
const PERIODO_MENOS := 0.06  # cada cadena acelera el ritmo
const PERIODO_MINIMO := 0.45
const CASTIGO_ABIERTA := 0.5  # lo que queda de la potencia si se lanza con una abierta
const MARGEN_PERFECTO := 0.10  # fracción del período, para cada lado
const MARGEN_BIEN := 0.25

var limite := 0  # cuántas cadenas como mucho (0 = sin límite)
var cadena: Array[int] = []  # el poder de cada cadena cerrada
var calidades: Array[int] = []
var suma := 0.0
var tiempo := 0.0  # desde el último pulso cumplido
var racha := 0  # hechizos seguidos sin perder el ritmo
var espera_racha := -1.0  # tiempo desde el último lanzamiento a ritmo (-1 = no hay)
var figura := -1  # poder que se está tocando (-1 = ninguno)
var indice := 0  # qué nota de la figura viene
var modo := Poderes.TOQUE  # cómo empezó la cadena
var elegidas := {}  # elemento -> su variante; la que no está es la de siempre
var rayo := 0.0  # la fuerza del rayo prendido; 0, no hay
var aumento := 1.0  # lo que le suma el equipo del que lo tira
var _prendido := 0.0
var _errados := 0
var lento := 1.0  # cuánto más largo es cada pulso: un aliado le dio tiempo
var _puntos: Array[int] = []


## Cambia el largo del pulso sin mover de lugar lo que ya venía.
func demorar(cuanto: float) -> void:
	if cuanto == lento:
		return
	tiempo *= cuanto / lento
	if espera_racha > 0.0:
		espera_racha *= cuanto / lento
	lento = cuanto


## Todo lo que hace falta para dibujarlo en otra máquina.
func foto() -> Array:
	return [PackedInt32Array(cadena), PackedInt32Array(calidades), figura, indice, tiempo, espera_racha, racha, lento, modo, rayo, aumento]


func copiar(f: Array) -> void:
	cadena.assign(f[0])
	calidades.assign(f[1])
	figura = f[2]
	indice = f[3]
	tiempo = f[4]
	espera_racha = f[5]
	racha = f[6]
	lento = f[7]
	modo = f[8]
	rayo = f[9]
	aumento = f[10]
	if figura != -1 and indice >= notas().size():  # justo la terminó
		figura = -1


## Cómo empieza ese hechizo, con la primera nota incluida. El que se mantiene es una barra.
static func empieza(poder: int, como: int) -> Array:
	match como:
		Poderes.MANTENIDO:
			return [[0.0, TOCAR]] + MANTENER[poder]
		Poderes.RAYO_SOLO:
			return [[0.0, TOCAR], [2.0, SOLTAR]]
		Poderes.RAYO_PULSO:
			return [[0.0, TOCAR], [2.0, SOLTAR], [0.7, EMPUJAR], [1.35, EMPUJAR]]
	return [[0.0, TOCAR]] + FIGURAS[poder]


func variante(poder: int) -> int:
	return elegidas.get(poder, Poderes.TOQUE)


## Las notas del eslabón `i`, si es de ese poder.
func notas_de(i: int, poder: int) -> Array:
	if i == 0 and Poderes.es_rayo(modo):
		return PRENDER
	if modo == Poderes.MANTENIDO:
		if i == 0:
			return MANTENER[poder]
		if poder == cadena[0]:
			return []
	return FIGURAS[poder]


## Las del que se está tocando.
func notas() -> Array:
	if figura == -1:
		return []
	return notas_de(cadena.size(), figura)


## El de un amigo sólo deja correr el tiempo: los aciertos y las pifias los cuenta su máquina.
func seguir(delta: float) -> void:
	if activo():
		tiempo += delta
	if espera_racha >= 0.0:
		espera_racha += delta


func activo() -> bool:
	return figura != -1 or not cadena.is_empty()


func periodo() -> float:
	return lento * maxf(PERIODO_MINIMO, PERIODO - PERIODO_MENOS * maxi(1, cadena.size() + int(maxf(0.0, rayo - 1.0)) + (1 if figura != -1 else 0)))


func completo() -> bool:
	return limite > 0 and cadena.size() >= limite


## Con la cadena llena, lo mantenido se puede seguir tocando: ya no crece, pero no se apaga.
func _sostiene(poder: int) -> bool:
	return modo == Poderes.MANTENIDO and poder == cadena[0]


func calidad_de(t: float) -> int:
	var n := maxf(1.0, roundf(t / periodo()))
	return _calificar(t / periodo() - n, MARGEN_BIEN)


func _calificar(error: float, margen: float) -> int:
	if absf(error) <= MARGEN_PERFECTO:
		return PERFECTO
	return BIEN if absf(error) <= margen else MAL


## Qué tan bien saldría apretar ahora mismo.
func ahora() -> int:
	if figura != -1:
		var cuando: float = notas()[indice][0]
		return _calificar(tiempo / periodo() - cuando, MARGEN_BIEN)
	return calidad_de(tiempo if activo() else maxf(0.0, espera_racha))


## Las notas que vienen: [cuánto falta en pulsos, TOCAR o SOLTAR]. En medio de una figura, sólo las suyas.
func proximas() -> Array:
	var res := []
	var t := (tiempo if activo() else espera_racha) / periodo()
	if figura != -1:
		var suyas := notas()
		for i in range(indice, suyas.size()):
			res.append([suyas[i][0] - t, suyas[i][1]])
	else:
		var n := maxf(1.0, ceilf(t - MARGEN_BIEN))
		res.append([n - t, TOCAR])
		res.append([n + 1.0 - t, TOCAR])
	return res


## De 0 a 1, cuánto va de la nota que se está manteniendo (-1 si no hay).
func mantenido() -> float:
	if figura == -1 or notas()[indice][1] != SOLTAR:
		return -1.0
	var desde: float = notas()[indice - 1][0] if indice > 0 else 0.0
	var hasta: float = notas()[indice][0]
	return clampf((tiempo / periodo() - desde) / (hasta - desde), 0.0, 1.0)


func avanzar(delta: float) -> void:
	if espera_racha >= 0.0:
		espera_racha += delta
		if espera_racha > periodo() * (1.0 + MARGEN_BIEN):
			espera_racha = -1.0
			racha = 0
	if not activo():
		return
	var medio := periodo() * 0.5
	var antes := floorf(tiempo / medio)
	tiempo += delta
	if floorf(tiempo / medio) > antes:
		pulso.emit(posmod(int(floorf(tiempo / medio)), 2) == 0)
	if Poderes.es_rayo(modo) and cadena.is_empty():
		if tiempo >= periodo():
			_prender()
		return
	if rayo > 0.0 and not _arder(delta):
		return
	if figura != -1:
		var n: Array = notas()[indice]
		if tiempo / periodo() > n[0] + MARGEN_BIEN:
			_fallar("No soltaste a tiempo" if n[1] == SOLTAR else "Se te pasó")
	elif rayo > 0.0:
		if tiempo > periodo() * (1.0 + MARGEN_BIEN):  # dejó pasar un pulso
			tiempo -= periodo()
			if modo == Poderes.RAYO_PULSO:
				_crecer(maxf(1.0, rayo - 0.5))
	elif tiempo > periodo() * (PULSOS_DE_ESPERA + MARGEN_BIEN):
		_fallar("Se te fue de las manos")


## Cuánto puede crecer: lo mismo que deja el equipo para las cadenas.
func tope_rayo() -> float:
	return RAYO_TOPE if limite == 0 else 2.0 + limite


func _prender() -> void:
	var poder := figura
	cadena.append(poder)
	calidades.append(BIEN)
	figura = -1
	tiempo = 0.0
	rayo = 1.0
	_prendido = 0.0
	_errados = 0
	cerrada.emit(poder, BIEN)


## Cambia la fuerza sin mover de lugar el pulso que viene.
func _crecer(hasta: float) -> void:
	var antes := periodo()
	rayo = hasta
	tiempo *= periodo() / antes


## El que crece solo no pide ritmo: lo que pide es saber cuándo cortarlo.
func _arder(delta: float) -> bool:
	_prendido += delta
	if modo == Poderes.RAYO_SOLO:
		_crecer(minf(0.6 * tope_rayo(), rayo + RAYO_CRECE * delta))
		if _prendido > RAYO_AGUANTA:
			_fallar("Se recalentó: soltalo antes")
			return false
	return true


## De 0 a 1, qué tan cerca está de explotarle.
func calor() -> float:
	if rayo <= 0.0:
		return 0.0
	return _prendido / RAYO_AGUANTA if modo == Poderes.RAYO_SOLO else _errados / 3.0


## El clic al pulso.
func empujar() -> void:
	if rayo <= 0.0 or figura != -1 or modo != Poderes.RAYO_PULSO:
		return
	var calidad := calidad_de(tiempo)
	if calidad == MAL:
		_errados += 1
		if _errados >= 3:
			_fallar("Se te descontroló")
			return
		_crecer(maxf(1.0, rayo - 1.0))
		flojo.emit()
		return
	_errados = 0
	tiempo -= periodo()
	_crecer(minf(tope_rayo(), rayo + (1.0 if calidad == PERFECTO else 0.6)))
	nota.emit(cadena[0], calidad, 0)


func presionar(poder: int) -> void:
	if figura != -1:
		if poder != figura:
			_fallar("Tecla equivocada")
		elif notas()[indice][1] == TOCAR:
			_juzgar()
		return
	if not Poderes.se_mezcla(cadena, poder):
		no_va.emit(poder)  # no castiga: la cadena sigue esperando
		return
	var calidad := BIEN
	if cadena.is_empty():
		if espera_racha >= 0.0 and calidad_de(espera_racha) != MAL:
			racha += 1
			calidad = calidad_de(espera_racha)
		else:
			racha = 0
		espera_racha = -1.0
		tiempo = 0.0
	elif completo() and not _sostiene(poder):
		llena.emit()
		return
	else:
		calidad = calidad_de(tiempo)
		if calidad == MAL:
			_fallar("Muy pronto" if tiempo < periodo() else "A destiempo")
			return
		# El pulso manda, no el dedo: así el ritmo no se corre.
		tiempo -= maxf(1.0, roundf(tiempo / periodo())) * periodo()
	if cadena.is_empty():
		modo = variante(poder)
	figura = poder
	indice = 0
	_puntos = [calidad]
	nota.emit(poder, calidad, 0)
	if notas().is_empty():
		_completar(0.0)


func soltar(poder: int) -> void:
	if Poderes.es_rayo(modo) and poder == (figura if cadena.is_empty() else cadena[0]):
		_vaciar()
		espera_racha = -1.0
		apagado.emit()
		return
	if figura == -1 or poder != figura:
		return
	if notas()[indice][1] == SOLTAR:
		_juzgar()


func _juzgar() -> void:
	var calidad := ahora()
	if calidad == MAL:
		_fallar("Soltaste antes" if notas()[indice][1] == SOLTAR else "Muy pronto")
		return
	_puntos.append(calidad)
	indice += 1
	nota.emit(figura, calidad, indice)
	if indice >= notas().size():
		_completar(notas()[-1][0] * periodo())


func _completar(dura: float) -> void:
	var poder := figura
	var calidad: int = _puntos.min()
	if completo():
		calidades[-1] = calidad
		figura = -1
		tiempo -= dura
		cerrada.emit(poder, calidad)
		return
	var total := 0.0
	for p in _puntos:
		total += 1.6 if p == PERFECTO else 1.0
	# Las figuras largas son más difíciles y valen más.
	suma += total / _puntos.size() * (1.0 + 0.15 * notas().size())
	cadena.append(poder)
	calidades.append(calidad)
	figura = -1
	tiempo -= dura
	cerrada.emit(poder, calidad)


## A ritmo pega más y deja seguir la racha. Con una cadena abierta se pierde esa y la mitad de la
## potencia de las demás; si era la única, es pifia.
func lanzar() -> void:
	if not activo():
		return
	if Poderes.es_rayo(modo):  # no se lanza: ya está saliendo
		empujar()
		return
	if cadena.is_empty():
		_fallar("No la cerraste")
		return
	var abierta := figura != -1
	var calidad := MAL if abierta else calidad_de(tiempo)
	if calidad == MAL:
		racha = 0
	var potencia: float = suma * [1.0, 1.1, 1.35][calidad] * (1.0 + 0.2 * mini(racha, 5))
	if abierta:
		potencia *= CASTIGO_ABIERTA
	var c := cadena.duplicate()
	var m := modo
	_vaciar()
	espera_racha = 0.0 if calidad != MAL else -1.0
	lanzado.emit(c, potencia, calidad, abierta, m)


func _fallar(motivo: String) -> void:
	var c := cadena.duplicate()
	if figura != -1:
		c.append(figura)
	for i in int(rayo) - 1:  # el rayo explota con lo que había crecido
		c.append(c[0])
	_vaciar()
	racha = 0
	espera_racha = -1.0
	pifia.emit(c, motivo)


## Se pierde lo que había, sin que explote: lo cortó un golpe.
func cortar() -> void:
	_vaciar()
	racha = 0
	espera_racha = -1.0


func _vaciar() -> void:
	modo = Poderes.TOQUE
	rayo = 0.0
	cadena.clear()
	calidades.clear()
	figura = -1
	indice = 0
	suma = 0.0
	tiempo = 0.0
