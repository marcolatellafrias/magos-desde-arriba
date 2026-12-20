class_name Sello
extends Node3D
## Un sello que se dibuja a mano: las líneas que hay que seguir, lo que ya se trazó y cuánto va. Lo usan
## el altar (en el piso, con sangre) y los pergaminos (en el aire, alrededor del mago).

const FIGURAS := 6
const TIZA := Color(0.42, 0.395, 0.35)
const SANGRE := Color(0.78, 0.07, 0.04)
enum { AZUFRE, LUNA, OJO, ANCLA, SERPIENTE, RELOJ }

var grande := 1.0
var tono := SANGRE
var toca := 0.5  # desde qué tan lejos cuenta como pasar por ahí
var afuera := 0.95  # y desde dónde es salirse
var lineas: Array[PackedVector2Array] = []  # lo que hay que dibujar
var muestras := PackedVector2Array()
var cuantas := 0
var fuego_en := Vector2.ZERO  # dónde quedó la llama
var trazos := {}  # "quién:trazo" -> {"puntos", "anchos", "malla"}
var _tocadas := PackedByteArray()
var _guias: Array[MeshInstance3D] = []
var _mats: Array[ShaderMaterial] = []


static func de(figura_: Array[PackedVector2Array], radio: float, color := SANGRE, hueco := TIZA, ancho := 0.3) -> Sello:
	var s := Sello.new()
	s.grande = radio
	s.tono = color
	for l in figura_:
		var mia := PackedVector2Array()
		for p in l:
			mia.append(p * radio)
		s.lineas.append(mia)
		s.muestras.append_array(repartir(mia, 0.22))
		s._guias.append(s.raya(mia, ancho, 0.06, hueco))
		s._mats.append(s._guias[-1].material_override)
	s._tocadas.resize(s.muestras.size())
	s.fuego_en = s.lineas[0][0]
	return s


## Una línea que se llena con "va".
func raya(linea: PackedVector2Array, ancho: float, alto: float, hueco: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = tira(linea, ancho)
	m.position.y = alto
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := Pesebre.tallado(Hoguera.CUALQUIERA)
	mat.set_shader_parameter("tono", tono)
	mat.set_shader_parameter("hueco", hueco)
	m.material_override = mat
	add_child(m)
	return m


func va() -> float:
	return cuantas / float(muestras.size())


func largo() -> float:
	return muestras.size() * 0.22


## Cuánto se tarda en dibujarlo bien, apurado.
func segundos() -> float:
	return 1.0 + largo() / 4.6 + 0.65 * lineas.size()


## Suma puntos a un trazo hecho a mano.
func rayar(cual: String, puntos: PackedVector2Array, ancho: float) -> void:
	if not trazos.has(cual):
		var m := raya(PackedVector2Array([Vector2.ZERO, Vector2(0.01, 0)]), 0.01, 0.07 + 0.0004 * (trazos.size() % 20), tono)
		(m.material_override as ShaderMaterial).set_shader_parameter("va", 2.0)
		trazos[cual] = {"puntos": PackedVector2Array(), "anchos": PackedFloat32Array(), "malla": m}
	var l: Dictionary = trazos[cual]
	var todos: PackedVector2Array = l.puntos
	var anchos: PackedFloat32Array = l.anchos
	for p in puntos:
		if todos.is_empty() or todos[-1].distance_to(p) > 0.02:
			todos.append(p)
			anchos.append(ancho)
	l.puntos = todos
	l.anchos = anchos
	fuego_en = todos[-1]
	if todos.size() == 1:
		todos = PackedVector2Array([todos[0], todos[0] + Vector2(0.01, 0)])
		anchos = PackedFloat32Array([ancho, ancho])
	(l.malla as MeshInstance3D).mesh = tira(todos, ancho, anchos)


## Anota qué partes pasó. Devuelve cuántos metros se salió.
func contar(p: PackedVector2Array) -> float:
	var salio := 0.0
	for i in p.size():
		var a := p[maxi(0, i - 1)]
		var cerca := 99.0
		for k in muestras.size():
			var lejos := muestras[k].distance_to(Geometry2D.get_closest_point_to_segment(muestras[k], a, p[i]))
			cerca = minf(cerca, lejos)
			if lejos < toca and _tocadas[k] == 0:
				_tocadas[k] = 1
				cuantas += 1
		if cerca > afuera:
			salio += a.distance_to(p[i])
	return salio


func pasada(k: int) -> bool:
	return _tocadas[k] == 1


## Los trazos se acomodan y queda perfecto.
func perfecto() -> void:
	for l: Dictionary in trazos.values():
		(l.malla as Node3D).queue_free()
	trazos.clear()
	ver(true)
	for m in _mats:
		m.set_shader_parameter("va", 1.0)


func ver(si: bool) -> void:
	for g in _guias:
		g.visible = si


func vaciar() -> void:
	for m in _mats:
		m.set_shader_parameter("va", 0.0)


## Se dibuja solo, hasta ahí (de 0 a 1).
func solo(u: float) -> void:
	for k in _mats.size():
		var mio := clampf(u * _mats.size() - k, 0.0, 1.0)
		_mats[k].set_shader_parameter("va", mio)
		if mio > 0.0 and mio < 1.0:
			var pts := repartir(lineas[k], 0.1)
			fuego_en = pts[int(mio * (pts.size() - 1))]


# --- Las figuras: líneas en un círculo de radio 1 ----------------------------------

static func _arco(c: Vector2, r: float, desde: float, hasta: float, n := 28) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in n + 1:
		p.append(c + Vector2.from_angle(deg_to_rad(lerpf(desde, hasta, k / float(n)))) * r)
	return p


static func _luna(x: float) -> PackedVector2Array:
	var s := signf(x)
	var p := PackedVector2Array()
	for q in _arco(Vector2(-0.62, 0), 0.36, 50, 310):
		p.append(q)
	for q in _arco(Vector2(-0.35, 0), 0.279, 261, 99):
		p.append(q)
	p.append(p[0])
	for k in p.size():
		p[k].x *= -s
	return p


static func figura(cual: int) -> Array[PackedVector2Array]:
	var res: Array[PackedVector2Array] = []
	match cual % 6:
		0:  # azufre: el triángulo sobre la cruz doble
			res = [PackedVector2Array([Vector2(0, -0.95), Vector2(0.66, 0.12), Vector2(-0.66, 0.12), Vector2(0, -0.95)]),
				PackedVector2Array([Vector2(0, 0.12), Vector2(0, 0.95)]),
				PackedVector2Array([Vector2(-0.45, 0.42), Vector2(0.45, 0.42)]),
				PackedVector2Array([Vector2(-0.28, 0.7), Vector2(0.28, 0.7)])]
		1:  # la luna tres veces
			res = [_luna(-1), _arco(Vector2.ZERO, 0.3, -90, 270), _luna(1),
				PackedVector2Array([Vector2(0, 0.3), Vector2(0, 0.95)]),
				PackedVector2Array([Vector2(-0.28, 0.66), Vector2(0.28, 0.66)]),
				PackedVector2Array([Vector2(-0.32, -0.6), Vector2(0, -0.92), Vector2(0.32, -0.6)])]
		2:  # el ojo que llora
			var arriba := PackedVector2Array()
			var abajo := PackedVector2Array()
			for k in 25:
				var x := lerpf(-0.95, 0.95, k / 24.0)
				arriba.append(Vector2(x, -0.2 - 0.5 * cos(x / 0.95 * PI / 2.0)))
				abajo.append(Vector2(x, -0.2 + 0.5 * cos(x / 0.95 * PI / 2.0)))
			res = [arriba, abajo, _arco(Vector2(0, -0.2), 0.22, -90, 270),
				PackedVector2Array([Vector2(0, 0.3), Vector2(0, 0.95)]),
				PackedVector2Array([Vector2(-0.4, 0.22), Vector2(-0.4, 0.68)]),
				PackedVector2Array([Vector2(0.4, 0.22), Vector2(0.4, 0.68)])]
		3:  # el sello con ancla
			var c := Vector2(0, -0.35)
			res = [_arco(c, 0.6, -90, 270, 40),
				PackedVector2Array([c + Vector2.from_angle(deg_to_rad(90)) * 0.6, c + Vector2.from_angle(deg_to_rad(210)) * 0.6, c + Vector2.from_angle(deg_to_rad(330)) * 0.6, c + Vector2.from_angle(deg_to_rad(90)) * 0.6]),
				PackedVector2Array([Vector2(0, 0.25), Vector2(0, 0.95)]),
				_arco(Vector2(0, 0.55), 0.4, 0, 180, 18)]
		4:  # la serpiente en la vara
			var s := PackedVector2Array()
			for k in 41:
				var u := k / 40.0
				s.append(Vector2(sin(u * TAU * 1.5) * lerpf(0.5, 0.22, u), lerpf(-0.5, 0.75, u)))
			res = [PackedVector2Array([Vector2(0, -0.95), Vector2(0, 0.95)]), s,
				PackedVector2Array([Vector2(-0.7, -0.9), Vector2(0, -0.62), Vector2(0.7, -0.9)]),
				PackedVector2Array([Vector2(-0.3, 0.95), Vector2(0.3, 0.95)])]
		_:  # el reloj atravesado
			res = [PackedVector2Array([Vector2(-0.62, -0.75), Vector2(0.62, -0.75), Vector2(-0.62, 0.75), Vector2(0.62, 0.75), Vector2(-0.62, -0.75)]),
				PackedVector2Array([Vector2(-0.95, 0), Vector2(0.95, 0)]),
				_arco(Vector2(-0.68, 0), 0.22, 90, 270, 14), _arco(Vector2(0.68, 0), 0.22, -90, 90, 14)]
	return res


## La figura partida al medio: [lo que se muestra, lo que hay que dibujar al otro lado].
static func espejo(entera: Array[PackedVector2Array], lado: float) -> Array:
	var dada: Array[PackedVector2Array] = []
	var falta: Array[PackedVector2Array] = []
	for l in entera:
		var tramo := PackedVector2Array()
		var pts := repartir(l, 0.04)
		pts.append(Vector2(-lado * 9.0, 0))  # para cerrar el último
		for p in pts:
			if p.x * lado >= -0.005:
				tramo.append(p)
			elif not tramo.is_empty():
				if tramo.size() > 2:
					dada.append(tramo)
					var otro := PackedVector2Array()
					for q in tramo:
						otro.append(Vector2(-q.x, q.y))
					if Array(tramo).any(func(q: Vector2) -> bool: return absf(q.x) > 0.03):  # lo del medio ya está
						falta.append(otro)
				tramo = PackedVector2Array()
	return [dada, falta]


# --- La geometría ------------------------------------------------------------------

## Una línea gorda en el piso, un poco despareja, como tiza. La UV dice cuánto va.
## `anchos`, uno por punto, si no es pareja.
static func tira(puntos: PackedVector2Array, ancho: float, anchos := PackedFloat32Array()) -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var largo := 0.0
	for i in puntos.size() - 1:
		largo += puntos[i].distance_to(puntos[i + 1])
	var va := 0.0
	for i in puntos.size() - 1:
		var a := puntos[i]
		var b := puntos[i + 1]
		var u0 := va / maxf(largo, 0.001)
		va += a.distance_to(b)
		var u1 := va / maxf(largo, 0.001)
		var lado := (b - a).normalized().orthogonal() * 0.5
		var wa := ancho if anchos.is_empty() else anchos[i]
		var wb := ancho if anchos.is_empty() else anchos[i + 1]
		for q: Array in [[a - lado * wa, u0, 0.0], [b - lado * wb, u1, 0.0], [b + lado * wb, u1, 1.0], [a - lado * wa, u0, 0.0], [b + lado * wb, u1, 1.0], [a + lado * wa, u0, 1.0]]:
			_vertice(t, q[0], Vector2(q[1], q[2]))
		for k in 8 if i == 0 or (b - a).normalized().dot((a - puntos[i - 1]).normalized()) < 0.9999 else 0:  # la punta o el codo, redondos
			_vertice(t, a, Vector2(u0, 0.5))
			_vertice(t, a + Vector2.from_angle(TAU * k / 8.0) * wa * 0.5, Vector2(u0, 0.0))
			_vertice(t, a + Vector2.from_angle(TAU * (k + 1) / 8.0) * wa * 0.5, Vector2(u0, 0.0))
	var fin := puntos[-1]
	if not anchos.is_empty():
		ancho = anchos[-1]
	for k in 8:
		_vertice(t, fin, Vector2(1, 0.5))
		_vertice(t, fin + Vector2.from_angle(TAU * k / 8.0) * ancho * 0.5, Vector2(1, 0.0))
		_vertice(t, fin + Vector2.from_angle(TAU * (k + 1) / 8.0) * ancho * 0.5, Vector2(1, 0.0))
	return t.commit()


static func _vertice(t: SurfaceTool, p: Vector2, uv: Vector2) -> void:
	t.set_normal(Vector3.UP)
	t.set_uv(uv)
	t.add_vertex(Vector3(p.x, 0, p.y))


## Puntos parejos sobre una línea.
static func repartir(linea: PackedVector2Array, paso: float) -> PackedVector2Array:
	var res := PackedVector2Array()
	for i in linea.size() - 1:
		var n := maxi(1, ceili(linea[i].distance_to(linea[i + 1]) / paso))
		for k in n:
			res.append(linea[i].lerp(linea[i + 1], k / float(n)))
	res.append(linea[-1])
	return res
