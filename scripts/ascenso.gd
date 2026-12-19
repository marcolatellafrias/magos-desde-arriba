class_name Ascenso
extends Node3D
## Lo que le pasa al mago cuando se pasa de poderoso. Con cuatro cadenas se DESATA: anillos de
## runas, rayos que le salen del cuerpo, ojos encendidos, el piso se raja. Con cinco ASCIENDE:
## una columna de luz y un gigante de magia que repite todo lo que hace.

const CODIGO_GIGANTE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;
uniform sampler2D ruido : repeat_enable, filter_nearest;
uniform vec3 tinte = vec3(1.0);
uniform float fuerza = 0.0;
varying vec3 lugar;
void vertex() { lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float borde = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	float n = texture(ruido, floor(vec2(lugar.x + lugar.z, lugar.y * 0.6 - TIME * 1.4) * 14.0) / 14.0 * 0.22).r;
	ALBEDO = mix(tinte, vec3(1.0), borde * 0.3);
	ALPHA = clamp((0.05 + borde * 0.55) * smoothstep(0.2, 0.65, n), 0.0, 1.0) * fuerza;
}"""
const CODIGO_COLUMNA := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D ruido : repeat_enable, filter_nearest;
uniform vec3 tinte = vec3(1.0);
uniform float fuerza = 0.0;
void fragment() {
	vec2 p = floor(UV * vec2(48.0, 64.0)) / vec2(48.0, 64.0);
	float n = texture(ruido, vec2(p.x * 2.0, p.y * 0.35 + TIME * 0.9)).r;
	ALBEDO = mix(tinte, vec3(1.0), 0.25);
	ALPHA = smoothstep(0.42, 0.75, n) * p.y * p.y * 0.5 * fuerza;
}"""
const CODIGO_GRIETAS := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform sampler2D ruido : repeat_enable, filter_nearest;
uniform vec3 tinte = vec3(1.0);
uniform float fuerza = 0.0;
void fragment() {
	vec2 p = (floor(UV * 160.0) + 0.5) / 160.0 * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / TAU + 0.5;
	// Rajas que salen para afuera, quebradas por el ruido. El círculo del ritmo queda limpio.
	float q = texture(ruido, p * 0.35).r - 0.5;
	float raja = abs(fract(a * 9.0 + q * 1.3) - 0.5) * r;
	float l = smoothstep(0.045, 0.012, raja) * smoothstep(0.42, 0.46, r) * smoothstep(0.45 + 0.55 * fuerza, 0.4 + 0.45 * fuerza, r);
	ALBEDO = mix(tinte, vec3(1.0), l * 0.4);
	ALPHA = l * (0.75 + 0.25 * sin(TIME * 9.0 + r * 12.0)) * min(1.0, fuerza * 2.0);
}"""

var desatado := 0.0  # 0 a 1
var ascendido := 0.0
var _etapa := 0
var _anillos: Array[MeshInstance3D] = []
var _ojos: Array[MeshInstance3D] = []
var _gigante := {}  # malla del mago -> su copia enorme
var _mat_gigante := ShaderMaterial.new()
var _mat_columna := ShaderMaterial.new()
var _mat_grietas := ShaderMaterial.new()
var _columna := MeshInstance3D.new()
var _grietas := MeshInstance3D.new()
var _chispea := 0.0
var _talla := 1.0


func armar(m: MagoCuerpo) -> void:
	for d: Array in [[_mat_gigante, CODIGO_GIGANTE], [_mat_columna, CODIGO_COLUMNA], [_mat_grietas, CODIGO_GRIETAS]]:
		var s := Shader.new()
		s.code = d[1]
		d[0].shader = s
		d[0].set_shader_parameter("ruido", Texturas.dar("ruido"))
	for radio: float in [1.15, 1.5, 1.9]:
		var a := _suelto(_anillo(radio, 0.2), Efectos.sprite("runas", true, 1, false).duplicate())
		_anillos.append(a)
	var tubo := CylinderMesh.new()
	tubo.top_radius = 1.5
	tubo.bottom_radius = 0.9
	tubo.height = 8.0
	tubo.radial_segments = 12
	tubo.cap_top = false
	tubo.cap_bottom = false
	_columna.mesh = tubo
	_columna.material_override = _mat_columna
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * 10.0
	_grietas.mesh = plano
	_grietas.material_override = _mat_grietas
	for n: MeshInstance3D in [_columna, _grietas]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.top_level = true
		n.visible = false
		add_child(n)
	for s: float in [-1.0, 1.0]:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.3
		var mat := Efectos.sprite("brillo", true).duplicate() as StandardMaterial3D
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		var o := MeshInstance3D.new()
		o.mesh = q
		o.material_override = mat
		o.position = Vector3(s * 0.065, 0.235, -0.2)
		o.visible = false
		m.partes["cabeza"].add_child(o)
		_ojos.append(o)
	# El gigante copia cada malla del cuerpo y de la ropa.
	for n in m.modelo.find_children("*", "MeshInstance3D", true, false) + (m.telas as Array):
		if n in _ojos or n.is_queued_for_deletion():
			continue
		var g := _suelto((n as MeshInstance3D).mesh, _mat_gigante)
		_gigante[n] = g


func _suelto(malla: Mesh, material: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = malla
	n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.top_level = true
	n.visible = false
	add_child(n)
	return n


func _anillo(radio: float, ancho: float) -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 28:
		for v: Array in [[k, 0], [k + 1, 0], [k + 1, 1], [k, 0], [k + 1, 1], [k, 1]]:
			var a: float = TAU * v[0] / 28.0
			var r: float = radio + ancho * v[1]
			t.set_color(Color.WHITE)
			t.set_uv(Vector2(v[0] / 28.0, 1 - v[1]))
			t.add_vertex(Vector3(cos(a) * r, 0, sin(a) * r))
	return t.commit()


## Va después de mover el cuerpo y la ropa.
func actualizar(m: Mago, color: Color, delta: float) -> void:
	var etapa := 0 if m.muerto else clampi(m.conjuro.cadena.size() - 3, 0, 2)
	if etapa > _etapa:
		_estallar(m, etapa, color)
	_etapa = etapa
	desatado = move_toward(desatado, 1.0 if etapa >= 1 else 0.0, delta * (2.2 if etapa >= 1 else 5.0))
	ascendido = move_toward(ascendido, 1.0 if etapa >= 2 else 0.0, delta * (1.8 if etapa >= 2 else 4.0))
	var ahora := Time.get_ticks_msec() * 0.001
	var pecho := m.global_position + Vector3.UP * (1.1 + m.altura)
	var claro := color.lerp(Color.WHITE, 0.25)

	for i in _anillos.size():
		var a := _anillos[i]
		var hay: float = desatado if i < 2 else ascendido
		a.visible = hay > 0.01
		if a.visible:
			var gira: float = ahora * [1.7, -1.2, 0.8][i] * (1.0 + ascendido * 0.7)
			var inclinado := Vector3([0.25, 1.0, 0.5][i] + sin(ahora * 0.9 + i) * 0.25, 0, [0.2, -0.4, 0.9][i])
			a.global_transform = Transform3D(Basis.from_euler(inclinado) * Basis(Vector3.UP, gira) * Basis.from_scale(Vector3.ONE * hay * (1.0 + ascendido * 0.35)), pecho)
			(a.material_override as StandardMaterial3D).albedo_color = Color(claro, hay)
	for o in _ojos:
		o.visible = desatado > 0.05
		o.scale = Vector3.ONE * desatado * (1.0 + ascendido)
		(o.material_override as StandardMaterial3D).albedo_color = claro

	_grietas.visible = desatado > 0.01
	_grietas.global_position = Vector3(m.global_position.x, 0.05, m.global_position.z)
	_mat_grietas.set_shader_parameter("tinte", color)
	_mat_grietas.set_shader_parameter("fuerza", desatado * 0.55 + ascendido * 0.45)
	_columna.visible = ascendido > 0.01
	_columna.global_position = m.global_position + Vector3.UP * 4.0
	_mat_columna.set_shader_parameter("tinte", color)
	_mat_columna.set_shader_parameter("fuerza", ascendido)

	# Rayos del cuerpo al piso.
	_chispea -= delta
	if etapa > 0 and _chispea <= 0.0:
		_chispea = randf_range(0.08, 0.22) / etapa
		var a := randf() * TAU
		var cae := m.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(2.2, 2.8 + etapa)
		Juego.actual.efectos.rayo(pecho + Vector3(cos(a), randf() - 0.5, sin(a)) * 0.4, cae, color, 0.02 + 0.012 * etapa, 0.12)
		if randf() < 0.4:
			Juego.actual.efectos.chispas(cae, color, 5, 4.0, 0.3, Vector3.UP)

	_copiar_gigante(m, color, delta)


func _copiar_gigante(m: Mago, color: Color, delta: float) -> void:
	# Con cada cadena de más, más grande.
	var meta := 2.7 + 0.35 * clampi(m.conjuro.cadena.size() - 5, 0, 5)
	if _etapa == 2:
		_talla = lerpf(_talla, meta, minf(1.0, 3.0 * delta))
	elif ascendido <= 0.0:
		_talla = 1.0
	_mat_gigante.set_shader_parameter("tinte", color)
	_mat_gigante.set_shader_parameter("fuerza", ascendido)
	# Crece desde los pies del mago, un paso atrás de él.
	var pies := m.global_position + Vector3.UP * m.altura
	var donde := m.global_position + m.global_basis.z * 0.5 * _talla + Vector3.UP * m.altura * 0.4
	var agranda := Transform3D(Basis.from_scale(Vector3.ONE * _talla), donde) * Transform3D(Basis(), -pies)
	for n: MeshInstance3D in _gigante:
		var g: MeshInstance3D = _gigante[n]
		g.visible = ascendido > 0.01 and n.is_visible_in_tree()
		if g.visible:
			g.global_transform = agranda * n.global_transform


func _estallar(m: Mago, etapa: int, color: Color) -> void:
	var e := Juego.actual.efectos
	var piso := Vector3(m.global_position.x, 0.06, m.global_position.z)
	e.onda(piso, color, 4.0 + etapa * 2.5, 0.5, 0.6 + etapa * 0.5)
	e.onda(piso + Vector3.UP * 0.3, Color.WHITE, 2.5 + etapa * 2.0, 0.35, 0.5)
	e.destello(piso + Vector3.UP * 2.0, color, 5.0 * etapa, 10.0, 0.6)
	e.fogon(piso + Vector3.UP * (1.2 + m.altura), color, 4.0 + 3.0 * etapa, 0.3)
	# Sin humo: taparía el círculo justo cuando hay que seguir el pulso.
	e.chispas(piso, color, 24 * etapa, 12.0, 0.8, Vector3.UP)
	m.sacudir(0.25 + etapa * 0.2)
	m.soplar(Vector3.UP * 4.0 + m.global_basis.z * 4.0)
	m.sonar("explosion", 0.85 - etapa * 0.2, -9.0 + etapa * 3.0)
	m.sonar("perfecto", 0.5, -4.0)
	m.decir("¡Desatado!" if etapa == 1 else "¡ASCENDIDO!", color.lerp(Color.WHITE, 0.4), 2 + etapa * 2)
