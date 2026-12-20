class_name Poderes
extends RefCounted
## Los elementos, de dos clases. Los ATAQUES se mezclan entre ellos. Las AYUDAS no se mezclan con
## nada: encadenar más de la misma la hace más grande o más larga.
## Cómo se lee una cadena de ataques: el primero da la forma, los demás la modifican, y
## cada vez que se vuelve al primero empieza otro golpe. FFF VV = una grande y rápida;
## FV FV FV = tres chicas y rápidas, una atrás de la otra.
## Un elemento puede tener varias VARIANTES: se elige una tocando su recuadro, y es la que sale
## cuando va primero en la cadena. Así cada una se castea como quiera, sin pisarse con las otras.
## El ESPÍRITU va aparte: sólo puede ir primero, y los ataques que le siguen le encienden la espada.

enum { FUEGO, VIENTO, TELEQUINESIS, RAYO, PIEDRA, ECO, PORTAL, HIELO, TIEMPO, VIDA, LUZ, PLANTA, NECROMANCIA, ESPIRITU }
enum { TOQUE, MANTENIDO, RAYO_SOLO, RAYO_PULSO }  # el modo de la cadena: con qué variante empezó
const CANTIDAD := 14
const ATAQUES := [FUEGO, VIENTO, TELEQUINESIS, RAYO, PIEDRA, LUZ, PLANTA]
const AYUDAS := [ECO, PORTAL, HIELO, TIEMPO, VIDA, NECROMANCIA]
const REPUESTOS := [FUEGO, HIELO, TIEMPO, VIENTO, RAYO, VIDA, PIEDRA, PORTAL, TELEQUINESIS, ECO, LUZ, PLANTA, NECROMANCIA, ESPIRITU]  # en qué orden se reparten

const TECLAS := [KEY_Q, KEY_W, KEY_E, KEY_R]  # los lugares del bastón
const LETRAS := ["Q", "W", "E", "R"]
const NOMBRES := ["Fuego", "Viento", "Telequinesis", "Rayo", "Piedra", "Eco", "Portal", "Hielo", "Tiempo", "Vida", "Luz", "Planta", "Necromancia", "Espíritu"]
const SOLO := ["bola que explota", "ráfaga que empuja", "agarrar y revolear", "cae y electrocuta", "roca que cae", "un doble que te copia", "dos puertas", "pared que corta el paso", "pulso lento al aliado", "cura o revive", "haz que barre", "raíces que agarran", "levanta a los muertos", "soldado fantasma"]
## Las que hay además de la de siempre, que es TOQUE. Una nueva se agrega acá.
const VARIANTES := {
	FUEGO: {MANTENIDO: "anillo que gira", RAYO_SOLO: "rayo que crece solo", RAYO_PULSO: "rayo a ritmo"},
	VIDA: {MANTENIDO: "cura alrededor"}}
const SUMADO := ["quema y se contagia", "más veloz", "dobla al cursor", "salta a uno más", "pesa y atraviesa", "un doble más", "más duran", "más ancha", "más dura", "más vida", "encandila", "deja clavado", "un muerto más", "más grande"]
## Lo que cada ataque le suma a un soldado.
const AL_ESPIRITU := {FUEGO: "espada que quema", VIENTO: "más rápido", TELEQUINESIS: "ataca donde apuntás", RAYO: "su golpe salta", PIEDRA: "más duro y pesado", LUZ: "su golpe encandila", PLANTA: "su golpe deja clavado"}
const FORMA := ["bola", "ráfaga", "agarre", "rayo", "roca", "doble", "puertas", "pared", "tiempo", "vida", "haz", "raíces", "muertos", "soldado"]
const FORMA_VARIANTE := {FUEGO: {MANTENIDO: "anillo", RAYO_SOLO: "rayo", RAYO_PULSO: "rayo"}, VIDA: {MANTENIDO: "cura alrededor"}}
const EFECTO := {FUEGO: "quema", VIENTO: "veloz", TELEQUINESIS: "dobla", RAYO: "salta", PIEDRA: "pesa", LUZ: "encandila", PLANTA: "clava"}
const COLORES := [
	Color(1.0, 0.42, 0.1), Color(0.65, 1.0, 0.85), Color(0.75, 0.4, 1.0),
	Color(0.4, 0.75, 1.0), Color(0.8, 0.62, 0.42), Color(0.95, 0.5, 0.75),
	Color(0.2, 0.9, 0.55), Color(0.8, 0.93, 1.0),
	Color(1.0, 0.82, 0.3), Color(0.65, 1.0, 0.25),
	Color(1.0, 0.96, 0.72), Color(0.3, 0.62, 0.16), Color(0.75, 0.12, 0.28),
	Color(0.38, 0.46, 1.0)]


static func es_ayuda(p: int) -> bool:
	return p in AYUDAS


## Si ese elemento puede seguir esa cadena.
static func se_mezcla(cadena: Array, p: int) -> bool:
	if cadena.is_empty() or p == cadena[0]:
		return true
	if p == ESPIRITU:
		return false
	return not es_ayuda(cadena[0]) and not es_ayuda(p)


## Cuántas veces está cada elemento.
static func contar(cadena: Array) -> Array[int]:
	var c: Array[int] = []
	c.resize(CANTIDAD)
	for p: int in cadena:
		c[p] += 1
	return c


## Los modos que tiene ese elemento, en el orden del menú.
static func modos(p: int) -> Array:
	return [TOQUE] + (VARIANTES[p].keys() if VARIANTES.has(p) else [])


static func dice(p: int, modo: int) -> String:
	return SOLO[p] if modo == TOQUE else VARIANTES[p][modo]


static func es_rayo(modo: int) -> bool:
	return modo == RAYO_SOLO or modo == RAYO_PULSO


## Parte la cadena en golpes. Lo que se sostiene es uno solo.
static func golpes(cadena: Array, modo := TOQUE) -> Array:
	if modo != TOQUE:
		return [cadena]
	var res := []
	for p: int in cadena:
		if res.is_empty() or (p == cadena[0] and res[-1][-1] != p):
			res.append([p])
		else:
			res[-1].append(p)
	return res


## Un golpe en palabras: «bola 3 · veloz 2».
static func leer(golpe: Array, modo := TOQUE, fuerza := 0) -> String:
	var c := contar(golpe)
	var partes := PackedStringArray(["%s %d" % [FORMA[golpe[0]] if modo == TOQUE else FORMA_VARIANTE[golpe[0]][modo], fuerza if fuerza > 0 else c[golpe[0]]]])
	for p in ATAQUES:
		if p != golpe[0] and c[p] > 0:
			partes.append("%s %d" % [EFECTO[p], c[p]])
	return " · ".join(partes)
