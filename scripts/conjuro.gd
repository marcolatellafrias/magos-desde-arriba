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
signal seco  # quiso tocar y no le alcanza el maná
signal no_va(poder: int)  # no se mezcla con lo que hay
signal flojo  # le erró a una nota del rayo
signal apagado(sin_mana: bool)  # se terminó lo que mantenía, sin pifiar

enum { MAL, BIEN, PERFECTO }
enum { TOCAR, SOLTAR }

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
const MANTENER := {Poderes.VIDA: [[1.0, SOLTAR]]}

## El rayo se alimenta tocando: no se mantiene nada, se sigue una frase de cuatro pulsos atrás de otra.
## Cuanto más fuerte, más difícil la frase. Hay dos por nivel y se turnan, para aprenderlas.
const FRASES := [
	[[[0.0, TOCAR], [1.0, TOCAR], [2.0, TOCAR], [3.0, TOCAR]],
		[[0.0, TOCAR], [1.0, TOCAR], [2.0, TOCAR], [3.0, TOCAR]]],
	[[[0.0, TOCAR], [1.0, TOCAR], [1.5, TOCAR], [2.0, TOCAR], [3.0, TOCAR]],
		[[0.0, TOCAR], [1.0, TOCAR], [2.0, TOCAR], [2.5, TOCAR], [3.0, TOCAR]]],
	[[[0.0, TOCAR], [0.5, TOCAR], [1.0, TOCAR], [2.0, TOCAR], [3.0, SOLTAR]],
		[[0.0, TOCAR], [1.0, SOLTAR], [1.5, TOCAR], [2.0, TOCAR], [3.0, TOCAR]]],
	[[[0.0, TOCAR], [0.5, TOCAR], [1.5, TOCAR], [2.0, TOCAR], [2.5, TOCAR], [3.0, TOCAR]],
		[[0.0, TOCAR], [1.0, SOLTAR], [1.5, TOCAR], [2.0, TOCAR], [2.5, TOCAR], [3.0, TOCAR]]]]
const SUBE := [0.0, 2.2, 4.0, 6.5]  # desde qué fuerza toca cada nivel
const LARGO_FRASE := 4.0
const RAYO_TOPE := 12.0
const ERRORES := 3  # seguidos, y explota

## El maná: cada eslabón gasta uno, y el rayo gasta con el tiempo. Tocar perfecto cuesta la mitad.
## Se llena sólo cuando no estás casteando. Lo gastado en una pifia se pierde.
const MANA_VUELVE := 1.0  # por segundo
const MANA_PAUSA := 0.5  # desde que terminás hasta que empieza a volver
const RAYO_GASTA := 0.15  # por segundo, más lo que sigue por cada punto de fuerza
const RAYO_GASTA_MAS := 0.05

const PERIODO_SOSTENIDO := 0.8  # el de las zonas y los rayos, antes de acelerar
const PULSOS_DE_ESPERA := 3  # pulsos que aguanta la cadena sin que hagas nada
const PERIODO := 0.85
const PERIODO_MENOS := 0.06  # cada cadena acelera el ritmo
const PERIODO_MINIMO := 0.45
const CASTIGO_ABIERTA := 0.5  # lo que queda de la potencia si se lanza con una abierta
const MARGEN_PERFECTO := 0.10  # fracción del período, para cada lado
const MARGEN_BIEN := 0.25

var limite := 0:  # cuánto maná entra (0 = infinito)
	set(n):
		mana = n if limite == 0 else minf(mana, n)
		limite = n
var mana := 0.0
var sin_fin := false  # al llegar al tope, aparecen más círculos, hasta que termina el hechizo
var al_toque := false  # se llena de golpe al terminar, y lo prendido no gasta
var no_falla := false  # para probar: todo toque cuenta como bueno, y nada se pasa
var _contra := -1.0  # en qué hueco entre pulsos fue el último viento
var ajenos: Array[int] = []  # cuáles eslabones puso un compañero
var extra := 0  # los que aparecieron de más
var vuelve := 1.0  # cuánto más rápido se llena, por el equipo
var _pausa := 0.0
var _fino := false  # la última del rayo fue perfecta: gasta la mitad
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
var rayo := 0.0  # la fuerza de lo que está prendido, sea rayo o zona; 0, no hay
var inestable := 0.0  # de 0 a 1; en 1, explota
var aumento := 1.0  # lo que le suma el equipo del que lo tira
var frase := 0  # nivel * 2 + cuál de las dos
var _vueltas := 0  # frases que lleva: cada una lo acelera un poco
var _errados := 0
var _apretada := -1  # con qué tecla se está sosteniendo una nota del rayo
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
	return [PackedInt32Array(cadena), PackedInt32Array(calidades), figura, indice, tiempo, espera_racha, racha, lento, modo, rayo, aumento, frase, inestable]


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
	frase = f[11]
	inestable = f[12]
	if figura != -1 and indice >= notas().size():  # justo la terminó
		figura = -1


## Las notas de ese poder después de la primera, según la rama.
static func figura_de(poder: int) -> Array:
	if poder == Poderes.VIENTO and Experimentos.de_bolas() and Experimentos.valor(Experimentos.PROYECTILES, Experimentos.VIENTO) != Experimentos.MANTENER:
		return []
	return FIGURAS[poder]


## Cómo empieza ese hechizo, con la primera nota incluida. El que se mantiene es una barra.
static func empieza(poder: int, como: int) -> Array:
	match como:
		Poderes.MANTENIDO:
			return [[0.0, TOCAR]] + MANTENER[poder]
		Poderes.RAYO_SEGUIDO:
			return [[0.0, TOCAR], [0.7, TOCAR], [1.05, TOCAR], [1.4, TOCAR], [2.1, TOCAR]]
		Poderes.ZONA_TRANQUILA, Poderes.RAYO_TRANQUILO:
			return [[0.0, TOCAR], [1.0, TOCAR], [2.0, TOCAR]]
	if Poderes.SOSTENIDOS.has(como):  # se van juntando: acelera
		return [[0.0, TOCAR], [0.95, TOCAR], [1.6, TOCAR], [2.1, TOCAR]]
	return [[0.0, TOCAR]] + figura_de(poder)


func variante(poder: int) -> int:
	return elegidas.get(poder, Poderes.TOQUE)


## Las notas del eslabón `i`, si es de ese poder.
func notas_de(i: int, poder: int) -> Array:
	if modo == Poderes.RAYO_SEGUIDO or Poderes.SOSTENIDOS.has(modo):
		return []
	if modo == Poderes.MANTENIDO:
		if i == 0:
			return MANTENER[poder]
		if poder == cadena[0]:
			return []
	return figura_de(poder)


## Las del que se está tocando.
func notas() -> Array:
	if figura == -1:
		return []
	return notas_de(cadena.size(), figura)


## El de un amigo sólo deja correr el tiempo: los aciertos y las pifias los cuenta su máquina.
func seguir(delta: float) -> void:
	if activo():
		tiempo += delta
		_derivar(delta)
	if espera_racha >= 0.0:
		espera_racha += delta


func activo() -> bool:
	return figura != -1 or not cadena.is_empty()


## Está prendido algo que sigue una frase, o algo que se toca al pulso.
func con_frase() -> bool:
	return rayo > 0.0 and modo == Poderes.RAYO_SEGUIDO


func _regla(cual: String, si_no: Variant = 0.0) -> Variant:
	return Poderes.SOSTENIDOS[modo].get(cual, si_no) if rayo > 0.0 and Poderes.SOSTENIDOS.has(modo) else si_no


func periodo() -> float:
	if rayo > 0.0 and not con_frase():
		return lento * maxf(PERIODO_MINIMO, PERIODO_SOSTENIDO - _regla("acelera") * (rayo - 1.0))
	if rayo > 0.0:
		return lento * maxf(PERIODO_MINIMO, PERIODO - 0.035 * rayo - 0.006 * _vueltas)
	return lento * maxf(PERIODO_MINIMO, PERIODO - PERIODO_MENOS * maxi(1, cadena.size() + (1 if figura != -1 else 0)))


func la_frase() -> Array:
	return FRASES[frase / 2][frase % 2]


## No le alcanza para otro eslabón.
func completo() -> bool:
	return limite > 0 and mana < 0.999 and not sin_fin


func cargar(cuanto: float) -> void:
	mana = clampf(mana + cuanto, 0.0, limite + extra)


## Un eslabón, un círculo.
func _gastar() -> void:
	if sin_fin and limite > 0 and mana < 0.999:
		_crecer_mana()
	cargar(-1.0)


func _crecer_mana() -> void:
	extra += 1
	mana += 1.0


func calidad_de(t: float) -> int:
	var n := maxf(1.0, roundf(t / periodo()))
	return _calificar(t / periodo() - n, MARGEN_BIEN * (1.0 - 0.35 * inestable))


## Lo que vale un toque. Si no se puede fallar, el malo es bueno y el reloj va a donde debía estar.
func _vale(calidad: int, pulso_: float) -> int:
	if calidad != MAL or not no_falla:
		return calidad
	tiempo = pulso_ * periodo()
	return BIEN


func _calificar(error: float, margen: float) -> int:
	if absf(error) <= MARGEN_PERFECTO:
		return PERFECTO
	return BIEN if absf(error) <= margen else MAL


## Qué tan bien saldría apretar ahora mismo.
func ahora() -> int:
	if con_frase():
		return _calificar(tiempo / periodo() - la_frase()[indice][0], MARGEN_BIEN)
	if figura != -1:
		var cuando: float = notas()[indice][0]
		return _calificar(tiempo / periodo() - cuando, MARGEN_BIEN)
	return calidad_de(tiempo if activo() else maxf(0.0, espera_racha))


## Las notas que vienen: [cuánto falta en pulsos, TOCAR o SOLTAR]. En medio de una figura, sólo las suyas.
func proximas() -> Array:
	var res := []
	if con_frase():
		var va := tiempo / periodo()
		for i in range(indice, la_frase().size()):
			res.append([la_frase()[i][0] - va, la_frase()[i][1]])
		res.append([LARGO_FRASE - va, TOCAR])  # todas empiezan igual
		return res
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


## Si hay algo para tocar a tiempo.
func pide() -> bool:
	return (activo() and (figura != -1 or rayo > 0.0 or not completo())) or (not activo() and espera_racha >= 0.0 and not completo())


## La nota que viene: [cuánto falta en pulsos, TOCAR o SOLTAR]. Negativo, ya pasó pero todavía vale.
func la_que_viene() -> Array:
	return proximas()[0] if pide() else [INF, TOCAR]


## De 0 a 1, cuánto va de la nota que se está manteniendo (-1 si no hay).
func mantenido() -> float:
	if con_frase():
		if la_frase()[indice][1] != SOLTAR:
			return -1.0
		var de: float = la_frase()[indice - 1][0]
		return clampf((tiempo / periodo() - de) / (la_frase()[indice][0] - de), 0.0, 1.0)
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
		_pausa -= delta
		if al_toque:
			cargar(limite)
		elif _pausa <= 0.0:
			cargar(MANA_VUELVE * vuelve * delta)
		return
	var medio := periodo() * 0.5
	var antes := floorf(tiempo / medio)
	tiempo += delta
	if floorf(tiempo / medio) > antes:
		pulso.emit(posmod(int(floorf(tiempo / medio)), 2) == 0)
	if rayo > 0.0:
		if not al_toque:
			cargar(-(RAYO_GASTA + RAYO_GASTA_MAS * rayo) * (0.5 if _fino else 1.0) * delta)
		if sin_fin and limite > 0 and mana <= 0.0 and not al_toque:
			_crecer_mana()
		if limite > 0 and mana <= 0.0 and not al_toque:
			_apagar(true)
		elif not con_frase():
			_seguir_prendido(delta)
		elif tiempo / periodo() > la_frase()[indice][0] + MARGEN_BIEN:  # dejó pasar una
			if no_falla:
				tiempo = (la_frase()[indice][0] + MARGEN_BIEN) * periodo()
			else:
				_errar(true)
		return
	if figura != -1:
		var n: Array = notas()[indice]
		if tiempo / periodo() > n[0] + MARGEN_BIEN and no_falla:  # lo espera
			tiempo = (n[0] + MARGEN_BIEN) * periodo()
		elif tiempo / periodo() > n[0] + MARGEN_BIEN:
			_fallar("No soltaste a tiempo" if n[1] == SOLTAR else "Se te pasó")
	elif tiempo > periodo() * (PULSOS_DE_ESPERA + MARGEN_BIEN):
		if modo == Poderes.MANTENIDO and completo():  # no podía seguir tocando
			_apagar(true)
		elif no_falla:
			tiempo -= periodo()
		else:
			_fallar("Se te fue de las manos")


func _apagar(sin_mana: bool) -> void:
	cortar()
	apagado.emit(sin_mana)


## Lo que le pasa solo, sin que nadie toque. En todas las máquinas.
func _derivar(delta: float) -> void:
	if rayo <= 0.0 or con_frase():
		return
	var callado := tiempo / periodo() > 1.0 + MARGEN_BIEN
	if callado:
		_fino = false
	var va: float = _regla("solo") - (_regla("baja") if callado else 0.0)
	if va != 0.0:
		_crecer(clampf(rayo + va * delta, 0.1, RAYO_TOPE))
	var sube: Array = _regla("sube", [0.0, 0.0])
	inestable = clampf(inestable + (sube[0] + sube[1] * rayo) * delta, 0.0, 1.0)


func _seguir_prendido(delta: float) -> void:
	_derivar(delta)
	if no_falla:
		inestable = minf(inestable, 0.95)
	if rayo < 0.6:
		_apagar(false)
	elif inestable >= 1.0:
		_fallar("Se te descontroló")
	elif _regla("limite", false) and tiempo > periodo() * (PULSOS_DE_ESPERA + MARGEN_BIEN):
		if no_falla:
			tiempo -= periodo()
		else:
			_fallar("Se te fue de las manos")


## Un toque con algo prendido. Con otro ataque, en vez de alimentarlo, se lo mezcla.
func _tocar_prendido(poder: int) -> void:
	if not Poderes.se_mezcla(cadena, poder):
		no_va.emit(poder)
		return
	var calidad := _vale(calidad_de(tiempo), 1.0)
	if calidad == MAL:
		_fino = false
		if _regla("limite", false):
			_fallar("Muy pronto" if tiempo < periodo() else "A destiempo")
			return
		inestable += _regla("salto")
		if inestable >= 1.0:
			_fallar("Se te descontroló")
			return
		flojo.emit()
		_crecer(rayo - _regla("error"))
		if rayo < 0.6:
			_apagar(false)
		return
	tiempo -= maxf(1.0, roundf(tiempo / periodo())) * periodo()
	_fino = calidad == PERFECTO
	nota.emit(poder, calidad, 0)
	inestable = maxf(0.0, inestable - _regla("calma") * (1.4 if _fino else 1.0))
	if poder == cadena[0]:
		_crecer(minf(RAYO_TOPE, rayo + _regla("suma") * (1.4 if _fino else 1.0)))
		inestable = minf(0.95, inestable + _regla("paso") * (0.6 if _fino else 1.0))  # acertar nunca explota
	elif completo():
		seco.emit()
	else:
		_gastar()
		cadena.append(poder)
		calidades.append(calidad)
		cerrada.emit(poder, calidad)


func _prender(poder: int) -> void:
	cadena.append(poder)
	calidades.append(BIEN)
	rayo = 1.0
	frase = 0
	indice = 1  # la primera es la que lo prendió
	_vueltas = 0
	_errados = 0
	_fino = false
	_apretada = poder
	nota.emit(poder, BIEN, 0)
	cerrada.emit(poder, BIEN)


## Cambia la fuerza sin mover de lugar el pulso que viene.
func _crecer(hasta: float) -> void:
	var antes := periodo()
	rayo = maxf(0.1, hasta)
	tiempo *= periodo() / antes


func _seguir_frase() -> void:
	indice += 1
	if indice < la_frase().size():
		return
	tiempo -= LARGO_FRASE * periodo()
	var antes := periodo()
	_vueltas += 1
	tiempo *= periodo() / antes
	var nivel := 0
	for i in SUBE.size():
		if rayo >= SUBE[i]:
			nivel = i
	frase = nivel * 2 + _vueltas % 2
	indice = 0


## De 0 a 1, qué tan cerca está de explotarle.
func calor() -> float:
	if con_frase():
		return _errados / float(ERRORES)
	if _regla("limite", false):
		return clampf((tiempo / periodo() - 1.2) / 2.0, 0.0, 1.0)
	return inestable


## Una nota bien tocada: con el elemento del rayo lo alimenta; con otro ataque, se lo mezcla.
func _acertar(poder: int, calidad: int) -> void:
	_errados = 0
	_fino = calidad == PERFECTO
	nota.emit(poder, calidad, 0)
	if poder == cadena[0]:
		_crecer(minf(RAYO_TOPE, rayo + (0.3 if calidad == PERFECTO else 0.2)))
	elif completo():
		seco.emit()
	else:
		_gastar()
		cadena.append(poder)
		calidades.append(calidad)
		cerrada.emit(poder, calidad)
	_seguir_frase()


## `sigue`: si esa nota ya pasó, o si todavía la puede tocar.
func _errar(sigue: bool) -> void:
	_errados += 1
	_fino = false
	if _errados >= ERRORES:
		_fallar("Se te descontroló")
		return
	flojo.emit()
	_crecer(maxf(1.0, rayo - 0.6))
	if not sigue:
		return
	# Si era una que se mantiene, se pierde entera.
	if la_frase()[indice][1] == TOCAR and indice + 1 < la_frase().size() and la_frase()[indice + 1][1] == SOLTAR:
		_seguir_frase()
	_seguir_frase()


func _tocar_rayo(poder: int) -> void:
	if not Poderes.se_mezcla(cadena, poder):
		no_va.emit(poder)
		return
	if la_frase()[indice][1] == SOLTAR:  # está sosteniendo otra
		return
	var calidad := _vale(ahora(), la_frase()[indice][0])
	if calidad == MAL:
		_errar(false)
		return
	_apretada = poder
	_acertar(poder, calidad)


func presionar(poder: int) -> void:
	if rayo > 0.0 and not con_frase():
		_tocar_prendido(poder)
		return
	if rayo > 0.0:
		_tocar_rayo(poder)
		return
	if figura != -1:
		if poder != figura:
			if not no_falla:
				_fallar("Tecla equivocada")
		elif notas()[indice][1] == TOCAR:
			_juzgar()
		return
	if not Poderes.se_mezcla(cadena, poder):
		no_va.emit(poder)  # no castiga: la cadena sigue esperando
		return
	if completo():
		seco.emit()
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
	else:
		var contra := poder == Poderes.VIENTO and Experimentos.de_bolas() and Experimentos.valor(Experimentos.PROYECTILES, Experimentos.VIENTO) == Experimentos.CONTRATIEMPO
		if contra:  # en el medio de dos pulsos, uno por hueco, y el pulso sigue como venía
			var medio := maxf(floorf(tiempo / periodo()) + 0.5, _contra + 1.0)
			calidad = _vale(_calificar(tiempo / periodo() - medio, MARGEN_BIEN), medio)
			_contra = medio
		else:
			calidad = _vale(calidad_de(tiempo), 1.0)
		if calidad == MAL:
			_fallar("Muy pronto" if tiempo < periodo() else "A destiempo")
			return
		if not contra:
			# El pulso manda, no el dedo: así el ritmo no se corre.
			tiempo -= maxf(1.0, roundf(tiempo / periodo())) * periodo()
			_contra = -1.0
	_gastar()
	if cadena.is_empty():
		modo = variante(poder)
		if modo == Poderes.RAYO_SEGUIDO or Poderes.SOSTENIDOS.has(modo):
			_prender(poder)
			return
	figura = poder
	indice = 0
	_puntos = [calidad]
	nota.emit(poder, calidad, 0)
	if notas().is_empty():
		_completar(0.0)


## Un compañero suma un eslabón. Lo pagó con su maná, y vale lo que le salió a él.
func sumar_ajeno(poder: int, calidad: int) -> void:
	var n := roundf(tiempo / periodo())
	if n >= 1.0:
		tiempo -= n * periodo()
		_contra = -1.0
	suma += 1.6 if calidad == PERFECTO else 1.0
	ajenos.append(cadena.size())
	cadena.append(poder)
	calidades.append(calidad)
	cerrada.emit(poder, calidad)


## Los dos tocaron lo mismo a la vez: el último eslabón vale doble.
func reforzar() -> void:
	suma += 1.6
	calidades[-1] = PERFECTO
	ajenos.append(cadena.size() - 1)


func soltar(poder: int) -> void:
	if rayo > 0.0:
		if con_frase() and poder == _apretada and la_frase()[indice][1] == SOLTAR:
			var calidad := _vale(ahora(), la_frase()[indice][0])
			if calidad == MAL:
				_errar(true)
			else:
				_acertar(poder, calidad)
		return
	if figura == -1 or poder != figura:
		return
	if notas()[indice][1] == SOLTAR:
		_juzgar()


func _juzgar() -> void:
	var calidad := _vale(ahora(), notas()[indice][0])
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
	if calidad == PERFECTO:
		cargar(0.5)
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
	if rayo > 0.0 and not con_frase():  # el clic lo corta, y nada más; a ritmo, sigue la racha
		var sigue := ahora() != MAL
		var iba := racha
		_apagar(false)
		if sigue:
			racha = iba
			espera_racha = 0.0
		return
	if rayo > 0.0:  # el clic lo termina: descarga todo en la punta, y mejor si cae en una nota
		var bien := ahora()
		var todo := cadena.duplicate()
		var fuerza_: float = rayo * aumento * [0.5, 1.0, 1.35][bien]
		racha = racha if bien != MAL else 0
		_vaciar()
		espera_racha = 0.0 if bien != MAL else -1.0
		lanzado.emit(todo, fuerza_, bien, false, Poderes.RAYO_SEGUIDO)
		return
	if figura != -1 and no_falla:  # la termina por él
		_puntos.append(BIEN)
		_completar(notas()[-1][0] * periodo())
	if cadena.is_empty():
		_fallar("No la cerraste")
		return
	var abierta := figura != -1
	var calidad := MAL if abierta else _vale(calidad_de(tiempo), 1.0)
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
	ajenos.clear()
	_contra = -1.0
	extra = 0
	cargar(0.0)
	_pausa = MANA_PAUSA
	modo = Poderes.TOQUE
	rayo = 0.0
	inestable = 0.0
	cadena.clear()
	calidades.clear()
	figura = -1
	indice = 0
	suma = 0.0
	tiempo = 0.0
