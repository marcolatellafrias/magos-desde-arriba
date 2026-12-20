class_name Tela
extends MeshInstance3D
## Un paño con física: una grilla de puntos que cuelga de su primera fila. Tiene pocos puntos a
## propósito, para que se doble en facetas como en una PlayStation.

const VUELTAS := 4  # pasadas de ajuste: más = más dura
const PESO := 13.0
const CODIGO := """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D tela : repeat_enable, filter_nearest;
uniform sampler2D runas : repeat_enable, filter_nearest;
uniform vec3 color : source_color;
uniform vec3 forro : source_color;
uniform vec3 ribete : source_color;
uniform vec3 magia : source_color = vec3(1.0);
uniform float carga = 0.0;
uniform float repite = 3.0;
uniform vec4 manto = vec4(0.0);

void fragment() {
	float luz = texture(tela, UV * vec2(repite, 2.0)).r;
	vec3 c = (FRONT_FACING ? color : forro) * luz * mix(1.15, 0.7, UV.y);
	float alto = (UV.y - 0.84) / 0.13;
	if (alto > 0.0 && alto < 1.0) {
		float runa = texture(runas, vec2(UV.x * 0.5, alto)).a;
		c = mix(ribete * luz, ribete * 0.35, runa);
		EMISSION = magia * runa * carga * 2.5;
	}
	ALBEDO = mix(c, manto.rgb, manto.a);
	ROUGHNESS = 1.0;
}"""

var escala := 1.0
var suelta := false  # ya no cuelga de nadie: se cae
var ingravidez := 0.0  # 0 pesa, 1 flota
var sube := 0.0  # aire que sopla desde el piso
var gira := 0.0  # y da vueltas alrededor
var _base: Node3D
var _ancho := 0
var _alto := 0
var _forma := PackedVector3Array()  # en reposo, respecto de la base
var _p := PackedVector3Array()
var _antes := PackedVector3Array()
var _a := PackedInt32Array()  # cada hilo: de qué punto a cuál, y cuánto mide
var _b := PackedInt32Array()
var _largo := PackedFloat32Array()
var _cuelga := PackedFloat32Array()  # lo más lejos que puede estar de su ancla
var _cuerpos := []  # cápsulas que no atraviesa: [nodo, desde, hasta, radio]
var _uv := PackedVector2Array()
var _orden := PackedInt32Array()
var _golpe := Vector3.ZERO
var _mat := ShaderMaterial.new()
var _malla := ArrayMesh.new()


func armar(base: Node3D, filas: Array, cuerpos: Array, color: Color, forro: Color, ribete: Color, repite := 3.0) -> void:
	_base = base
	_cuerpos = cuerpos
	_alto = filas.size()
	_ancho = (filas[0] as PackedVector3Array).size()
	for f in _alto:
		_forma.append_array(filas[f])
		for c in _ancho:
			_uv.append(Vector2(float(c) / (_ancho - 1), float(f) / (_alto - 1)))
	for f in _alto:
		for c in _ancho:
			var i := f * _ancho + c
			_cuelga.append(0.0 if f == 0 else _cuelga[i - _ancho] + _forma[i].distance_to(_forma[i - _ancho]))
			if c + 1 < _ancho:
				_hilo(i, i + 1)
			if f + 1 < _alto:
				_hilo(i, i + _ancho)
				if c + 1 < _ancho:
					_hilo(i, i + _ancho + 1)
					_hilo(i + 1, i + _ancho)
					_orden.append_array([i, i + 1, i + _ancho + 1, i, i + _ancho + 1, i + _ancho])
	top_level = true
	mesh = _malla
	var s := Shader.new()
	s.code = CODIGO
	_mat.shader = s
	_mat.set_shader_parameter("tela", Texturas.dar("tela"))
	_mat.set_shader_parameter("runas", Texturas.dar("runas"))
	_mat.set_shader_parameter("color", color)
	_mat.set_shader_parameter("forro", forro)
	_mat.set_shader_parameter("ribete", ribete)
	_mat.set_shader_parameter("repite", repite)
	material_override = _mat
	reiniciar()


func _hilo(a: int, b: int) -> void:
	_a.append(a)
	_b.append(b)
	_largo.append(_forma[a].distance_to(_forma[b]))


func reiniciar() -> void:
	suelta = false
	global_transform = Transform3D.IDENTITY
	_p = _base.global_transform * _forma
	_antes = _p.duplicate()


## Un golpe de aire, en metros por segundo.
func soplar(impulso: Vector3) -> void:
	_golpe += impulso


func pintar(color: Color) -> void:
	_mat.set_shader_parameter("color", color)


func tiznar(color: Color) -> void:
	_mat.set_shader_parameter("manto", color.srgb_to_linear())


func encender(color: Color, cuanto: float) -> void:
	_mat.set_shader_parameter("magia", color)
	_mat.set_shader_parameter("carga", cuanto)


func simular(delta: float) -> void:
	var xf := _base.global_transform
	if not suelta and _p[0].distance_to(xf * _forma[0]) > 2.0:
		reiniciar()  # se teletransportó
	var ahora := Time.get_ticks_msec() * 0.001
	var eje := xf.origin
	var pesa := Vector3.DOWN * PESO * (1.0 - ingravidez)
	var dt2 := delta * delta
	var total := _p.size()
	for i in total:
		if i < _ancho and not suelta:
			_p[i] = xf * _forma[i]
			_antes[i] = _p[i]
			continue
		var p := _p[i]
		var baja := _uv[i].y
		var fuera := Vector3(p.x - eje.x, 0.0, p.z - eje.z).normalized()
		# Ráfagas: ondas que recorren el paño, no un soplido parejo.
		var onda := sin(ahora * 7.0 + _uv[i].x * 9.0 - baja * 4.0) + 0.6 * sin(ahora * 11.3 - _uv[i].x * 15.0 + baja * 3.0)
		var fuerza := pesa
		if not suelta:
			fuerza += (Vector3.UP * (0.55 + 0.45 * onda) + fuera * (0.5 + 0.35 * onda)) * sube * baja
			fuerza += Vector3(fuera.z, 0.0, -fuera.x) * gira * baja * (1.0 + 0.4 * onda)
		var v := (p - _antes[i]) * 0.965 + _golpe * baja * delta
		_antes[i] = p
		_p[i] = p + v.limit_length(0.45) + fuerza * dt2
	_golpe = Vector3.ZERO
	for vuelta in VUELTAS:
		for k in _a.size():
			var a := _a[k]
			var b := _b[k]
			var d := _p[b] - _p[a]
			var largo := d.length()
			if largo < 0.0001:
				continue
			d *= (largo - _largo[k] * escala) / largo
			if a < _ancho and not suelta:
				if b >= _ancho:
					_p[b] -= d
			else:
				_p[a] += d * 0.5
				_p[b] -= d * 0.5
	var capsulas := []
	if not suelta:
		for q: Array in _cuerpos:
			capsulas.append([q[0].global_transform * (q[1] as Vector3), q[0].global_transform * (q[2] as Vector3), q[3] * escala])
	for i in range(0 if suelta else _ancho, total):
		var p := _p[i]
		if not suelta:
			# Nunca se estira más que lo que cuelga.
			var ancla := _p[i % _ancho]
			p = ancla + (p - ancla).limit_length(_cuelga[i] * escala * 1.04)
		for q: Array in capsulas:
			var desde: Vector3 = q[0]
			var tramo: Vector3 = q[1] - desde
			var t := clampf((p - desde).dot(tramo) / maxf(0.0001, tramo.length_squared()), 0.0, 1.0)
			var sale := p - (desde + tramo * t)
			var lejos := sale.length()
			if lejos < q[2] and lejos > 0.0001:
				p += sale * (q[2] / lejos - 1.0)
		if p.y < 0.03:
			p.y = 0.03
			_antes[i] = _antes[i].lerp(p, 0.5)  # roza el piso
		_p[i] = p
	_dibujar()


func _dibujar() -> void:
	var normales := PackedVector3Array()
	normales.resize(_p.size())
	for f in _alto:
		for c in _ancho:
			var i := f * _ancho + c
			var lado := _p[i + (1 if c + 1 < _ancho else 0)] - _p[i - (1 if c > 0 else 0)]
			var arriba := _p[i - (_ancho if f > 0 else 0)] - _p[i + (_ancho if f + 1 < _alto else 0)]
			normales[i] = lado.cross(arriba).normalized()
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = _p
	datos[Mesh.ARRAY_NORMAL] = normales
	datos[Mesh.ARRAY_TEX_UV] = _uv
	datos[Mesh.ARRAY_INDEX] = _orden
	_malla.clear_surfaces()
	_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
