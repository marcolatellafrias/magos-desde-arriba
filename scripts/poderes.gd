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
enum { TOQUE, MANTENIDO, RAYO_SEGUIDO, ZONA_TRANQUILA, ZONA_ACELERA, ZONA_LIMITE, RAYO_TRANQUILO, RAYO_A_TU_PASO, RAYO_SALVAJE, RAYO_LIMITE }  # el modo de la cadena: con qué variante empezó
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
	FUEGO: {
		ZONA_TRANQUILA: "zona tranquila", ZONA_ACELERA: "zona que acelera", ZONA_LIMITE: "zona al límite",
		RAYO_TRANQUILO: "rayo tranquilo", RAYO_A_TU_PASO: "rayo a tu paso", RAYO_SALVAJE: "rayo salvaje",
		RAYO_LIMITE: "rayo al límite", RAYO_SEGUIDO: "rayo por frases"},
	VIDA: {MANTENIDO: "cura alrededor"}}
## Lo que las distingue, para el menú.
const DETALLE := {FUEGO: {
	TOQUE: "acelera; esperar o errar explota",
	ZONA_TRANQUILA: "ritmo parejo; si parás, se achica",
	ZONA_ACELERA: "cada vez más rápida; si parás, se achica",
	ZONA_LIMITE: "acelera; esperar o errar explota",
	RAYO_TRANQUILO: "ritmo parejo; nunca explota",
	RAYO_A_TU_PASO: "cada toque, más fuerte e inestable; si parás, sigue igual",
	RAYO_SALVAJE: "crece solo; los toques lo calman",
	RAYO_LIMITE: "acelera; esperar o errar explota",
	RAYO_SEGUIDO: "seguís la frase; tres errores y explota"}}
## Las reglas de lo que se prende con un toque y se sigue tocando al pulso. Cada una dice qué pasa
## al acertar, al no tocar y al tocar mal; lo que no está, no pasa.
##   suma: fuerza por acierto · acelera: cuánto se acorta el pulso por punto de fuerza
##   baja: fuerza que pierde por segundo sin tocar · error: fuerza que pierde por tocar mal
##   limite: como la bola, esperar tres pulsos o tocar mal explota
##   solo: fuerza que gana sola por segundo. De 0 a 1, y en 1 explota: paso, inestable por acierto;
##   salto, por error; sube, por segundo [fijo, por punto de fuerza]; calma, lo que saca un acierto
const SOSTENIDOS := {
	ZONA_TRANQUILA: {"zona": true, "suma": 0.4, "baja": 0.35, "error": 0.7},
	ZONA_ACELERA: {"zona": true, "suma": 0.5, "acelera": 0.035, "baja": 0.35, "error": 1.0},
	ZONA_LIMITE: {"zona": true, "suma": 0.6, "acelera": 0.04, "limite": true},
	RAYO_TRANQUILO: {"suma": 0.35, "error": 0.7},
	RAYO_A_TU_PASO: {"suma": 0.5, "acelera": 0.035, "paso": 0.055, "salto": 0.25},
	RAYO_SALVAJE: {"acelera": 0.03, "solo": 0.35, "sube": [0.10, 0.025], "calma": 0.25, "salto": 0.2},
	RAYO_LIMITE: {"suma": 0.6, "acelera": 0.04, "limite": true}}
const SUMADO := ["quema y se contagia", "más veloz", "dobla al cursor", "salta a uno más", "pesa y atraviesa", "un doble más", "más duran", "más ancha", "más dura", "más vida", "encandila", "deja clavado", "un muerto más", "más grande"]
## Lo que cada ataque le suma a un soldado.
const AL_ESPIRITU := {FUEGO: "espada que quema", VIENTO: "más rápido", TELEQUINESIS: "ataca donde apuntás", RAYO: "su golpe salta", PIEDRA: "más duro y pesado", LUZ: "su golpe encandila", PLANTA: "su golpe deja clavado"}
const FORMA := ["bola", "ráfaga", "agarre", "rayo", "roca", "doble", "puertas", "pared", "tiempo", "vida", "haz", "raíces", "muertos", "soldado"]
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


static func es_zona(modo: int) -> bool:
	return SOSTENIDOS.has(modo) and SOSTENIDOS[modo].has("zona")


static func dice(p: int, modo: int) -> String:
	return SOLO[p] if modo == TOQUE else VARIANTES[p][modo]


## Parte la cadena en golpes. Lo que se sostiene es uno solo.
static func golpes(cadena: Array, modo := TOQUE) -> Array:
	if modo != TOQUE:
		return [cadena]
	var res := []
	if Experimentos.de_bolas():  # cada fuego que no sigue a otro es una bola más; el viento va con la última
		for p: int in cadena:
			if res.is_empty() or (p != VIENTO and res[-1][-1] != p):
				res.append([p])
			else:
				res[-1].append(p)
		return res
	for p: int in cadena:
		if res.is_empty() or (p == cadena[0] and res[-1][-1] != p):
			res.append([p])
		else:
			res[-1].append(p)
	return res


## Un golpe en palabras: «bola 3 · veloz 2».
static func leer(golpe: Array, modo := TOQUE, fuerza := 0) -> String:
	var c := contar(golpe)
	var partes := PackedStringArray(["%s %d" % [FORMA[golpe[0]] if modo == TOQUE else dice(golpe[0], modo), fuerza if fuerza > 0 else c[golpe[0]]]])
	for p in ATAQUES:
		if p != golpe[0] and c[p] > 0:
			partes.append("%s %d" % [EFECTO[p], c[p]])
	return " · ".join(partes)
