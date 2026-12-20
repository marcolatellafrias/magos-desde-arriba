class_name Mochila
## Lo que llevo encima: lo puesto y la cuadrícula. Es de esta máquina; a los demás les llega sólo
## cómo me veo (`ropa`) y el bastón. Dura mientras el juego esté abierto.

const COLUMNAS := 6
const FILAS := 7
const MANA := 3  # sin nada puesto
const SIN_BASTON := 1.0 / 1.3  # los aros van más rápido

static var puesto := {"baston": {"t": "baston1", "n": 1}, "cabeza": {"t": "sombrero0", "n": 1}, "tunica": {"t": "tunica0", "n": 1}, "botas": {"t": "botas0", "n": 1}, "anillo": {}, "collar": {}}
## Cada cosa guardada: {"item", "x", "y"}. Arranca con algo para probar las dos estaciones.
static var guardado: Array[Dictionary] = []
static var _empezo := false
static var en_cuerpo: Array = []  # lo que se quedó con mi cuerpo: cada cosa con su lugar
static var sin_tope := false  # para probar: los círculos de maná no se terminan
static var al_toque := false  # para probar: se recargan de golpe


## Cada vez que se arma la arena.
static func empezar(prueba: bool) -> void:
	if _empezo:
		if not en_cuerpo.is_empty():  # se rearmó la arena conmigo caído
			recuperar(en_cuerpo)
		if puesto.baston.is_empty() and not guardado.any(func(g: Dictionary) -> bool: return Items.de(g.item).clase == Items.BASTON):
			puesto.baston = Items.nuevo("baston0")  # quedó tirado en la arena de antes
			avisar()
		return
	_empezo = true
	sin_tope = prueba or Opciones.sin_tope
	al_toque = prueba or Opciones.recarga
	for i: Dictionary in [Items.nuevo("menta", 2), Items.nuevo("hongo", 2), Items.nuevo("ala"), Items.nuevo("rama", 2), Items.nuevo("hierro", 2), Items.nuevo("ambar"), Items.nuevo("curar", 3, 2), Items.nuevo("fuerza", 2, 2), Items.nuevo("calma", 2, 2), Items.nuevo("revivir", 1, 2), Items.nuevo("bomba", 2, 2), Items.nuevo("mana", 2, 2), Items.nuevo("tiara")]:
		agregar(i)


static func ropa() -> Array:
	return [puesto.tunica.get("t", "tunica0"), puesto.botas.get("t", "botas0"), puesto.cabeza.get("t", "")]


## Me morí: todo lo que llevaba queda con el cuerpo. Primero lo puesto.
static func entregar() -> Array:
	var res := []
	for lugar: String in puesto:
		if not puesto[lugar].is_empty():
			res.append(puesto[lugar].merged({"lugar": lugar}))
			puesto[lugar] = {}
	for g in guardado:
		res.append(g.item.merged({"x": g.x, "y": g.y}))
	guardado.clear()
	en_cuerpo = res
	avisar()
	return res


## Vuelvo: lo que quedaba en el cuerpo, donde estaba.
static func recuperar(cosas: Array) -> void:
	en_cuerpo = []
	for c: Dictionary in cosas:
		var item := Items.limpio(c)
		if c.has("lugar") and puesto[c.lugar].is_empty():
			puesto[c.lugar] = item
		elif not (c.has("x") and poner_en(item, c.x, c.y)):
			agregar(item)
	avisar()


# --- La cuadrícula -----------------------------------------------------------

static func en(x: int, y: int) -> Dictionary:
	for g in guardado:
		if Rect2i(Vector2i(g.x, g.y), Items.tamano(g.item.t)).has_point(Vector2i(x, y)):
			return g
	return {}


static func entra(tipo: String, x: int, y: int) -> bool:
	var r := Rect2i(Vector2i(x, y), Items.tamano(tipo))
	if not Rect2i(0, 0, COLUMNAS, FILAS).encloses(r):
		return false
	return guardado.all(func(g: Dictionary) -> bool: return not r.intersects(Rect2i(Vector2i(g.x, g.y), Items.tamano(g.item.t))))


static func lugar_para(tipo: String) -> Vector2i:
	for y in FILAS:
		for x in COLUMNAS:
			if entra(tipo, x, y):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


static func hay_lugar(item: Dictionary) -> bool:
	return lugar_para(item.t).x >= 0 or guardado.any(func(g: Dictionary) -> bool: return Items.se_apila(g.item, item) and g.item.n + item.n <= Items.PILA)


## Lo guarda donde entre: primero, con los iguales.
static func agregar(item: Dictionary) -> bool:
	for g in guardado:
		if Items.se_apila(g.item, item) and g.item.n + item.n <= Items.PILA:
			g.item.n += item.n
			return true
	var l := lugar_para(item.t)
	if l.x < 0:
		return false
	guardado.append({"item": item.duplicate(), "x": l.x, "y": l.y})
	return true


## Lo deja en ese casillero. Si ahí hay uno igual, los junta.
static func poner_en(item: Dictionary, x: int, y: int) -> bool:
	var hay := en(x, y)
	if not hay.is_empty() and Items.se_apila(hay.item, item) and hay.item.n + item.n <= Items.PILA:
		hay.item.n += item.n
		return true
	if not entra(item.t, x, y):
		return false
	guardado.append({"item": item, "x": x, "y": y})
	return true


static func sacar(g: Dictionary) -> void:
	for i in guardado.size():
		if is_same(guardado[i], g):
			guardado.remove_at(i)
			return


static func cuantos(tipo: String) -> int:
	var n := 0
	for g in guardado:
		if g.item.t == tipo:
			n += g.item.n
	return n


static func alcanza(lleva: Dictionary) -> bool:
	return lleva.keys().all(func(t: String) -> bool: return cuantos(t) >= lleva[t])


static func gastar(lleva: Dictionary) -> bool:
	if not alcanza(lleva):
		return false
	for t: String in lleva:
		for i: int in lleva[t]:
			for g in guardado:
				if g.item.t == t:
					gastar_uno(g)
					break
	return true


static func gastar_uno(g: Dictionary) -> void:
	g.item.n -= 1
	if g.item.n <= 0:
		sacar(g)


## La mejor que tengo de esa poción.
static func pocion(tipo: String) -> Dictionary:
	var mejor := {}
	for g in guardado:
		if g.item.t == tipo and (mejor.is_empty() or g.item.q > mejor.item.q):
			mejor = g
	return mejor


# --- Lo puesto ---------------------------------------------------------------

## Se lo pone y devuelve lo que tenía antes ({} si nada).
static func vestir(item: Dictionary) -> Dictionary:
	var lugar: String = Items.LUGARES[Items.de(item).clase]
	var antes: Dictionary = puesto[lugar]
	puesto[lugar] = item
	avisar()
	return antes


## Los demás ven qué bastón llevo y cómo estoy vestido.
static func avisar() -> void:
	Red.elegir(Experimentos.gemas_mias(), -1 if puesto.baston.is_empty() else Items.de(puesto.baston).cual, ropa())


## Cuánto maná entra.
static func mana() -> int:
	var n := MANA
	for i: Dictionary in puesto.values():
		if not i.is_empty():
			n += Items.de(i).get("mana", 0)
	return n


## Cuánto se estira el pulso con lo que llevo.
static func ritmo() -> float:
	return factor("ritmo_propio") * (SIN_BASTON if puesto.baston.is_empty() else 1.0)


## Si lo puedo juntar: entra en la cuadrícula, o es un bastón y tengo la mano vacía.
static func puedo_juntar(item: Dictionary) -> bool:
	return hay_lugar(item) or (puesto.baston.is_empty() and Items.de(item).clase == Items.BASTON)


static func juntar(item: Dictionary) -> bool:
	if puesto.baston.is_empty() and Items.de(item).clase == Items.BASTON:
		vestir(item)
		return true
	return agregar(item)


static func _dato(cual: String, si_no: Variant) -> Array:
	var res := []
	for i: Dictionary in puesto.values():
		if not i.is_empty() and Items.de(i).has(cual):
			res.append(Items.de(i)[cual])
	return res if not res.is_empty() else [si_no]


static func factor(cual: String) -> float:
	var f := 1.0
	for x: float in _dato(cual, 1.0):
		f *= x
	return f


static func tiene(cual: String) -> bool:
	return _dato(cual, false)[0] is float or _dato(cual, false)[0] == true


## Cuánto más pega un hechizo que empieza con ese elemento.
static func potencia(elemento: int) -> float:
	var f: float = 1.0 + 0.08 * puesto.baston.get("m", 0)
	for i: Dictionary in puesto.values():
		if not i.is_empty() and Items.de(i).has("potencia") and Items.de(i).get("elemento", elemento) == elemento:
			f *= Items.de(i).potencia
	return f
