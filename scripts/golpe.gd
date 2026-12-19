class_name Golpe
extends RefCounted
## Un golpe de un hechizo, con lo que cada elemento le cambió. Acá están todos los números de la
## proporción: la cantidad del primero da tamaño y daño; la de los demás, cuánto modifican.

var cadena: Array = []  # sus eslabones
var forma := -1  # el primero; -1 si no tiene (una pifia: todo modifica)
var potencia := 1.0
var _c: Array[int] = []


static func con(eslabones: Array, fuerza: float, sin_forma := false) -> Golpe:
	var g := Golpe.new()
	g.cadena = eslabones
	g.forma = -1 if sin_forma else int(eslabones[0])
	g.potencia = fuerza
	g._c = Poderes.contar(eslabones)
	return g


## `factor`: lo que vale cada eslabón según qué tan bien se tocó.
static func de(eslabones: Array, factor: float) -> Golpe:
	return con(eslabones, factor * eslabones.count(eslabones[0]))


func mod(poder: int) -> int:
	return 0 if poder == forma else _c[poder]


func tiene_mods() -> bool:
	return cadena.any(func(p: int) -> bool: return p != forma)


func copias() -> int:
	return mini(25, 1 + mod(Poderes.ECO))


## Con más copias cada una es más débil, pero entre todas suman más.
static func reparto(cuantas: int) -> float:
	return (1.0 + 0.4 * (cuantas - 1)) / cuantas


func rapidez() -> float:
	return 16.0 * (1.0 + 0.9 * mod(Poderes.VIENTO)) / (1.0 + 0.15 * mod(Poderes.PIEDRA))


## Cuántos cuerpos atraviesa: por pesado, o por ir tan rápido que ni se entera.
func atraviesa() -> int:
	return mod(Poderes.PIEDRA) + maxi(0, mod(Poderes.VIENTO) - 4)


func radio() -> float:
	return minf(11.0, 1.2 + 0.5 * potencia)


func dano() -> float:
	return 21.0 * pow(potencia, 1.08) * (1.0 + 0.3 * mod(Poderes.PIEDRA)) / (1.0 + 0.05 * mod(Poderes.VIENTO))


func quema() -> float:
	return 1.8 * mod(Poderes.FUEGO) + (1.5 if forma == Poderes.FUEGO else 0.0)


func frio() -> float:
	return 0.36 * mod(Poderes.HIELO)
