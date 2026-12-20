class_name Prodigio
extends Node3D
## Las magias de los pergaminos. Cada una es una cosa sola, con su propia cara, y no se combina con
## nada. Se ven en todas las máquinas; lo que lastima lo decide el que manda.

enum { OJO, HORA, FOSA, LUNA }
## `solo`: no se apunta, sale al terminar el dibujo.
const LISTA := [
	{"item": "perg_ojo", "sello": Sello.OJO, "color": Color(0.85, 0.8, 0.62), "solo": false, "dura": 5.0},
	{"item": "perg_hora", "sello": Sello.RELOJ, "color": Color(0.8, 0.62, 0.25), "solo": true, "dura": 5.0},
	{"item": "perg_fosa", "sello": Sello.ANCLA, "color": Color(0.62, 0.6, 0.56), "solo": false, "dura": 3.6},
	{"item": "perg_luna", "sello": Sello.LUNA, "color": Color(0.8, 0.1, 0.07), "solo": true, "dura": 7.0}]
const MIRADA := 12.0  # hasta dónde ve el ojo
const ABRE := 0.3  # y cuánto para los costados, en radianes
const BOCA := 3.6  # el radio de la fosa
const ALUMBRA := 15.0  # hasta dónde llega la luna

var cual := 0
var mago: Mago
var fuerza := 1.0
var _t := 0.0
var _dura := 5.0
var _tic := 0.0
var _partes: Array[Node3D] = []
var _rumbo := Vector3.FORWARD
var _visto := {}  # Dummy -> cuánto lleva mirado


static func soltar(m: Mago, cual_: int, donde: Vector3, fuerza_: float) -> Prodigio:
	var p := Prodigio.new()
	p.cual = cual_
	p.mago = m
	p.fuerza = fuerza_
	p._dura = LISTA[cual_].dura * (fuerza_ if cual_ != FOSA else 1.0)
	p.position = donde * Vector3(1, 0, 1)
	return p


func _ready() -> void:
	process_priority = 20  # lo que le pinta a un bicho va después de lo suyo
	var j := Juego.actual
	match cual:
		OJO: _armar_ojo()
		HORA:
			j.parado = _dura
			_armar_hora()
			j.sonidos.tocar("tiempo", 0.5, 2.0)
		FOSA:
			_armar_fosa()
			j.sonidos.tocar("necro", 0.6, 2.0)
			j.efectos.sacudir(0.5)
		LUNA:
			_armar_luna()
			j.sonidos.tocar("necro", 0.45, 2.0)


func _pieza(malla: Mesh, color: Color, donde: Vector3, brilla := false, padre: Node3D = self) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = malla
	var m := Efectos.mate(color)
	if brilla:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.material_override = m
	n.position = donde
	padre.add_child(n)
	return n


static func _bola(r: float, lados := 14) -> SphereMesh:
	var e := SphereMesh.new()
	e.radius = r
	e.height = r * 2.0
	e.radial_segments = lados
	e.rings = lados / 2
	return e


func _enemigos() -> Array:
	return Juego.actual.dummies.filter(func(d: Dummy) -> bool: return not d.muerto and d.bando == 0)


func _process(delta: float) -> void:
	_t += delta
	_tic -= delta
	if _t >= _dura or not is_instance_valid(mago):
		_terminar()
		queue_free()
		return
	var hay := smoothstep(0.0, 0.45, _t) * smoothstep(0.0, 0.45, _dura - _t)
	match cual:
		OJO: _mirar(hay, delta)
		HORA: _correr_hora(hay)
		FOSA: _tragar(hay)
		LUNA: _desangrar(hay)


func _terminar() -> void:
	var j := Juego.actual
	match cual:
		OJO:
			for d: Variant in _visto:
				if is_instance_valid(d) and not d.muerto:
					d.cubrir(Color(0, 0, 0, 0))
		HORA:  # todo lo que le pegaste le llega ahora
			j.parado = 0.0
			j.sonidos.tocar("golpe", 0.6, 2.0)
			j.efectos.onda(global_position + Vector3.UP * 0.1, LISTA[HORA].color, 12.0, 0.5, 0.5)
			j.efectos.sacudir(0.4)


# --- El ojo: lo que mira se vuelve piedra ---------------------------------------------

func _armar_ojo() -> void:
	var ojo := Node3D.new()
	add_child(ojo)
	_pieza(_bola(0.95), Color(0.88, 0.85, 0.77), Vector3.ZERO, false, ojo)
	_pieza(_bola(0.56), Color(0.5, 0.36, 0.1), Vector3(0, 0, -0.5), false, ojo)
	_pieza(_bola(0.3, 10), Color(0.02, 0.015, 0.02), Vector3(0, 0, -0.83), true, ojo)
	for s: float in [-1.0, 1.0]:  # los párpados, de piedra
		var parpado := _pieza(_bola(1.08), Color(0.3, 0.29, 0.28), Vector3.ZERO, false, ojo)
		(parpado.mesh as SphereMesh).is_hemisphere = true
		(parpado.mesh as SphereMesh).height = 1.08
		parpado.rotation.x = 0.8 if s > 0.0 else PI - 0.8
	_partes.append(ojo)
	# La mirada, en el piso: una luz pálida que se abre.
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 10:
		var a := lerpf(-ABRE, ABRE, k / 10.0)
		var b := lerpf(-ABRE, ABRE, (k + 1) / 10.0)
		for v: Vector3 in [Vector3.ZERO, Vector3(sin(a), 0, -cos(a)) * MIRADA, Vector3(sin(b), 0, -cos(b)) * MIRADA]:
			t.set_normal(Vector3.UP)
			t.set_color(Color(1, 1, 1, 0.5 if v == Vector3.ZERO else 0.1))
			t.add_vertex(v)
	var luz := _pieza(t.commit(), Color(0.95, 0.9, 0.7), Vector3.ZERO, true)
	var m: StandardMaterial3D = luz.material_override
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_partes.append(luz)
	if is_instance_valid(mago):
		_rumbo = (position - mago.global_position) * Vector3(1, 0, 1)
	Juego.actual.sonidos.tocar("luz", 0.5, 0.0)


func _mirar(hay: float, delta: float) -> void:
	var aca := mago.global_position * Vector3(1, 0, 1)
	var quiere := (mago.mira - aca) * Vector3(1, 0, 1)
	if quiere.length() > 0.5:  # pesa: no llega a todos lados a la vez
		_rumbo = _rumbo.normalized().slerp(quiere.normalized(), 1.0 - exp(-3.5 * delta)) if _rumbo.normalized().dot(quiere.normalized()) > -0.99 else _rumbo.rotated(Vector3.UP, delta * 3.0)
	_rumbo = (_rumbo * Vector3(1, 0, 1)).normalized()
	global_position = aca
	rotation.y = atan2(-_rumbo.x, -_rumbo.z)
	_partes[0].position = Vector3(0, 3.6 + 0.12 * sin(_t * 1.7), 0)
	_partes[0].rotation.x = 0.9  # mira un poco para arriba: si no, desde la cámara se le ve la nuca
	_partes[0].scale = Vector3(1, maxf(0.06, hay), 1)  # se abre y se cierra
	_partes[1].position.y = 0.09
	_partes[1].scale = Vector3(hay, 1, 1)
	for d: Dummy in _enemigos():
		var va := (d.global_position - aca) * Vector3(1, 0, 1)
		if va.length() > MIRADA or va.length() < 0.2 or va.normalized().angle_to(_rumbo) > ABRE:
			continue
		_visto[d] = _visto.get(d, 0.0) + delta
		var u: float = clampf(_visto[d] / (0.75 * sqrt(d.peso)), 0.0, 1.0)
		d.cubrir(Color(0.42, 0.41, 0.4, 0.35 + 0.65 * u))
		d.raiz = maxf(d.raiz, 0.25)
		if u >= 1.0 and Red.manda():
			_visto[d] = 0.0
			Red.mundo("pergamino", [mago.quien, "quiebra", d.global_position, d.talla])
			d.tirador = mago.quien
			d.recibir(140.0 * fuerza, _rumbo * 3.0, Poderes.PIEDRA, 5.0)


## Uno se hizo pedazos: salta en piedras.
static func quebrar(donde: Vector3, talla: float) -> void:
	var j := Juego.actual
	j.sonidos.tocar("hielo", 0.45, 2.0)
	j.sonidos.tocar("golpe", 0.8, 0.0)
	j.efectos.humo(donde + Vector3.UP * 0.8, 12, 1.0, Color(0.4, 0.39, 0.38))
	j.efectos.sacudir(0.2)
	for i in 9:
		var o := Objeto.roca(randf_range(0.16, 0.36) * talla, Color(0.42, 0.41, 0.4), 0.2, 4.0)
		o.remove_from_group("movible")
		o.collision_layer = Objeto.RESTOS
		j.add_child(o)
		var a := randf() * TAU
		o.global_position = donde + Vector3(cos(a) * 0.3, randf_range(0.3, 1.8), sin(a) * 0.3)
		o.linear_velocity = Vector3(cos(a), randf_range(0.5, 1.6), sin(a)) * randf_range(1.5, 4.0)


# --- La hora quieta: se para todo menos los magos ---------------------------------------

func _armar_hora() -> void:
	for k in 12:
		var a := Vector2.from_angle(TAU * k / 12.0)
		_pieza(Sello.tira(PackedVector2Array([a * 7.2, a * (6.2 if k % 3 == 0 else 6.7)]), 0.28), LISTA[HORA].color, Vector3.UP * 0.07, true)
	for l: Array in [[6.0, 0.22], [3.8, 0.34]]:
		_partes.append(_pieza(Sello.tira(PackedVector2Array([Vector2(0, 0.6), Vector2(0, -l[0])]), l[1]), LISTA[HORA].color, Vector3.UP * 0.08, true))


func _correr_hora(hay: float) -> void:
	Juego.actual.parado = maxf(0.05, _dura - _t)
	scale = Vector3(maxf(hay, 0.01), 1, maxf(hay, 0.01))
	if _tic <= 0.0:  # la aguja salta, no corre
		_tic = _dura / 12.0
		Juego.actual.sonidos.tocar("latido", 2.2, -4.0)
	_partes[0].rotation.y = -TAU * ceilf(_t / _dura * 12.0) / 12.0
	_partes[1].rotation.y = -TAU * _t / _dura / 12.0


# --- La fosa: se abre el piso y los de abajo se los llevan --------------------------------

func _armar_fosa() -> void:
	var borde := PackedVector2Array()
	for k in 23:
		borde.append(Vector2.from_angle(TAU * k / 22.0) * BOCA * (1.0 + 0.1 * sin(k * 2.7) * (1.0 if k % 22 != 0 else 0.0)))
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 22:
		for q: Vector2 in [Vector2.ZERO, borde[k], borde[k + 1]]:
			t.set_normal(Vector3.UP)
			t.add_vertex(Vector3(q.x, 0, q.y))
	var boca := Node3D.new()
	add_child(boca)
	_pieza(t.commit(), Color(0.012, 0.01, 0.014), Vector3.UP * 0.07, true, boca)
	_pieza(Sello.tira(borde, 0.4), Color(0.2, 0.19, 0.2), Vector3.UP * 0.065, true, boca)
	_partes.append(boca)
	var hueso := Color(0.74, 0.7, 0.6)
	for k in 13:  # los brazos
		var b := Node3D.new()
		var r := BOCA * (0.85 if k < 8 else 0.45)
		b.position = Vector3(cos(TAU * k / 8.0 + 0.3 * k), 0, sin(TAU * k / 8.0 + 0.3 * k)) * r
		b.rotation.y = randf() * TAU
		add_child(b)
		var largo := randf_range(1.3, 2.1)
		_pieza(Efectos.cono(0.11, 0.07, largo), hueso, Vector3(0, largo / 2.0, 0), false, b)
		_pieza(Efectos.caja(Vector3(0.3, 0.26, 0.1)), hueso, Vector3(0, largo + 0.1, 0), false, b)
		for q in 4:
			var dedo := _pieza(Efectos.cono(0.045, 0.02, 0.34), hueso, Vector3(-0.13 + 0.087 * q, largo + 0.36, 0.05), false, b)
			dedo.rotation.x = 0.5
		_partes.append(b)


func _tragar(hay: float) -> void:
	_partes[0].scale = Vector3(hay, 1, hay) + Vector3(0.001, 0, 0.001)
	for k in range(1, _partes.size()):
		var sube := clampf((_t - 0.2 - 0.05 * k) / 0.35, 0.0, 1.0) * clampf((_dura - 0.35 - _t) / 0.4, 0.0, 1.0)
		_partes[k].position.y = lerpf(-2.8, 0.0, smoothstep(0.0, 1.0, sube))
		_partes[k].rotation.x = 0.35 * sin(_t * 5.0 + k * 1.9)
		_partes[k].rotation.z = 0.35 * cos(_t * 4.1 + k * 2.3)
	if not Red.manda() or _tic > 0.0 or _t < 0.4:
		return
	_tic = 0.1
	var cierra := _t > _dura - 0.6
	for d: Dummy in _enemigos():
		var va := (global_position - d.global_position) * Vector3(1, 0, 1)
		if va.length() > BOCA + 2.4:
			continue
		d.tirador = mago.quien
		if cierra and va.length() < BOCA * 0.75:  # no queda nada: se lo llevaron
			d.recibir(230.0 * fuerza, Vector3.DOWN * 4.0, Poderes.NECROMANCIA, 9.0)
		else:
			d.raiz = 0.0
			d.empujar((va.normalized() * minf(1.9, va.length()) + Vector3.UP * 0.2) * sqrt(d.peso))


# --- La luna de sangre: los enemigos sangran, y esa sangre cura a los magos --------------------

func _armar_luna() -> void:
	var luna := Node3D.new()
	add_child(luna)
	_pieza(_bola(1.5, 18), Color(0.62, 0.05, 0.03), Vector3.ZERO, true, luna)
	for q: Array in [[Vector3(0.5, 1.0, 1.0), 0.32], [Vector3(-0.7, 0.8, 0.95), 0.22], [Vector3(-0.1, 1.35, 0.45), 0.2], [Vector3(0.15, 0.35, 1.4), 0.26]]:
		_pieza(_bola(q[1], 8), Color(0.36, 0.025, 0.02), (q[0] as Vector3).normalized() * 1.42, true, luna)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.12, 0.06)
	luz.omni_range = ALUMBRA + 4.0
	luna.add_child(luz)
	_partes.append(luna)
	_partes.append(luz)


func _desangrar(hay: float) -> void:
	var j := Juego.actual
	_partes[0].position = Vector3(0, lerpf(-1.6, 4.6, hay), -3.5)
	_partes[0].rotation.y = _t * 0.2
	(_partes[1] as OmniLight3D).light_energy = 5.0 * hay
	j.tinieblas = maxf(j.tinieblas, hay * 0.8)
	if _tic > 0.0 or _t < 0.6:
		return
	_tic = 0.5
	var vivos := j.magos.values().filter(func(m: Mago) -> bool: return not m.muerto and (m.global_position - global_position).length() < ALUMBRA)
	if vivos.is_empty():
		return
	var da := 0
	for d: Dummy in _enemigos():
		if ((d.global_position - global_position) * Vector3(1, 0, 1)).length() > ALUMBRA:
			continue
		da += 1
		var pecho := d.global_position + Vector3.UP * 1.1 * d.talla
		var m: Mago = vivos[da % vivos.size()]
		j.efectos.sangrar(pecho, (m.global_position - d.global_position).normalized() * 5.0 + Vector3.UP * 2.0, 5)
		j.efectos.trazo(pecho, m.global_position + Vector3.UP * 1.2, Color(0.8, 0.02, 0.02, 0.9), 0.13)
		if Red.manda():
			d.tirador = mago.quien
			d.recibir(9.0 * fuerza, Vector3.ZERO, -1, 1.0)
	if da > 0:
		for m: Mago in vivos:
			m.curar(1.5 * minf(da, 6))
		j.sonidos.tocar("latido", 0.7, -2.0)
