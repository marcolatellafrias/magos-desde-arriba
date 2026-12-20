class_name Golpe
extends RefCounted
## Un golpe de un hechizo, con lo que cada elemento le cambió. Acá están todos los números de la
## proporción: la cantidad del primero da tamaño y daño; la de los demás, cuánto modifican.

var cadena: Array = []  # sus eslabones
var forma := -1  # el primero; -1 si no tiene (una pifia: todo modifica)
var potencia := 1.0
var fuerza := 1.0  # cuántos eslabones pesa, para las muertes y los miembros (ver Muertes)
var _c: Array[int] = []


static func con(eslabones: Array, fuerza: float, sin_forma := false) -> Golpe:
	var g := Golpe.new()
	g.cadena = eslabones
	g.forma = -1 if sin_forma else int(eslabones[0])
	g.potencia = fuerza
	g.fuerza = eslabones.size()
	g._c = Poderes.contar(eslabones)
	return g


## `factor`: lo que vale cada eslabón según qué tan bien se tocó.
static func de(eslabones: Array, factor: float) -> Golpe:
	var g := con(eslabones, factor * eslabones.count(eslabones[0]))
	g.fuerza *= minf(1.0, factor)  # los dobles y las cadenas abiertas valen menos
	return g


func mod(poder: int) -> int:
	return 0 if poder == forma else _c[poder]


## De qué muere el que muere por este golpe.
func muerte() -> int:
	if forma == Poderes.ESPIRITU:  # lo mata la espada, encendida con lo último que le sumaron
		return -1 if cadena[-1] == forma else int(cadena[-1])
	return cadena[0]


## El color de lo que más lo modifica; si nada, el suyo.
func color_mod() -> Color:
	var cual := forma
	for p in Poderes.ATAQUES:
		if mod(p) > 0 and (cual == forma or mod(p) > mod(cual)):
			cual = p
	return Poderes.COLORES[cual]


## Segundos que deja electrocutado.
func descarga() -> float:
	var n := _c[Poderes.RAYO]
	return 0.0 if n == 0 else minf(1.4, 0.4 + 0.15 * n)


## Segundos que encandila: pierde de vista a su blanco.
func ciega() -> float:
	var n := _c[Poderes.LUZ]
	return 0.0 if n == 0 else minf(6.0, 1.0 + 0.6 * n)


## Segundos que queda clavado en el lugar.
func clava() -> float:
	var n := _c[Poderes.PLANTA]
	return 0.0 if n == 0 else minf(6.0, 0.8 + 0.6 * n)


func tiene_mods() -> bool:
	return cadena.any(func(p: int) -> bool: return p != forma)


func rapidez() -> float:
	if es_aire():
		return 22.0
	if Experimentos.de_bolas():
		var pesa := 0.17 if Experimentos.valor(Experimentos.PROYECTILES, Experimentos.PESO) == 0 else 0.0
		return 17.0 * (1.0 + 0.6 * mod(Poderes.VIENTO)) / (1.0 + pesa * (_c[forma] - 1))
	return 16.0 * (1.0 + 0.9 * mod(Poderes.VIENTO)) / (1.0 + 0.15 * mod(Poderes.PIEDRA))


## Cuántos cuerpos atraviesa: por pesado, o por ir tan rápido que ni se entera.
func atraviesa() -> int:
	if es_aire():
		return 99
	if Experimentos.de_bolas():
		match Experimentos.valor(Experimentos.PROYECTILES, Experimentos.AL_PEGAR):
			0:
				return _c[forma] - 1
			2:
				return 99 if es_veloz() else 0
		return 0
	return mod(Poderes.PIEDRA) + maxi(0, mod(Poderes.VIENTO) - 4)


## La bola de aire del bending: empuja, casi no lastima y pasa por todos.
func es_aire() -> bool:
	return forma == Poderes.VIENTO and Experimentos.de_bolas()


func radio() -> float:
	return minf(11.0, 1.2 + 0.5 * potencia)


## Con las bolas: si va más rápido que una bola sin viento.
func es_veloz() -> bool:
	return rapidez() > 18.0


func dano() -> float:
	if es_aire():
		return 4.0 * potencia
	return 21.0 * pow(potencia, 1.08) * (1.0 + 0.3 * mod(Poderes.PIEDRA)) / (1.0 + 0.05 * mod(Poderes.VIENTO))


func quema() -> float:
	return 1.8 * mod(Poderes.FUEGO) + (1.5 if forma == Poderes.FUEGO else 0.0)

