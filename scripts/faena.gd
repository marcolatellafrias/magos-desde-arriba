class_name Faena
extends RefCounted
## El minijuego del caldero y del yunque, sin dibujos: cada ingrediente tiene su ritmo, y hay que
## tocarlos uno atrás del otro con una sola tecla. Errar no corta: baja la calidad de lo que sale.

signal nota(calidad: int, cual: int)
signal pulso(fuerte: bool)
signal termino(calidad: int)  # 0 salió mal, 1 floja, 2 buena, 3 perfecta

const PERIODO := {"caldero": 0.8, "yunque": 0.68}
const ENTRADA := 3.0  # pulsos antes de la primera nota
const CORTES := [0.4, 0.68, 0.88]  # desde cuánto es floja, buena y perfecta

var notas: Array[Dictionary] = []  # {"t": en qué pulso, "que": TOCAR o SOLTAR, "cual": qué ingrediente, "fue": -1 o la calidad}
var ingredientes: Array[String] = []
var va := 0
var tiempo := 0.0
var periodo := 0.8
var apretado := false
var lista := false
var no_falla := false  # para probar: te espera, y todo toque cuenta como bueno


func _init(estacion: String, lleva: Dictionary) -> void:
	periodo = PERIODO[estacion]
	var t := ENTRADA
	for tipo: String in lleva:
		for i: int in lleva[tipo]:
			ingredientes.append(tipo)
			var suyas: Array = [[0.0, Conjuro.TOCAR]] + Items.TIPOS[tipo].ritmo
			for s: Array in suyas:
				notas.append({"t": t + s[0], "que": s[1], "cual": ingredientes.size() - 1, "fue": -1})
			t = ceilf(notas[-1].t) + 1.0


func ahora() -> float:
	return tiempo / periodo


func avanzar(delta: float) -> void:
	if lista:
		return
	var antes := floorf(ahora() * 2.0)
	tiempo += delta
	if no_falla and va < notas.size():
		tiempo = minf(tiempo, (notas[va].t + Conjuro.MARGEN_BIEN) * periodo)
	var ya := floorf(ahora() * 2.0)
	if ya > antes:
		pulso.emit(int(ya) % 2 == 0)
	if va < notas.size():
		if ahora() > notas[va].t + Conjuro.MARGEN_BIEN:
			_juzgar(Conjuro.MAL)
	elif ahora() > notas[-1].t + 0.8:
		lista = true
		termino.emit(calidad())


func apretar() -> void:
	apretado = true
	if va < notas.size() and notas[va].que == Conjuro.TOCAR:
		_probar()


func soltar() -> void:
	if not apretado:
		return
	apretado = false
	if va < notas.size() and notas[va].que == Conjuro.SOLTAR:
		_probar()


func _probar() -> void:
	var error := absf(ahora() - notas[va].t)
	if error > 0.5 and notas[va].que == Conjuro.TOCAR:
		return  # demasiado antes: no cuenta
	_juzgar(Conjuro.PERFECTO if error <= Conjuro.MARGEN_PERFECTO else (Conjuro.BIEN if error <= Conjuro.MARGEN_BIEN else Conjuro.MAL))


func _juzgar(c: int) -> void:
	if no_falla:
		c = maxi(c, Conjuro.BIEN)
	notas[va].fue = c
	va += 1
	nota.emit(c, va - 1)


func calidad() -> int:
	return calidad_de(notas)


static func calidad_de(cuales: Array[Dictionary]) -> int:
	var p := 0.0
	for n in cuales:
		p += [0.0, 0.0, 0.7, 1.0][n.fue + 1] / cuales.size()
	var c := 0
	for corte: float in CORTES:
		c += int(p >= corte)
	return c
