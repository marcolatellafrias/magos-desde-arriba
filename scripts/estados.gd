class_name Estados
## Los efectos que se le pueden poner a alguien, y qué les hace cada elemento. Es la única tabla: lo que
## se ve en la rama Efectos (carteles, reacciones) sale de acá. Todavía no manda en el resto del juego.
## Cada reacción: elemento -> [cómo queda ("" es sano), qué más pasa, qué se lee].

const F := Poderes.FUEGO
const H := Poderes.HIELO
const R := Poderes.RAYO
const V := Poderes.VIENTO
const P := Poderes.PIEDRA
const L := Poderes.LUZ
const N := Poderes.PLANTA
const T := Poderes.TIEMPO
const C := Poderes.VIDA

## Lo que se puede tirar en la rama, del 1 al 9.
const ELEMENTOS := [F, H, R, V, P, L, N, T, C]
## Cómo deja cada uno al que está sano.
const DEJA := {F: "llamas", H: "frio", R: "electrocutado", L: "encandilado", N: "raices", T: "lento"}

const LISTA := {
	"llamas": {"nombre": "En llamas", "color": Color(1, 0.5, 0.2), "dice": "Pierde vida.",
		"con": {H: ["mojado", "vapor", "se apaga"], V: ["llamas", "contagia", "prende a los de al lado"], C: ["", "", "se apaga"]}},
	"mojado": {"nombre": "Mojado", "color": Color(0.4, 0.65, 1.0), "dice": "Lo próximo le pega distinto.",
		"con": {F: ["", "vapor", "se seca"], H: ["congelado", "", "se congela de una"], R: ["electrocutado", "contagia", "le pasa a los de al lado"], V: ["", "", "se seca"]}},
	"frio": {"nombre": "Con frío", "color": Color(0.7, 0.9, 1.0), "dice": "Camina lento.",
		"con": {F: ["", "vapor", "entra en calor"], H: ["congelado", "", "se congela"]}},
	"congelado": {"nombre": "Congelado", "color": Color(0.6, 0.85, 1.0), "dice": "No hace nada.",
		"con": {F: ["mojado", "vapor", "se derrite"], P: ["", "quiebra", "se quiebra"]}},
	"piedra": {"nombre": "Hecho piedra", "color": Color(0.72, 0.7, 0.66), "dice": "No hace nada, ni le duele.",
		"con": {P: ["", "quiebra", "se parte"], C: ["", "", "vuelve a ser de carne"]}},
	"raices": {"nombre": "Enraizado", "color": Color(0.5, 0.8, 0.3), "dice": "No camina, pero ataca.",
		"con": {F: ["llamas", "", "las raíces arden"], H: ["", "", "se secan"]}},
	"electrocutado": {"nombre": "Electrocutado", "color": Color(0.5, 0.8, 1.0), "dice": "Tiembla: no hace nada.",
		"con": {P: ["", "", "se va a tierra"], T: ["cargado", "", "queda con chispas"]}},
	"cargado": {"nombre": "Con chispas", "color": Color(0.6, 0.75, 1.0), "dice": "El próximo golpe salta.",
		"con": {R: ["electrocutado", "", "se electrocuta"], F: ["", "salta", "salta al de al lado"], V: ["", "salta", "salta al de al lado"], P: ["", "", "se va a tierra"]}},
	"encandilado": {"nombre": "Encandilado", "color": Color(1, 0.96, 0.75), "dice": "No ve a quién pegarle.",
		"con": {C: ["", "", "vuelve a ver"]}},
	"lento": {"nombre": "Lento", "color": Color(1.0, 0.82, 0.3), "dice": "Vive a un tercio.",
		"con": {T: ["", "", "recupera su tiempo"], R: ["", "", "se despierta"]}},
	"veneno": {"nombre": "Envenenado", "color": Color(0.55, 0.85, 0.2), "dice": "Pierde vida de a poco.",
		"con": {F: ["", "estalla", "el gas estalla"], V: ["veneno", "contagia", "la nube va a los de al lado"], C: ["", "", "se cura"]}},
	"sangrando": {"nombre": "Sangrando", "color": Color(0.9, 0.2, 0.2), "dice": "Pierde vida al caminar.",
		"con": {F: ["", "vapor", "se cierra la herida"], H: ["", "", "se corta la sangre"], C: ["", "", "se cura"]}},
	"apurado": {"nombre": "Apurado", "color": Items.TIPOS.prisa.color, "dice": "Más rápido.",
		"con": {H: ["", "", "se calma"], T: ["", "", "se calma"]}},
	"furioso": {"nombre": "Furioso", "color": Items.TIPOS.fuerza.color, "dice": "Pega más, y a cualquiera.",
		"con": {H: ["", "", "se enfría"], L: ["encandilado", "", "queda ciego"]}}}


## Qué pasa si a uno así le llega ese elemento; vacío, nada.
static func pasa(estado: String, elemento: int) -> Array:
	if estado == "":
		return [DEJA[elemento], "", LISTA[DEJA[elemento]].nombre.to_lower()] if DEJA.has(elemento) else []
	return LISTA[estado].con.get(elemento, [])
