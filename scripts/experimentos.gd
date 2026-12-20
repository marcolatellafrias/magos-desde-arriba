class_name Experimentos
## Las ramas: cada una es una idea para probar, con sus elementos, sus reglas y sus perillas, adentro
## del mismo juego. Se eligen con la X. Para agregar una: un renglón en LISTA, y preguntar por ella
## donde cambie una regla. En línea vale la del que abrió la partida.

enum { COMPLETO, PROYECTILES, DUO, RUINAS, REVIVIR, HERRERIA, POCIONES, PERGAMINOS, EFECTOS, MALES, TIMING }
## Las perillas de cada una, en orden: F1, F2…
enum { PESO, ALCANCE, AL_PEGAR, VIENTO }  # de Proyectiles; valen en todas menos la completa
enum { ENTRE_DOS, SI_ERRA, APRENDIZ }  # de Dúo
enum { ELEMENTOS, SI_FALLAN, RITMO, AYUDANTE, ESTILO }  # de Ruinas
enum { ALTAR, SANGRE, VUELVE, CAMARA }  # de Revivir
enum { DEBIL, GANADO }
enum { TIEMPO }  # de Pergaminos
enum { CALDERO, DESAFIO }  # de Pociones
enum { FORMA, VELOCIDAD, AYUDA }  # de Timing
enum { SE_METE, POR_TURNOS, JUNTOS, SOLO_AYUDAS }
enum { TOQUE, CONTRATIEMPO, MANTENER }

const LISTA := [
	{"nombre": "Completo", "que": "todos los elementos, con sus variantes", "gemas": [], "perillas": []},
	{"nombre": "Proyectiles", "que": "cómo vuelan las bolas, y qué les pasa al pegar", "gemas": [Poderes.FUEGO, Poderes.VIENTO], "perillas": [
		["Peso", [["grande, lenta", "cada fuego la agranda y la frena"], ["no pesa", "todas van igual de rápido"]]],
		["Alcance", [["por tiempo", "vive lo mismo: la veloz llega más lejos"], ["misma distancia", "todas llegan igual de lejos"], ["sin límite", "hasta chocar"]]],
		["Al pegar", [["se debilita", "pasa por tantos como fuegos tenga, y se achica"], ["explota", "en el primero"], ["veloz atraviesa", "la rápida pasa a todos; la lenta explota"], ["veloz se quiebra", "la rápida se parte en pedazos; la lenta explota"]]],
		["Viento", [["un toque", "como el fuego"], ["a contratiempo", "entre pulso y pulso: no te quita tiempo"], ["mantener", "un pulso apretado"]]]]},
	{"nombre": "Dúo", "que": "castear con tu compañero: acercate al que está casteando", "gemas": [Poderes.FUEGO, Poderes.VIENTO, Poderes.TIEMPO], "perillas": [
		["Modo", [["se mete", "suma a tu cadena, en tu mismo pulso"], ["por turnos", "un eslabón cada uno"], ["juntos", "los dos lo mismo a la vez: vale más"], ["sólo ayudas", "no se mete: te da tiempo"]]],
		["Si erra", [["no suma", "ese toque se pierde"], ["se corta", "explota para los dos"]]],
		["Aprendiz", [["no erra", "para probar solo"], ["a veces erra", "uno de cada ocho"]]]]},
	{"nombre": "Ruinas", "que": "cada piedra tiene un signo: tocá ese elemento a tiempo; el círculo, cualquiera, pero uno solo", "gemas": [Poderes.FUEGO, Poderes.VIENTO, Poderes.TIEMPO], "perillas": [
		["Tenés", [["todo", "los tres elementos: podés solo"], ["te falta uno", "el tiempo lo tiene tu compañero"]]],
		["Si erran", [["se sella", "no da nada, para ninguno"], ["de nuevo", "vuelve a empezar"], ["sigue", "da menos por cada error"]]],
		["Ritmo", [["parejo", "siempre igual"], ["se acelera", "cada vez más rápido, hasta el final"], ["sin apuro", "la bola espera: sólo importa el orden"]]],
		["Aprendiz", [["no erra", "para probar solo"], ["a veces erra", "una de cada doce"]]],
		["Estilo", [["estelas", "lajas paradas con una inscripción"], ["braseros", "cuencos con un fuego bajo"], ["ídolos", "cabezas de piedra"], ["losas", "grabadas en el piso"]]]]},
	{"nombre": "Altar", "que": "un diagrama en el piso, y la sangre que se acaba; cualquiera lo puede hacer, solo o con otros", "gemas": [Poderes.FUEGO, Poderes.VIENTO, Poderes.TIEMPO], "perillas": [
		["Dibujo", [["a mano", "dibujás los sellos con el mouse"], ["de memoria", "se ve una vez, se borra, y lo repetís"], ["espejo", "se ve una mitad, y hacés la otra"], ["gira", "el piso da vueltas mientras dibujás"],
			["3, 4, 5", "mantené cada lado, soltá en la punta"], ["sin repetir", "quemá todas las líneas, una sola vez"]]],
		["Sangre", [["justa", "la que hay, para los tres sellos"], ["con cuencos", "hay menos, y el dibujo pasa por cuencos que la reponen"]]],
		["Vuelve", [["débil", "peor que al nacer: menos vida, maná y paso"], ["sin lo ganado", "pierde lo que había mejorado; nunca menos que al nacer"]]],
		["Cámara", [["de frente", "adentro del altar sube, y lo ves derecho"], ["inclinada", "como siempre"]]]]},
	{"nombre": "Herrería", "que": "sin ventana: clic en lo que querés hacer, y a martillar con espacio o clic", "gemas": [Poderes.FUEGO, Poderes.VIENTO, Poderes.TIEMPO], "perillas": []},
	{"nombre": "Pociones", "que": "arrastrá las cosas de tu inventario al caldero, como dice la receta", "gemas": [Poderes.FUEGO, Poderes.VIENTO, Poderes.TIEMPO], "perillas": [
		["Caldero", [["arrastrar", "desde el inventario"], ["muestras", "el de antes: clic en las muestras de alrededor"]]],
		["Desafío", [["a tiempo", "entre una cosa y otra, los hervores que dice la receta"], ["revolver", "con todo adentro, seguí la burbuja con el clic apretado"], ["elementos", "con todo adentro, tocá lo que pide el caldo"]]]]},
	{"nombre": "Pergaminos", "que": "del 1 al 4 se abre uno: dibujalo con el clic, sin dejar de caminar, y con otro clic sale", "gemas": [Poderes.FUEGO, Poderes.VIENTO, Poderes.TIEMPO], "perillas": [
		["Tiempo", [["se quema", "si no llegás, se pierde"], ["no se quema", "para practicar el dibujo"]]]]},
	{"nombre": "Efectos", "que": "todos a la vista y no se gastan: señalá uno y tirale un elemento, del 1 al 9", "gemas": [Poderes.FUEGO, Poderes.VIENTO, Poderes.TIEMPO], "perillas": []},
	{"nombre": "Males", "que": "enfermedades, maldiciones y bendiciones: clic en una y la tenés; otra vez, y se va", "gemas": [Poderes.FUEGO, Poderes.VIENTO, Poderes.TIEMPO], "perillas": []},
	{"nombre": "Timing", "que": "otras formas de mostrar cuándo tocar: fuego, un toque; rayo, tres; viento, se mantiene", "gemas": [Poderes.FUEGO, Poderes.RAYO, Poderes.VIENTO], "perillas": [
		["Forma", [["barra", "arriba tuyo: las zonas quietas, y una raya que las recorre"], ["corre", "la raya quieta, y las zonas vienen"], ["en el mouse", "la misma pista, alrededor del cursor"], ["en el piso", "hacia donde apuntás"],
			["los costados", "sube por los bordes de la pantalla, y se prenden en el momento justo"], ["el círculo", "el de siempre, para comparar"]]],
		["Ritmo", [["normal", "acelera con la cadena"], ["lento", "casi la mitad"], ["rápido", "casi el doble"]]],
		["Ayuda", [["siempre", "se ve todo el tiempo"], ["se va sola", "se borra de lo que ya te sale, y vuelve si errás"]]]]}]

static var puesto := COMPLETO
static var valores := {}  # rama -> [en qué posición está cada perilla]
static var _ajenos := {}  # las del que abrió la partida, si no soy yo
static var _mias: Array[int] = []  # los elementos elegidos, mientras hay una rama puesta


## La magia de bolas que salen de a una. La usan todas menos la completa y Timing, que quiere ritmos distintos.
static func de_bolas() -> bool:
	return puesto not in [COMPLETO, TIMING]


static func valor(rama: int, perilla: int) -> int:
	var de: Array = (_ajenos if not _ajenos.is_empty() else valores).get(rama, [])
	return clampi(de[perilla], 0, LISTA[rama].perillas[perilla][1].size() - 1) if perilla < de.size() else 0


static func mover(perilla: int, paso: int) -> void:
	var todas: Array = LISTA[puesto].perillas
	var va := []
	for i in todas.size():
		va.append(valor(puesto, i))
	va[perilla] = posmod(va[perilla] + paso, todas[perilla][1].size())
	valores[puesto] = va


## Si solo hace falta alguien al lado.
static func con_companero() -> bool:
	return puesto in [DUO, RUINAS, REVIVIR, MALES]


static func poner(cual: int) -> void:
	if puesto == COMPLETO:
		_mias.assign(Mago.gemas)
	puesto = clampi(cual, 0, LISTA.size() - 1)
	Mago.gemas.assign(_mias if puesto == COMPLETO else LISTA[puesto].gemas)


## Lo que el que abrió les cuenta a los demás.
static func foto() -> Array:
	return [puesto, valores]


static func copiar(f: Array) -> void:
	_ajenos = f[1] if not f[1].is_empty() else {-1: []}
	poner(f[0])


## Vuelvo a jugar con lo mío.
static func soltar_ajenos() -> void:
	_ajenos = {}


## Los elementos que eligió el jugador, sin importar la rama.
static func gemas_mias() -> Array:
	return Mago.gemas.duplicate() if puesto == COMPLETO else _mias.duplicate()


static func elegir_gemas(g: Array) -> void:
	if puesto == COMPLETO:
		Mago.gemas.assign(g)
	else:
		_mias.assign(g)
