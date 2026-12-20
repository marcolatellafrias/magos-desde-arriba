class_name Items
## Todo lo que se puede llevar encima: qué es, cuánto ocupa, qué hace y cómo se ve.
## Un ítem suelto es un diccionario {"t": cuál, "n": cuántos, "q": calidad de la poción, "m": mejora del bastón}.
## Uno nuevo se agrega en TIPOS; si tiene una forma nueva, también en `modelo`.

enum { INGREDIENTE, POCION, BASTON, TUNICA, BOTAS, ANILLO, COLLAR }
const CLASES := ["Ingrediente", "Poción", "Bastón", "Túnica", "Botas", "Anillo", "Collar"]
const LUGARES := {BASTON: "baston", TUNICA: "tunica", BOTAS: "botas", ANILLO: "anillo", COLLAR: "collar"}
const CALIDADES := ["", "floja", "buena", "perfecta"]
const MEJORA_MAXIMA := 9
const PILA := 20  # cuántos iguales entran en un lugar

const T := Conjuro.TOCAR
const S := Conjuro.SOLTAR

## Los ingredientes tienen su ritmo, como los elementos: es lo que se toca al prepararlos.
const TIPOS := {
	# yuyos y partes de bichos
	"menta": {"nombre": "Menta de cripta", "clase": INGREDIENTE, "forma": "yuyo", "color": Color(0.35, 0.75, 0.5), "flor": Color(0.8, 1.0, 0.9), "dice": "Crece donde no da el sol. Refresca hasta a los muertos.", "ritmo": []},
	"luna": {"nombre": "Yuyo de luna", "clase": INGREDIENTE, "forma": "yuyo", "color": Color(0.4, 0.45, 0.75), "flor": Color(0.7, 0.5, 1.0), "dice": "Abre de noche y se acuerda de todo.", "ritmo": [[1.0, S]]},
	"hongo": {"nombre": "Hongo farol", "clase": INGREDIENTE, "forma": "hongo", "color": Color(1.0, 0.6, 0.2), "dice": "Alumbra un poco. No comer crudo.", "ritmo": [[0.5, T]]},
	"mandragora": {"nombre": "Raíz gritona", "clase": INGREDIENTE, "forma": "raiz", "color": Color(0.62, 0.46, 0.28), "dice": "Grita cuando la cortás. Tiene razón.", "ritmo": [[0.5, T], [1.5, S]]},
	"ojo": {"nombre": "Ojo de brujo", "clase": INGREDIENTE, "forma": "ojo", "color": Color(0.55, 0.15, 0.6), "dice": "Te sigue con la mirada.", "ritmo": [[1.0, T]]},
	"ala": {"nombre": "Ala de murciélago", "clase": INGREDIENTE, "forma": "ala", "color": Color(0.3, 0.2, 0.3), "dice": "Todavía aletea si la soplás.", "ritmo": [[0.5, T], [1.0, T]]},
	"colmillo": {"nombre": "Colmillo de duende", "clase": INGREDIENTE, "forma": "colmillo", "color": Color(0.92, 0.88, 0.72), "dice": "Chiquito, pero muerde.", "ritmo": []},
	"cuerno": {"nombre": "Cuerno de ogro", "clase": INGREDIENTE, "forma": "cuerno", "color": Color(0.45, 0.36, 0.28), "dice": "Pesa más de lo que parece.", "ritmo": [[2.0, S]]},
	"ceniza": {"nombre": "Ceniza tibia", "clase": INGREDIENTE, "forma": "polvo", "color": Color(0.4, 0.36, 0.36), "flor": Color(1.0, 0.4, 0.1), "dice": "Nunca se termina de enfriar.", "ritmo": [[0.5, T]]},
	"hueso": {"nombre": "Polvo de hueso", "clase": INGREDIENTE, "forma": "polvo", "color": Color(0.88, 0.85, 0.76), "flor": Color(1, 1, 1), "dice": "Mejor no preguntar de quién.", "ritmo": [[1.0, T]]},
	# para la herrería
	"rama": {"nombre": "Rama de roble", "clase": INGREDIENTE, "forma": "rama", "color": Color(0.42, 0.28, 0.16), "dice": "Derecha y seca. Sirve para un bastón.", "ritmo": []},
	"hierro": {"nombre": "Lingote de hierro", "clase": INGREDIENTE, "forma": "lingote", "color": Color(0.6, 0.63, 0.68), "dice": "Pide martillo.", "ritmo": [[0.5, T]]},
	"ambar": {"nombre": "Ámbar vivo", "clase": INGREDIENTE, "forma": "cristal", "color": Color(1.0, 0.65, 0.15), "dice": "Adentro se mueve algo.", "ritmo": [[1.0, S]]},
	# pociones
	"curar": {"nombre": "Poción de vida", "clase": POCION, "forma": "frasco", "color": Color(0.9, 0.15, 0.2), "dice": "Te cura %d.", "valores": [35, 60, 100]},
	"revivir": {"nombre": "Poción de vuelta", "clase": POCION, "forma": "frasco", "color": Color(0.65, 1.0, 0.25), "dice": "Al lado de un caído: lo levanta con %d de vida.", "valores": [30, 60, 100]},
	"prisa": {"nombre": "Poción de prisa", "clase": POCION, "forma": "frasco", "color": Color(0.5, 1.0, 0.85), "dice": "Corrés una vez y media más rápido, %d s.", "valores": [10, 18, 30]},
	"fuerza": {"nombre": "Poción de furia", "clase": POCION, "forma": "frasco", "color": Color(0.8, 0.2, 0.75), "dice": "Tus hechizos pegan la mitad más, %d s.", "valores": [10, 18, 30]},
	"calma": {"nombre": "Poción de calma", "clase": POCION, "forma": "frasco", "color": Color(1.0, 0.85, 0.35), "dice": "El pulso va más lento, %d s.", "valores": [10, 18, 30]},
	"bomba": {"nombre": "Bomba de fuego", "clase": POCION, "forma": "frasco", "color": Color(1.0, 0.3, 0.05), "dice": "Se tira al cursor: explota como %d de fuego.", "valores": [2, 4, 6]},
	# bastones: el orden es el de Baston.LISTA
	"baston0": {"nombre": "Ramita", "clase": BASTON, "forma": "baston", "cual": 0, "dice": "Entra una gema."},
	"baston1": {"nombre": "Vara de roble", "clase": BASTON, "forma": "baston", "cual": 1, "dice": "Entran dos gemas."},
	"baston2": {"nombre": "Cayado", "clase": BASTON, "forma": "baston", "cual": 2, "dice": "Entran tres gemas."},
	"baston3": {"nombre": "Bastón antiguo", "clase": BASTON, "forma": "baston", "cual": 3, "dice": "Entran cuatro gemas."},
	# ropa: la de siempre no da nada
	"tunica0": {"nombre": "Túnica de aprendiz", "clase": TUNICA, "forma": "tunica", "color": Color(0.4, 0.36, 0.72), "dice": "La de siempre."},
	"lana": {"nombre": "Túnica de lana gruesa", "clase": TUNICA, "forma": "tunica", "color": Color(0.72, 0.68, 0.6), "capa": Color(0.45, 0.4, 0.36), "dice": "Te lastiman un cuarto menos.", "defensa": 0.75},
	"salamandra": {"nombre": "Túnica de salamandra", "clase": TUNICA, "forma": "tunica", "color": Color(0.75, 0.2, 0.08), "capa": Color(0.25, 0.1, 0.1), "dice": "No te prendés fuego.", "ignifuga": true},
	"musgo": {"nombre": "Túnica de musgo", "clase": TUNICA, "forma": "tunica", "color": Color(0.28, 0.45, 0.2), "capa": Color(0.2, 0.28, 0.14), "dice": "Te curás solo, también en las rondas.", "regenera": 2.5},
	"botas0": {"nombre": "Botas gastadas", "clase": BOTAS, "forma": "botas", "color": Color(0.36, 0.22, 0.14), "dice": "Las de siempre."},
	"liebre": {"nombre": "Botas de liebre", "clase": BOTAS, "forma": "botas", "color": Color(0.85, 0.75, 0.6), "dice": "Caminás un 25% más rápido.", "rapidez": 1.25},
	"plomo": {"nombre": "Botas de plomo", "clase": BOTAS, "forma": "botas", "color": Color(0.35, 0.38, 0.45), "dice": "Te empujan la mitad. Caminás un 10% más lento.", "rapidez": 0.9, "empuje": 0.5},
	"brasa": {"nombre": "Anillo de brasa", "clase": ANILLO, "forma": "anillo", "color": Color(1.0, 0.35, 0.1), "dice": "Lo que empieza con fuego pega un 35% más.", "elemento": Poderes.FUEGO, "potencia": 1.35},
	"tormenta": {"nombre": "Anillo de tormenta", "clase": ANILLO, "forma": "anillo", "color": Color(0.4, 0.75, 1.0), "dice": "Lo que empieza con rayo pega un 35% más.", "elemento": Poderes.RAYO, "potencia": 1.35},
	"cobre": {"nombre": "Anillo de cobre", "clase": ANILLO, "forma": "anillo", "color": Color(0.8, 0.5, 0.3), "dice": "Todo pega un 12% más.", "potencia": 1.12},
	"perdon": {"nombre": "Collar del perdón", "clase": COLLAR, "forma": "collar", "color": Color(0.9, 0.9, 1.0), "dice": "Cada 20 s te perdona una pifia: no explota.", "perdona": 20.0},
	"muelas": {"nombre": "Collar de muelas", "clase": COLLAR, "forma": "collar", "color": Color(0.95, 0.9, 0.7), "dice": "Todo pega un 12% más.", "potencia": 1.12}}

const POCIONES := ["curar", "revivir", "prisa", "fuerza", "calma", "bomba"]  # las teclas 1 a 6

## Lo que se puede hacer en cada estación. `mejora` es para el bastón que llevás puesto.
const RECETAS := {
	"caldero": [
		{"sale": "curar", "lleva": {"menta": 1, "hongo": 1}},
		{"sale": "prisa", "lleva": {"ala": 1, "menta": 1}},
		{"sale": "fuerza", "lleva": {"colmillo": 2, "hongo": 1}},
		{"sale": "calma", "lleva": {"luna": 1, "ojo": 1}},
		{"sale": "bomba", "lleva": {"ceniza": 2, "colmillo": 1}},
		{"sale": "revivir", "lleva": {"mandragora": 1, "luna": 1, "hueso": 1}}],
	"yunque": [
		{"sale": "mejora", "lleva": {"hierro": 2, "ambar": 1}},
		{"sale": "baston1", "lleva": {"rama": 3, "hierro": 1}},
		{"sale": "baston2", "lleva": {"rama": 3, "hierro": 2, "ambar": 1}},
		{"sale": "baston3", "lleva": {"rama": 3, "hierro": 2, "ambar": 1, "cuerno": 1}},
		{"sale": "brasa", "lleva": {"hierro": 2, "ceniza": 2}},
		{"sale": "cobre", "lleva": {"hierro": 2, "hueso": 1}}]}

const COMUNES := ["menta", "menta", "hongo", "hongo", "luna", "ala", "colmillo", "ceniza", "hueso", "mandragora", "ojo", "rama", "rama", "rama", "hierro", "hierro", "ambar"]
const RAROS := ["lana", "salamandra", "musgo", "liebre", "plomo", "brasa", "tormenta", "cobre", "perdon", "muelas", "baston1", "baston3"]
const DE_BICHO := [["colmillo", "menta", "rama"], ["ojo", "luna", "ala"], ["cuerno", "hierro", "ambar"]]  # duende, brujo, ogro

static var _azar := RandomNumberGenerator.new()  # aparte, para no mover el azar del juego


static func nuevo(tipo: String, n := 1, q := 0) -> Dictionary:
	var i := {"t": tipo, "n": n}
	if q > 0:
		i["q"] = q
	return i


static func de(item: Dictionary) -> Dictionary:
	return TIPOS[item.t]


static func vale(item: Variant) -> bool:
	return item is Dictionary and TIPOS.has(item.get("t", ""))


static func nombre(item: Dictionary) -> String:
	var res: String = de(item).nombre
	if item.get("m", 0) > 0:
		res += " +%d" % item.m
	if item.has("q"):
		res += " " + CALIDADES[item.q]
	return res


static func que_hace(item: Dictionary) -> String:
	var d := de(item)
	if d.clase == POCION:
		return d.dice % d.valores[item.get("q", 1) - 1]
	if item.get("m", 0) > 0:
		return d.dice + " Pega un %d%% más." % (8 * item.m)
	return d.dice


static func tamano(tipo: String) -> Vector2i:
	match TIPOS[tipo].clase:
		BASTON: return Vector2i(1, 3)
		TUNICA, BOTAS: return Vector2i(2, 2)
	return Vector2i.ONE


static func se_apila(a: Dictionary, b: Dictionary) -> bool:
	return a.t == b.t and a.get("q", 0) == b.get("q", 0) and de(a).clase in [INGREDIENTE, POCION]


## Lo que sale de un cofre.
static func botin() -> Array:
	var res := []
	for i in _azar.randi_range(3, 5):
		res.append(nuevo(COMUNES[_azar.randi() % COMUNES.size()]))
	if _azar.randf() < 0.5:
		res.append(nuevo(RAROS[_azar.randi() % RAROS.size()]))
	if _azar.randf() < 0.3:
		res.append(nuevo(POCIONES[_azar.randi() % POCIONES.size()], 1, 1))
	return res


## Lo que deja un bicho, o nada.
static func de_bicho(tipo: int) -> Dictionary:
	if tipo >= DE_BICHO.size() or _azar.randf() > [0.3, 0.45, 1.0][tipo]:
		return {}
	var lista: Array = DE_BICHO[tipo]
	return nuevo(lista[0] if _azar.randf() < 0.6 else lista[_azar.randi() % lista.size()])


# --- Cómo se ven -------------------------------------------------------------

## Cada cosa en miniatura, más o menos del tamaño de un metro, con el centro en el medio.
static func modelo(tipo: String) -> Node3D:
	var d: Dictionary = TIPOS[tipo]
	var n := Node3D.new()
	var c: Color = d.get("color", Color.WHITE)
	match d.forma:
		"yuyo":
			for i in 6:
				var a := TAU * i / 6.0
				var hoja := _poner(n, Efectos.cono(0.07, 0.0, 0.62), c.darkened(0.12 * (i % 3)), Vector3(cos(a) * 0.14, -0.05, sin(a) * 0.14))
				hoja.rotation = Vector3(sin(a) * 0.55, 0, -cos(a) * 0.55)
			_poner(n, Efectos.cono(0.025, 0.02, 0.7), c, Vector3(0, 0.02, 0))
			for i in 5:
				var a := TAU * i / 5.0
				_poner(n, Efectos.cono(0.0, 0.07, 0.13), d.flor, Vector3(cos(a) * 0.08, 0.4, sin(a) * 0.08), 0.5)
			_poner(n, Efectos.cono(0.12, 0.1, 0.07), Color(0.5, 0.35, 0.2), Vector3(0, -0.27, 0))
		"hongo":
			for h: Array in [[Vector3(0, 0, 0), 1.0], [Vector3(0.24, -0.14, 0.08), 0.55], [Vector3(-0.18, -0.17, 0.14), 0.42]]:
				var k: float = h[1]
				_poner(n, Efectos.cono(0.09 * k, 0.07 * k, 0.45 * k), Color(0.9, 0.85, 0.72), h[0] + Vector3(0, -0.1 * k, 0))
				_poner(n, Efectos.cono(0.3 * k, 0.1 * k, 0.2 * k), c, h[0] + Vector3(0, 0.2 * k, 0), 0.7)
				_poner(n, Efectos.cono(0.1 * k, 0.0, 0.06 * k), c.lightened(0.3), h[0] + Vector3(0, 0.33 * k, 0), 0.7)
		"raiz":
			_poner(n, Efectos.cono(0.1, 0.2, 0.36), c, Vector3(0, 0.02, 0))
			_poner(n, Efectos.cono(0.2, 0.08, 0.14), c.lightened(0.08), Vector3(0, 0.27, 0))
			for s: float in [-1.0, 1.0]:
				_poner(n, Efectos.cono(0.0, 0.075, 0.34), c.darkened(0.1), Vector3(s * 0.1, -0.28, 0)).rotation.z = s * 0.3
				_poner(n, Efectos.cono(0.0, 0.05, 0.28), c.darkened(0.1), Vector3(s * 0.24, 0.04, 0)).rotation.z = s * 1.1
				_poner(n, Efectos.caja(Vector3(0.05, 0.05, 0.03)), Color(0.1, 0.07, 0.05), Vector3(s * 0.07, 0.14, 0.17))
				_poner(n, Efectos.cono(0.05, 0.0, 0.34), Color(0.3, 0.6, 0.25), Vector3(s * 0.07, 0.46, 0)).rotation.z = -s * 0.4
			_poner(n, Efectos.caja(Vector3(0.08, 0.1, 0.03)), Color(0.1, 0.05, 0.05), Vector3(0, 0.01, 0.16))
		"ojo":
			_bola(n, 0.36, Color(0.93, 0.9, 0.84), Vector3.ZERO)
			_bola(n, 0.19, c, Vector3(0, 0, 0.23), 0.4)
			_bola(n, 0.09, Color(0.03, 0.02, 0.04), Vector3(0, 0, 0.36))
			for i in 4:
				_poner(n, Efectos.cono(0.0, 0.05, 0.3), Color(0.65, 0.12, 0.14), Vector3(-0.1 + 0.07 * i, 0.03 * (i % 2), -0.42)).rotation = Vector3(1.4, 0, 0.3 * (i - 1.5))
		"ala":
			for i in 4:
				var a := -0.2 + i * 0.5
				var hueso := _poner(n, Efectos.cono(0.02, 0.03, 0.8), c.lightened(0.15), Vector3(-0.3, 0.25, 0) + Vector3(sin(a), -cos(a), 0) * 0.4)
				hueso.rotation.z = a
				if i > 0:
					var b := a - 0.25
					var paño := _poner(n, Efectos.cono(0.2, 0.01, 0.66), c, Vector3(-0.3, 0.25, 0) + Vector3(sin(b), -cos(b), 0) * 0.36)
					paño.rotation.z = b
					paño.scale.z = 0.08
		"colmillo", "cuerno":
			var gordo := 0.11 if d.forma == "colmillo" else 0.17
			var lugar := Vector3(-0.12, -0.3, 0)
			for i in 4:
				var a := -0.15 - 0.3 * i
				var dir := Vector3(sin(-a), cos(a), 0)
				_poner(n, Efectos.cono(gordo * (1.0 - i * 0.25), gordo * (0.75 - i * 0.25), 0.25), c.lightened(0.07 * i), lugar + dir * 0.11).rotation.z = a
				lugar += dir * 0.2
			_poner(n, Efectos.cono(gordo * 1.12, gordo * 1.12, 0.08), Color(0.6, 0.15, 0.13) if d.forma == "colmillo" else c.darkened(0.4), Vector3(-0.12, -0.32, 0))
		"polvo":
			_poner(n, Efectos.cono(0.2, 0.38, 0.2), Color(0.42, 0.28, 0.18), Vector3(0, -0.18, 0))
			_poner(n, Efectos.cono(0.34, 0.03, 0.26), c, Vector3(0, 0.05, 0))
			for i in 4:
				_poner(n, Efectos.caja(Vector3.ONE * 0.05), d.flor, Vector3(cos(i * 1.7) * 0.18, 0.06 + 0.02 * i, sin(i * 1.7) * 0.18), 1.0)
		"rama":
			var palo := _poner(n, Efectos.cono(0.07, 0.045, 1.05), c, Vector3.ZERO)
			palo.rotation.z = -0.6
			_poner(n, Efectos.cono(0.04, 0.015, 0.36), c.darkened(0.1), Vector3(0.0, 0.2, 0)).rotation.z = 0.5
			_poner(n, Efectos.cono(0.0, 0.1, 0.16), Color(0.4, 0.6, 0.25), Vector3(-0.1, 0.42, 0)).rotation.z = 3.6
		"lingote":
			for p: Array in [[Vector3(0, -0.12, -0.14), 0.0], [Vector3(0, -0.12, 0.16), 0.08], [Vector3(0.02, 0.07, 0.0), -0.05]]:
				var b := _poner(n, Efectos.cono(0.16, 0.12, 0.17), c.darkened(0.1 - p[1]), p[0])
				b.scale = Vector3(2.4, 1.0, 1.0)
		"cristal":
			for p: Array in [[Vector3(0, 0, 0), 0.17, 0.7, 0.0], [Vector3(0.2, -0.12, 0.05), 0.11, 0.42, -0.35], [Vector3(-0.17, -0.14, 0.04), 0.1, 0.36, 0.4]]:
				_poner(n, Efectos.cono(p[1] * 0.8, p[1], p[2] * 0.6), c, p[0], 0.5).rotation.z = p[3]
				_poner(n, Efectos.cono(p[1], 0.0, p[2] * 0.35), c.lightened(0.25), p[0] + Vector3(-sin(p[3]), cos(p[3]), 0) * p[2] * 0.47, 0.5).rotation.z = p[3]
		"frasco":
			_poner(n, Efectos.cono(0.2, 0.32, 0.16), c.darkened(0.15), Vector3(0, -0.26, 0), 0.35)
			_poner(n, Efectos.cono(0.32, 0.3, 0.16), c, Vector3(0, -0.1, 0), 0.5)
			_poner(n, Efectos.cono(0.3, 0.09, 0.18), Color(0.8, 0.9, 0.95), Vector3(0, 0.07, 0))
			_poner(n, Efectos.cono(0.085, 0.085, 0.16), Color(0.8, 0.9, 0.95), Vector3(0, 0.23, 0))
			_poner(n, Efectos.cono(0.12, 0.12, 0.04), Color(0.8, 0.62, 0.3), Vector3(0, 0.27, 0))
			_poner(n, Efectos.cono(0.07, 0.085, 0.13), Color(0.55, 0.36, 0.2), Vector3(0, 0.36, 0))
		"baston":
			var b := Baston.new()
			b.armar(d.cual, [])
			b.scale = Vector3(2.6, 1.0, 2.6)  # más gordo que en la mano, para que se lea en chico
			n.add_child(b)
			for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
				(m.material_override as StandardMaterial3D).albedo_color = (m.material_override as StandardMaterial3D).albedo_color.lightened(0.16)
			for i in d.cual + 1:
				var a: float = TAU * i / (d.cual + 1.0) + PI / 2.0
				var fuera := 0.0 if d.cual == 0 else 0.26
				_poner(n, Efectos.cono(0.085, 0.0, 0.14), Color(0.7, 0.85, 1.0), Vector3(cos(a) * fuera, 0.9 + 0.1 * d.cual, sin(a) * fuera), 0.3)
		"tunica":
			_poner(n, Efectos.cono(0.36, 0.2, 0.62), c, Vector3(0, -0.14, 0)).scale.z = 0.6
			_poner(n, Efectos.cono(0.2, 0.25, 0.26), c.lightened(0.05), Vector3(0, 0.28, 0)).scale.z = 0.6
			_poner(n, Efectos.cono(0.22, 0.215, 0.06), Color(0.36, 0.22, 0.14), Vector3(0, 0.15, 0)).scale.z = 0.66
			_poner(n, Efectos.cono(0.375, 0.37, 0.06), Color(0.85, 0.64, 0.24), Vector3(0, -0.42, 0)).scale.z = 0.6
			_poner(n, Efectos.caja(Vector3(0.07, 0.8, 0.03)), Color(0.85, 0.64, 0.24), Vector3(0, -0.02, 0.17)).rotation.x = -0.1
			for s: float in [-1.0, 1.0]:
				_poner(n, Efectos.cono(0.14, 0.08, 0.5), c.darkened(0.08), Vector3(s * 0.34, 0.16, 0)).rotation.z = s * 0.6
		"botas":
			for s: float in [-1.0, 1.0]:
				_poner(n, Efectos.cono(0.12, 0.15, 0.44), c, Vector3(s * 0.2, 0.08, -0.08))
				_poner(n, Efectos.cono(0.175, 0.175, 0.09), c.lightened(0.25), Vector3(s * 0.2, 0.28, -0.08))
				_poner(n, Efectos.caja(Vector3(0.2, 0.15, 0.4)), c.darkened(0.1), Vector3(s * 0.2, -0.19, 0.04))
				_poner(n, Efectos.caja(Vector3(0.22, 0.05, 0.46)), c.darkened(0.45), Vector3(s * 0.2, -0.28, 0.04))
			n.rotation.y = 0.9
		"anillo", "collar":
			var aro := TorusMesh.new()
			var chico: bool = d.forma == "anillo"
			aro.inner_radius = 0.24 if chico else 0.33
			aro.outer_radius = 0.34 if chico else 0.38
			aro.rings = 14
			aro.ring_segments = 5
			var m := _poner(n, aro, Color(0.85, 0.66, 0.28), Vector3(0, -0.08 if chico else 0.1, 0))
			m.rotation.x = PI / 2.0
			_poner(n, Efectos.cono(0.06, 0.13, 0.1), c, Vector3(0, 0.27 if chico else -0.34, 0), 0.8)
			_poner(n, Efectos.cono(0.13, 0.05, 0.08), c.lightened(0.25), Vector3(0, 0.36 if chico else -0.25, 0), 0.8)
	return n


static func _poner(padre: Node3D, malla: Mesh, color: Color, donde: Vector3, brilla := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	var mat := Efectos.mate(color)
	if brilla > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = brilla
	m.material_override = mat
	m.position = donde
	padre.add_child(m)
	return m


static func _bola(padre: Node3D, radio: float, color: Color, donde: Vector3, brilla := 0.0) -> void:
	var b := SphereMesh.new()
	b.radius = radio
	b.height = radio * 2.0
	b.radial_segments = 10
	b.rings = 6
	_poner(padre, b, color, donde, brilla)
