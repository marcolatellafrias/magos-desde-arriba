class_name Muestrario
extends Node3D
## Las ramas Efectos y Males: todo a la vista, parado en filas, con su nombre y nada que se gaste.
##   Efectos  del 1 al 9 le tirás un elemento a la figura que señalás, sin ritmo, y ves qué cambia.
##   Males    un clic en una figura te lo pone; otro, te lo saca. La pila de agua se lleva lo malo.

const MEDIO := Vector3(0, 0, 10.4)
const FILAS := [-4.3, -0.7, 2.9]

var males := false
var figuras: Array[Maniqui] = []


## Una figura en la que se hace clic, para tener lo mismo que ella.
class Toque extends Usable:
	var cual := 0

	func _ready() -> void:
		alcance = 40.0
		blanco = 1.3

	func usar() -> void:
		Juego.actual.mago.alternar_mal(cual)


## Se lleva las enfermedades y las maldiciones de los que están cerca.
class Pila extends Usable:
	func _ready() -> void:
		alcance = 2.0
		blanco = 1.4
		_chocar(0.7, 1.0)
		_pieza(Efectos.cono(0.4, 0.3, 0.7), Color(0.5, 0.5, 0.53), Vector3(0, 0.35, 0), "piedra")
		_pieza(Efectos.cono(0.45, 0.85, 0.35), Color(0.55, 0.55, 0.58), Vector3(0, 0.85, 0), "piedra")
		_pieza(Efectos.cono(0.72, 0.72, 0.03), Color(0.35, 0.6, 0.75), Vector3(0, 1.02, 0))

	func usar() -> void:
		var j := Juego.actual
		j.efectos.chispas(global_position + Vector3.UP * 1.1, Color(0.6, 0.85, 1.0), 40, 5.0, 0.16, Vector3.UP)
		j.sonidos.tocar("chof", 1.4, -3.0)
		for m: Mago in j.magos.values():
			if m.global_position.distance_to(global_position) < 6.0:
				m.limpiar_males()


func _ready() -> void:
	position = MEDIO
	var cuantos := Males.LISTA.size() if males else Estados.LISTA.size()
	for k in cuantos:
		var m := Maniqui.new()
		m.numero = k
		m.casa = _lugar(k)
		if males:
			m.mal = k
			var t := Toque.new()
			t.cual = k
			add_child(t)
			t.position = m.casa - MEDIO
		else:
			m.de_base = Estados.LISTA.keys()[k]
		figuras.append(m)
		add_child(m)
		m.global_position = m.casa
		m.rotation.y = PI
	if males:
		var p := Pila.new()
		add_child(p)
		p.position = Vector3(8.6, 0, FILAS[2])


func _lugar(k: int) -> Vector3:
	if males:
		return MEDIO + Vector3(-4.3 + 3.5 * (k % 4), 0.05, FILAS[floori(k / 4.0)])
	return MEDIO + Vector3((k % 7 - 3) * 2.7, 0.05, -2.6 if k < 7 else 1.9)


func adentro(m: Mago) -> bool:
	return absf(m.global_position.x) < 11.0 and absf(m.global_position.z - MEDIO.z) < 8.0


## A quién señala el cursor.
func en(punto: Vector3) -> Maniqui:
	var mejor: Maniqui = null
	var menos := 1.9
	for m in figuras:
		var d := ((m.global_position + Vector3(0, 0, -0.5) - punto) * Vector3(1, 0, 1)).length()
		if d < menos and not m.muerto:
			menos = d
			mejor = m
	return mejor


## Del 1 al 9. Sin ritmo: es para mirar qué hace.
func tirar(lugar: int) -> void:
	var j := Juego.actual
	var m := en(j.cursor())
	if males or m == null or j.mago.muerto or lugar >= Estados.ELEMENTOS.size():
		j.mago.negar()
		return
	j.mago.pose = 1.3
	j.pedir("muestra", [m.numero, Estados.ELEMENTOS[lugar], j.mago.mano()])


## Le llega un elemento a una figura; si viene de algún lado, primero vuela.
func llega(d: Array) -> void:
	if d[0] >= figuras.size():
		return
	var m := figuras[d[0]]
	if d.size() < 3:
		m.llega(d[1])
		return
	var bola := Efectos.nucleo(d[1], 0.3)
	add_child(bola)
	var desde: Vector3 = d[2]
	var t := bola.create_tween()
	t.tween_method(func(u: float) -> void: bola.global_position = desde.lerp(m.global_position + Vector3.UP, u) + Vector3.UP * sin(u * PI) * 0.8, 0.0, 1.0, 0.28)
	t.tween_callback(func() -> void:
		bola.queue_free()
		Juego.actual.sonidos.tocar("golpe", 1.4, -8.0)
		m.llega(d[1]))


# --- Los carteles ------------------------------------------------------------

func dibujar(h: Hud) -> void:
	var j := Juego.actual
	var mira := en(j.cursor())
	for m in figuras:
		var p := j.camara.unproject_position(m.casa + Vector3(0, 0, 0.75))
		if males:
			var d: Dictionary = Males.LISTA[m.mal]
			if j.mago.males.has(m.mal):
				h.draw_rect(Rect2(p + Vector2(-74, -3), Vector2(148, 42)), Color(Males.COLORES[d.clase], 0.28))
			h._centrado(p + Vector2(0, 13), d.nombre, 16, (Males.COLORES[d.clase] as Color).lerp(Color.WHITE, 0.6 if m == mira else 0.0))
			h._centrado(p + Vector2(0, 31), d.dice, 13, Color(1, 1, 1, 0.85))
			continue
		var color := Color.WHITE
		var nombre := "Sano"
		if m.estado != "":
			color = Estados.LISTA[m.estado].color
			nombre = Estados.LISTA[m.estado].nombre
		h._centrado(p + Vector2(0, 13), nombre, 16, color.lerp(Color.WHITE, 0.6 if m == mira else 0.0))
		if m.dicho_hace < 2.5:
			h._centrado(p + Vector2(0, 31), m.dicho, 13, Color(1, 1, 1, clampf((2.5 - m.dicho_hace) * 2.0, 0, 1)))
		else:  # los elementos que le cambian algo
			var con: Array = (Estados.DEJA if m.estado == "" else Estados.LISTA[m.estado].con).keys()
			for i in con.size():
				Barra.signo(h, p + Vector2((i - (con.size() - 1) / 2.0) * 22.0, 28), 7.0, con[i], Poderes.COLORES[con[i]], 1.8, true)
	if males:
		for c in 3:
			var p := j.camara.unproject_position(MEDIO + Vector3(-8.2, 0, FILAS[c]))
			h._centrado(p, Males.CLASES[c], 19, Males.COLORES[c])
			h._centrado(p + Vector2(0, 18), Males.COMO[c], 12, Color(1, 1, 1, 0.65))
		h._centrado(j.camara.unproject_position(MEDIO + Vector3(8.6, 0, FILAS[2] + 1.0)) + Vector2(0, 8), "se lleva lo malo", 13, Color(0.7, 0.88, 1.0))
	elif mira != null and mira.estado != "":
		var e: Dictionary = Estados.LISTA[mira.estado]
		var dice: String = e.dice
		for k: int in e.con:
			dice += "\n%s: %s" % [Poderes.NOMBRES[k], e.con[k][2]]
		var p := j.camara.unproject_position(mira.casa + Vector3.UP * 2.1)
		Tarjeta.dibujar(h, Rect2(p - Vector2(20, 0), Vector2(40, 70)), Rect2(Vector2.ZERO, h.size), e.nombre, "Efecto", dice)
