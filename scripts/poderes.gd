class_name Poderes
extends RefCounted
## Los poderes. El primero de la cadena decide cómo sale el hechizo; los demás se le suman.

enum { FUEGO, VIENTO, TELEQUINESIS, RAYO, PIEDRA }
const CANTIDAD := 5

const TECLAS := [KEY_Q, KEY_W, KEY_E, KEY_R, KEY_F]
const LETRAS := ["Q", "W", "E", "R", "F"]
const NOMBRES := ["Fuego", "Viento", "Telequinesis", "Rayo", "Piedra"]
const SOLO := ["bola que explota", "ráfaga que empuja", "agarrar y revolear", "descarga al cursor", "roca que cae"]
const SUMADO := ["+ prende fuego", "+ empuja más", "+ guía y chupa", "+ salta a otros", "+ tira esquirlas"]
const COLORES := [
	Color(1.0, 0.42, 0.1), Color(0.65, 1.0, 0.85), Color(0.75, 0.4, 1.0),
	Color(0.4, 0.75, 1.0), Color(0.8, 0.62, 0.42)]


## Cuántas veces está cada poder en la cadena.
static func contar(cadena: Array) -> Array[int]:
	var c: Array[int] = [0, 0, 0, 0, 0]
	for p: int in cadena:
		c[p] += 1
	return c


static func describir(cadena: Array) -> String:
	if cadena.is_empty():
		return ""
	var c := contar(cadena)
	var partes := PackedStringArray()
	var orden: Array = [cadena[0]]
	for p: int in cadena:
		if p not in orden:
			orden.append(p)
	for p: int in orden:
		partes.append(NOMBRES[p] + (" x%d" % c[p] if c[p] > 1 else ""))
	return " + ".join(partes)
