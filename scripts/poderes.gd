class_name Poderes
extends RefCounted
## Los elementos, y cómo se lee una cadena: el primero da la forma, los demás la modifican, y
## cada vez que se vuelve al primero empieza otro golpe. FFF VV = una grande y rápida;
## FV FV FV = tres chicas y rápidas, una atrás de la otra.

enum { FUEGO, VIENTO, TELEQUINESIS, RAYO, PIEDRA, ECO, PORTAL, HIELO }
const CANTIDAD := 8

const TECLAS := [KEY_Q, KEY_W, KEY_E]  # los lugares de la varita
const LETRAS := ["Q", "W", "E"]
const NOMBRES := ["Fuego", "Viento", "Telequinesis", "Rayo", "Piedra", "Eco", "Portal", "Hielo"]
const SOLO := ["bola que explota", "ráfaga que empuja", "agarrar y revolear", "cae donde apuntás", "roca que cae", "un doble que te copia", "dos puertas", "pared que corta el paso"]
const SUMADO := ["quema y se contagia", "más veloz", "dobla al cursor", "salta a uno más", "pesa y atraviesa", "una copia más", "el próximo sale de ahí", "enfría hasta congelar"]
const FORMA := ["bola", "ráfaga", "agarre", "rayo", "roca", "doble", "puertas", "pared"]
const EFECTO := ["quema", "veloz", "dobla", "salta", "pesa", "copias", "portal", "enfría"]
const COLORES := [
	Color(1.0, 0.42, 0.1), Color(0.65, 1.0, 0.85), Color(0.75, 0.4, 1.0),
	Color(0.4, 0.75, 1.0), Color(0.8, 0.62, 0.42), Color(0.95, 0.5, 0.75),
	Color(0.2, 0.9, 0.55), Color(0.8, 0.93, 1.0)]


## Cuántas veces está cada elemento.
static func contar(cadena: Array) -> Array[int]:
	var c: Array[int] = []
	c.resize(CANTIDAD)
	for p: int in cadena:
		c[p] += 1
	return c


## Parte la cadena en golpes.
static func golpes(cadena: Array) -> Array:
	var res := []
	for p: int in cadena:
		if res.is_empty() or (p == cadena[0] and res[-1][-1] != p):
			res.append([p])
		else:
			res[-1].append(p)
	return res


## Un golpe en palabras: «bola 3 · veloz 2».
static func leer(golpe: Array) -> String:
	var c := contar(golpe)
	var partes := PackedStringArray(["%s %d" % [FORMA[golpe[0]], c[golpe[0]]]])
	for p in CANTIDAD:
		if p != golpe[0] and c[p] > 0:
			partes.append("%s %d" % [EFECTO[p], c[p]])
	return " · ".join(partes)
