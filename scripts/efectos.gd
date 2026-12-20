class_name Efectos
extends Node3D
## Todo lo que se ve cuando hay magia: sprites de baja resolución (ver Texturas), mallas low poly
## con degradé, sangre, luces y sacudones. Cada poder tiene su materia: el fuego es llama, el
## viento es ruido que corre, el rayo son filos, la piedra es polvo y cascotes.

const SANGRE := Color(0.5, 0.015, 0.025)
const MAX_CALCOS := 110

## El viento es el de los fans de la calle con autos: tubos de ruido pixelado, uno dentro de otro.
const CODIGO_VIENTO := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
uniform sampler2D ruido : repeat_enable, filter_nearest;
uniform vec3 tinte = vec3(0.84, 0.93, 1.0);
uniform float fuerza = 0.3;
uniform float rapidez = 1.0;
uniform vec2 corre = vec2(0.0);
uniform float edad = 0.0;
void fragment() {
	float v = UV.y;
	vec2 uv = vec2(UV.x * 3.0, v * 0.45 - edad * rapidez) + corre;
	uv = (floor(uv * vec2(72.0, 72.0)) + 0.5) / vec2(72.0, 72.0);
	float hebra = smoothstep(0.5, 0.82, texture(ruido, uv).r);
	// La ráfaga avanza: un frente que llega y una cola que se va.
	float frente = edad * 2.6;
	float paso = smoothstep(frente, frente - 0.25, v) * smoothstep(edad * 1.9 - 0.95, edad * 1.9 - 0.45, v);
	float mira = pow(abs(dot(NORMAL, VIEW)), 1.1);
	ALBEDO = tinte;
	ALPHA = fuerza * hebra * paso * mira * (1.0 - v * 0.55);
}"""

## Cúpula de una explosión: la bola se agujerea con ruido mientras crece.
const CODIGO_CUPULA := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
uniform sampler2D ruido : repeat_enable, filter_nearest;
uniform vec3 tinte = vec3(1.0);
uniform float edad = 0.0;
void fragment() {
	vec2 uv = (floor(UV * vec2(48.0, 24.0)) + 0.5) / vec2(48.0, 24.0);
	float n = texture(ruido, uv * vec2(2.0, 1.0) + vec2(0.0, edad * 0.3)).r;
	float queda = step(edad * 1.05 + 0.05, n);
	float borde = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.4);
	ALBEDO = mix(tinte, vec3(1.0), (1.0 - edad) * 0.12);
	ALPHA = queda * (0.06 + 0.5 * borde) * (1.0 - edad * 0.6);
}"""

static var _materiales := {}
static var _mallas := {}
var _trauma := 0.0
var _calcos: Array[MeshInstance3D] = []
var _vuelta_calco := 0


# --- Materiales y mallas ---------------------------------------------------

static func mate(color: Color, textura := "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	if textura != "":
		m.albedo_texture = Texturas.dar(textura)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.8
	return m


## Material de sprite: sin luz, pixelado, y con el color de cada partícula.
static func sprite(textura: String, suma: bool, cuadros := 1, mira := true) -> StandardMaterial3D:
	var clave := "%s%s%d%s" % [textura, suma, cuadros, mira]
	if not _materiales.has(clave):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if suma else BaseMaterial3D.BLEND_MODE_MIX
		m.albedo_texture = Texturas.dar(textura)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if mira:
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			m.billboard_keep_scale = true
			m.particles_anim_h_frames = cuadros
			m.particles_anim_v_frames = 1
		_materiales[clave] = m
	return _materiales[clave]


static func caja(tamano: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = tamano
	return b


static func cono(abajo: float, arriba: float, alto: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = abajo
	c.top_radius = arriba
	c.height = alto
	c.radial_segments = 7
	c.rings = 1
	return c


## Piedra low poly: una esfera de pocas caras, abollada, de una unidad de lado.
static func piedra(semilla := 0) -> ArrayMesh:
	var clave := "piedra%d" % (semilla % 5)
	if _mallas.has(clave):
		return _mallas[clave]
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla % 5 + 11
	var anillos := [[Vector3(0, 0.5, 0)], [], [], [Vector3(0, -0.5, 0)]]
	for f in 2:
		for k in 6:
			var a := TAU * (k + f * 0.5) / 6.0
			var r := azar.randf_range(0.4, 0.58)
			anillos[f + 1].append(Vector3(cos(a) * r, azar.randf_range(0.12, 0.28) * (1 - 2 * f), sin(a) * r))
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 6:
		var s := (k + 1) % 6
		_cara(t, anillos[0][0], anillos[1][k], anillos[1][s])
		_cara(t, anillos[1][k], anillos[2][k], anillos[1][s])
		_cara(t, anillos[1][s], anillos[2][k], anillos[2][s])
		_cara(t, anillos[2][k], anillos[3][0], anillos[2][s])
	_mallas[clave] = t.commit()
	return _mallas[clave]


## Una cara plana mirando para afuera del origen.
static func _cara(t: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.dot(a + b + c) < 0.0:
		n = -n
	else:  # Godot quiere el frente en sentido horario
		var d := b
		b = c
		c = d
	for v: Vector3 in [a, b, c]:
		t.set_normal(n)
		t.set_uv(Vector2(v.x + v.y, v.z - v.y) * 0.9)
		t.add_vertex(v)


## Pared baja y abierta hacia afuera, opaca al pie y nada arriba: la onda de choque de siempre.
static func _pared(abajo: float, arriba: float, alto: float) -> ArrayMesh:
	var clave := "pared%.2f%.2f%.2f" % [abajo, arriba, alto]
	if not _mallas.has(clave):
		var t := SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		var lados := 18
		for k in lados:
			var a0 := TAU * k / lados
			var a1 := TAU * (k + 1) / lados
			var p := [Vector3(cos(a0) * abajo, 0, sin(a0) * abajo), Vector3(cos(a1) * abajo, 0, sin(a1) * abajo),
				Vector3(cos(a1) * arriba, alto, sin(a1) * arriba), Vector3(cos(a0) * arriba, alto, sin(a0) * arriba)]
			for i: int in [0, 1, 2, 0, 2, 3]:
				t.set_color(Color(1, 1, 1, 0.9 if i < 2 else 0.0))
				t.set_uv(Vector2((k + (1 if i in [1, 2] else 0)) * 0.5, 0.0 if i < 2 else 0.5))
				t.add_vertex(p[i])
		_mallas[clave] = t.commit()
	return _mallas[clave]


## Tubo que se abre hacia -Z, con UV.y de 0 en la boca a 1 en la punta.
static func _tubo(r0: float, r1: float, largo: float) -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados := 12
	for k in lados:
		for v: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var a := TAU * (k + v.x) / lados
			var n := Vector3(cos(a), sin(a), 0)
			t.set_normal(n)
			t.set_uv(Vector2(float(k + v.x) / lados, v.y))
			t.add_vertex(n * lerpf(r0, r1, v.y) + Vector3(0, 0, -v.y * largo))
	return t.commit()


## Tira cruzada que se alinea con la velocidad, para las chispas.
static func _tira() -> ArrayMesh:
	if not _mallas.has("tira"):
		var t := SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		for lado: Vector3 in [Vector3(0.5, 0, 0), Vector3(0, 0, 0.5)]:
			for v: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				t.set_uv(v * 0.5 + Vector2(0.5, 0.5))
				t.add_vertex(lado * v.x * 0.16 + Vector3(0, v.y * 0.5, 0))
		_mallas["tira"] = t.commit()
	return _mallas["tira"]


# --- Emisores --------------------------------------------------------------

static func _vida(colores: Array) -> Gradient:
	var g := Gradient.new()
	var lugares := PackedFloat32Array()
	for i in colores.size():
		lugares.append(float(i) / (colores.size() - 1))
	g.offsets = lugares
	g.colors = PackedColorArray(colores)
	return g


## `crece`: cuántas veces su tamaño termina midiendo.
static func _emisor(textura: String, suma: bool, cuadros: int, cantidad: int, vida: float, tam: float, crece: float, colores: Array) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	p.mesh = q
	p.material_override = sprite(textura, suma, cuadros)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount = maxi(1, cantidad)
	p.lifetime = vida
	p.lifetime_randomness = 0.35
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.scale_amount_min = tam * 0.6
	p.scale_amount_max = tam * 1.3
	var curva := Curve.new()
	curva.max_value = maxf(1.0, crece)
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, crece))
	p.scale_amount_curve = curva
	p.color_ramp = _vida(colores)
	p.local_coords = false
	return p


## La materia de cada poder, en un emisor continuo. `brote` usa la misma de a ráfagas.
static func materia(poder: int, cantidad: int, vida: float, tam: float) -> CPUParticles3D:
	var c: Color = Poderes.COLORES[poder]
	var p: CPUParticles3D
	match poder:
		Poderes.FUEGO:
			p = _emisor("llama", true, 4, cantidad, vida, tam, 1.5, [Color(1, 0.95, 0.7, 0.9), Color(1, 0.62, 0.22, 0.85), Color(0.75, 0.2, 0.08, 0.6), Color(0.2, 0.05, 0.04, 0)])
			p.anim_speed_min = 1.0
			p.anim_speed_max = 1.0
			p.gravity = Vector3.UP * 3.0
		Poderes.VIENTO:
			p = _emisor("bocanada", false, 4, cantidad, vida, tam * 1.3, 2.2, [Color(0.84, 0.95, 1, 0), Color(0.84, 0.95, 1, 0.34), Color(0.8, 0.92, 1, 0)])
			p.anim_speed_min = 1.0
			p.anim_speed_max = 1.0
			p.angular_velocity_min = 120.0
			p.angular_velocity_max = 320.0
			p.gravity = Vector3.ZERO
		Poderes.TELEQUINESIS:
			p = _emisor("brillo", true, 1, cantidad, vida, tam * 0.8, 0.2, [Color(0.9, 0.7, 1, 0.9), Color(c, 0.8), Color(0.35, 0.1, 0.8, 0)])
			p.gravity = Vector3.UP * 1.0
			p.tangential_accel_min = 6.0
			p.tangential_accel_max = 12.0
		Poderes.RAYO:
			p = _emisor("rayito", true, 4, cantidad, minf(vida, 0.22), tam * 1.3, 1.1, [Color(1, 1, 1, 1), Color(c, 1), Color(0.3, 0.45, 1, 0)])
			p.anim_offset_max = 1.0
			p.gravity = Vector3.ZERO
		Poderes.ECO:
			p = _emisor("remolino", true, 1, cantidad, vida, tam * 0.9, 1.8, [Color(c, 0), Color(c, 0.6), Color(c, 0)])
			p.gravity = Vector3.ZERO
			p.angular_velocity_min = -200.0
			p.angular_velocity_max = 200.0
		Poderes.PORTAL:
			p = _emisor("brillo", true, 1, cantidad, vida, tam * 0.7, 0.2, [Color(0.8, 1, 0.9, 0.9), Color(c, 0.9), Color(0.0, 0.3, 0.3, 0)])
			p.gravity = Vector3.ZERO
			p.tangential_accel_min = 14.0
			p.tangential_accel_max = 24.0
		Poderes.HIELO:
			p = _emisor("gota", false, 1, cantidad, vida * 1.2, tam * 0.28, 0.4, [Color(1, 1, 1, 0.95), Color(c, 0.9), Color(0.55, 0.8, 1, 0)])
			p.gravity = Vector3.DOWN * 5.0
			p.angular_velocity_min = -300.0
			p.angular_velocity_max = 300.0
		Poderes.TIEMPO:  # arena de reloj
			p = _emisor("gota", true, 1, cantidad, vida * 1.5, tam * 0.22, 0.6, [Color(1, 1, 0.8, 0.9), Color(c, 0.9), Color(0.7, 0.4, 0.1, 0)])
			p.gravity = Vector3.DOWN * 1.5
			p.tangential_accel_min = 5.0
			p.tangential_accel_max = 9.0
		Poderes.VIDA:
			p = _emisor("brillo", true, 1, cantidad, vida * 1.4, tam * 0.55, 0.3, [Color(0.95, 1, 0.8, 0.9), Color(c, 0.8), Color(0.2, 0.5, 0.1, 0)])
			p.gravity = Vector3.UP * 3.5
		Poderes.LUZ:
			p = _emisor("brillo", true, 1, cantidad, vida * 0.8, tam * 0.6, 0.15, [Color(1, 1, 1, 1), Color(c, 0.9), Color(1, 0.8, 0.35, 0)])
			p.gravity = Vector3.ZERO
		Poderes.PLANTA:  # hojas
			p = _emisor("gota", false, 1, cantidad, vida * 1.6, tam * 0.3, 0.7, [Color(0.07, 0.17, 0.02, 1), Color(0.04, 0.11, 0.015, 1), Color(0.06, 0.05, 0.01, 0)])
			p.gravity = Vector3.DOWN * 3.0
			p.angular_velocity_min = -260.0
			p.angular_velocity_max = 260.0
		Poderes.NECROMANCIA:  # humo que sube de la tierra
			p = _emisor("bocanada", false, 4, cantidad, vida * 1.7, tam * 0.9, 2.0, [Color(0.16, 0.01, 0.03, 0), Color(0.13, 0.01, 0.03, 0.75), Color(0.03, 0.02, 0.03, 0)])
			p.anim_speed_min = 1.0
			p.anim_speed_max = 1.0
			p.gravity = Vector3.UP * 2.0
		Poderes.ESPIRITU:  # niebla que brilla
			p = _emisor("bocanada", true, 4, cantidad, vida * 1.5, tam * 0.9, 1.8, [Color(c, 0), Color(c, 0.16), Color(0.2, 0.2, 0.7, 0)])
			p.anim_speed_min = 1.0
			p.anim_speed_max = 1.0
			p.gravity = Vector3.UP * 1.5
		_:
			p = _emisor("bocanada", false, 4, cantidad, vida * 1.3, tam * 1.1, 1.9, [Color(0.62, 0.52, 0.4, 0.75), Color(0.5, 0.42, 0.33, 0.5), Color(0.4, 0.35, 0.3, 0)])
			p.anim_speed_min = 1.0
			p.anim_speed_max = 1.0
			p.gravity = Vector3.UP * 0.4
	return p


## Estela continua, para colgar de algo que se mueve.
static func estela(poder: int, radio: float, cantidad: int) -> CPUParticles3D:
	var p := materia(poder, cantidad, 0.45, radio * 1.9)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radio * 0.4
	p.spread = 180.0
	p.initial_velocity_max = 0.9
	p.ready.connect(_renacer.bind(p.get_instance_id()), CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	return p


## Las primeras partículas nacen apenas el emisor entra en escena, antes de que lo lleven a su lugar:
## quedaba una llama en el centro del mapa. Ya ubicado, empieza de nuevo.
static func _renacer(cual: int) -> void:
	var p := instance_from_id(cual) as CPUParticles3D  # puede haberse borrado recién nacida
	if p != null and p.emitting:
		p.restart()


## Un poder hecho bola, para la mano y para lo que vuela.
static func nucleo(poder: int, radio: float) -> Node3D:
	var raiz := Node3D.new()
	var luz := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * radio * 4.5
	luz.mesh = q
	var m := sprite("brillo", true).duplicate() as StandardMaterial3D
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(Poderes.COLORES[poder], 0.65)
	luz.material_override = m
	luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(luz)
	if poder == Poderes.PIEDRA:
		var r := MeshInstance3D.new()
		r.mesh = piedra(2)
		r.scale = Vector3.ONE * radio * 2.0
		r.material_override = mate(Color(0.62, 0.52, 0.42), "piedra")
		raiz.add_child(r)
	else:
		raiz.add_child(estela(poder, radio, 10))
	if poder == Poderes.VIENTO or poder == Poderes.TELEQUINESIS:
		var giro := _emisor("remolino", true, 1, 3, 0.6, radio * 2.6, 1.2, [Color(Poderes.COLORES[poder], 0), Color(Poderes.COLORES[poder], 0.7), Color(Poderes.COLORES[poder], 0)])
		giro.local_coords = true
		giro.gravity = Vector3.ZERO
		giro.angular_velocity_min = 300.0
		giro.angular_velocity_max = 420.0
		raiz.add_child(giro)
	return raiz


func _soltar(nodo: Node3D, donde: Vector3, segundos: float) -> void:
	add_child(nodo)
	nodo.global_position = donde
	var t := nodo.create_tween()
	t.tween_interval(segundos)
	t.tween_callback(nodo.queue_free)


func _disparar(p: CPUParticles3D, donde: Vector3, rapidez: float, dir: Vector3, abre: float) -> void:
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = dir if dir != Vector3.ZERO else Vector3.UP
	p.spread = abre if dir != Vector3.ZERO else 180.0
	p.initial_velocity_min = rapidez * 0.25
	p.initial_velocity_max = rapidez
	p.damping_min = rapidez * 1.2
	p.damping_max = rapidez * 2.2
	_soltar(p, donde, p.lifetime + 0.2)


func _malla(malla: Mesh, material: Material, donde: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = donde
	return m


# --- Efectos sueltos -------------------------------------------------------

## Ráfaga de la materia de un poder, con sus chispas.
func brote(poder: int, donde: Vector3, cantidad: int, rapidez: float, tam: float, vida: float, dir := Vector3.ZERO) -> void:
	_disparar(materia(poder, cantidad, vida, tam), donde, rapidez, dir, 28.0)
	if poder == Poderes.FUEGO or poder == Poderes.RAYO or poder == Poderes.TELEQUINESIS:
		chispas(donde, Poderes.COLORES[poder], int(cantidad * 0.8), rapidez * 1.7, 0.35 + tam * 0.35, dir)


func chispas(donde: Vector3, color: Color, cantidad: int, rapidez: float, largo: float, dir := Vector3.ZERO) -> void:
	var p := _emisor("chispa", true, 1, cantidad, 0.5, largo, 0.1, [Color.WHITE, color, Color(color, 0)])
	p.mesh = _tira()
	p.material_override = sprite("chispa", true, 1, false)
	p.particle_flag_align_y = true
	p.angle_min = 0.0
	p.angle_max = 0.0
	p.gravity = Vector3.DOWN * 12.0
	_disparar(p, donde, rapidez, dir, 35.0)


func humo(donde: Vector3, cantidad: int, tamano: float, color := Color(0.16, 0.15, 0.17)) -> void:
	var p := _emisor("bocanada", false, 4, cantidad, 1.4, tamano * 0.75, 2.4, [Color(color, 0.85), Color(color.lightened(0.15), 0.55), Color(color.lightened(0.3), 0)])
	p.anim_speed_min = 1.0
	p.anim_speed_max = 1.0
	p.angular_velocity_min = -40.0
	p.angular_velocity_max = 40.0
	p.gravity = Vector3.UP * 1.8
	_disparar(p, donde, 1.5 + tamano * 1.4, Vector3.UP, 85.0)


func fogon(donde: Vector3, color: Color, tam: float, segundos: float) -> void:
	var m := sprite("brillo", true).duplicate() as StandardMaterial3D
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = color
	var n := _malla(QuadMesh.new(), m, donde)
	n.scale = Vector3.ONE * tam * 0.5
	var t := n.create_tween()
	t.tween_property(n, "scale", Vector3.ONE * tam, segundos).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	t.parallel().tween_property(m, "albedo_color:a", 0.0, segundos)
	t.tween_callback(n.queue_free)


## La pifia chiquita: la llamita se cae al piso, rebota y se apaga.
func apagon(donde: Vector3, poder: int) -> void:
	var m := nucleo(poder, 0.13)
	add_child(m)
	m.global_position = donde
	var t := m.create_tween()
	t.tween_property(m, "global_position:y", 0.12, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_property(m, "scale", Vector3.ONE * 0.01, 0.35)
	t.tween_callback(func() -> void: humo(m.global_position, 4, 0.35, Color(0.45, 0.45, 0.48)))
	t.tween_callback(m.queue_free)


func onda(donde: Vector3, color: Color, radio: float, segundos: float, alto := 0.5) -> void:
	var m := sprite("ruido", true, 1, false).duplicate() as StandardMaterial3D
	m.albedo_color = color
	var n := _malla(_pared(0.86, 1.0, 1.0), m, donde)
	n.scale = Vector3(0.1, alto, 0.1)
	n.rotation.y = randf() * TAU
	var t := n.create_tween()
	t.tween_property(n, "scale", Vector3(radio, alto * 0.25, radio), segundos).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(m, "albedo_color:a", 0.0, segundos).set_ease(Tween.EASE_IN)
	t.tween_callback(n.queue_free)


## Círculo que se cierra: avisa dónde va a caer algo.
func aviso(donde: Vector3, radio: float, segundos: float, color: Color) -> void:
	var m := sprite("ruido", true, 1, false).duplicate() as StandardMaterial3D
	m.albedo_color = color
	var n := _malla(_pared(1.0, 0.86, 1.0), m, Vector3(donde.x, 0.04, donde.z))
	n.scale = Vector3(radio, 0.05, radio)
	var t := n.create_tween()
	t.tween_property(n, "scale", Vector3(0.2, 0.05, 0.2), segundos)
	t.tween_callback(n.queue_free)


func destello(donde: Vector3, color: Color, energia: float, alcance: float, segundos: float) -> void:
	var luz := OmniLight3D.new()
	luz.light_color = color
	luz.light_energy = energia
	luz.omni_range = alcance
	add_child(luz)
	luz.global_position = donde
	var t := luz.create_tween()
	t.tween_property(luz, "light_energy", 0.0, segundos).set_ease(Tween.EASE_OUT)
	t.tween_callback(luz.queue_free)


## Filo quebrado de cara a la cámara: un halo ancho y un centro blanco.
func rayo(desde: Vector3, hasta: Vector3, color: Color, grosor: float, segundos := 0.2) -> void:
	var tramos := maxi(3, int(desde.distance_to(hasta) / 0.7))
	var puntos: Array[Vector3] = [desde]
	for i in range(1, tramos):
		puntos.append(desde.lerp(hasta, float(i) / tramos) + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 0.9)
	puntos.append(hasta)
	var ojo := Juego.actual.camara.global_position
	for capa: Array in [[grosor * 7.0, Color(color, 0.55)], [grosor * 2.4, Color(1, 1, 1, 1)]]:
		var t := SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in puntos.size() - 1:
			var a := puntos[i]
			var b := puntos[i + 1]
			var lado: Vector3 = (b - a).cross(ojo - a).normalized() * capa[0] * 0.5
			for v: Array in [[a - lado, 0], [b - lado, 0], [b + lado, 1], [a - lado, 0], [b + lado, 1], [a + lado, 1]]:
				t.set_color(capa[1])
				t.set_uv(Vector2(v[1], 0.5))
				t.add_vertex(v[0])
		var n := _malla(t.commit(), sprite("filo", true, 1, false), Vector3.ZERO)
		var tw := n.create_tween()
		# Parpadea una vez antes de irse.
		tw.tween_interval(segundos * 0.5)
		tw.tween_callback(n.hide)
		tw.tween_interval(segundos * 0.15)
		tw.tween_callback(n.show)
		tw.tween_interval(segundos * 0.35)
		tw.tween_callback(n.queue_free)


## La línea que deja algo que va demasiado rápido para verlo.
func trazo(desde: Vector3, hasta: Vector3, color: Color, grosor: float) -> void:
	var lado := (hasta - desde).cross(Juego.actual.camara.global_position - desde).normalized() * grosor
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Array in [[desde - lado, 0], [hasta - lado, 0], [hasta + lado, 1], [desde - lado, 0], [hasta + lado, 1], [desde + lado, 1]]:
		t.set_color(Color.WHITE)
		t.set_uv(Vector2(v[1], 0.5))
		t.add_vertex(v[0])
	var m := sprite("filo", true, 1, false).duplicate() as StandardMaterial3D
	m.albedo_color = color
	var n := _malla(t.commit(), m, Vector3.ZERO)
	var tw := n.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.45)
	tw.tween_callback(n.queue_free)


## Una puerta: un aro con un remolino oscuro adentro.
static func puerta(radio: float) -> Node3D:
	var raiz := Node3D.new()
	var c: Color = Poderes.COLORES[Poderes.PORTAL]
	var aro := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = radio * 0.86
	toro.outer_radius = radio * 1.06
	toro.rings = 14
	toro.ring_segments = 5
	aro.mesh = toro
	var mat := mate(c)
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 0.45
	aro.material_override = mat
	# Inclinada hacia la cámara: de arriba se ve la boca.
	aro.rotation.x = 0.95
	raiz.add_child(aro)
	for capa: Array in [["brillo", Color(0.0, 0.12, 0.1, 0.95), false, 2.3, 0.0], ["remolino", Color(c, 0.9), true, 2.1, -3.0], ["remolino", Color(0.7, 1, 0.9, 0.7), true, 1.3, -5.0]]:
		var q := MeshInstance3D.new()
		var plano := PlaneMesh.new()
		plano.size = Vector2.ONE * radio * capa[3]
		q.mesh = plano
		var m := sprite(capa[0], capa[2], 1, false).duplicate() as StandardMaterial3D
		m.albedo_color = capa[1]
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		aro.add_child(q)
		if capa[4] != 0.0:
			q.tree_entered.connect(func() -> void: q.create_tween().set_loops().tween_property(q, "rotation:y", TAU * signf(capa[4]), TAU / absf(capa[4])).from(0.0), CONNECT_ONE_SHOT)
	var luz := OmniLight3D.new()
	luz.light_color = c
	luz.light_energy = 2.0
	luz.omni_range = 4.5
	raiz.add_child(luz)
	return raiz


## Lo que queda de un mago caído, hasta que lo revivan.
static func alma() -> Node3D:
	var raiz := Node3D.new()
	var bola := nucleo(Poderes.VIDA, 0.16)
	bola.position.y = 1.1
	raiz.add_child(bola)
	var columna := estela(Poderes.VIDA, 0.5, 18)
	columna.position.y = 0.3
	raiz.add_child(columna)
	var luz := OmniLight3D.new()
	luz.light_color = Poderes.COLORES[Poderes.VIDA]
	luz.light_energy = 2.0
	luz.omni_range = 5.0
	luz.position.y = 1.5
	raiz.add_child(luz)
	return raiz


func rafaga(desde: Vector3, dir: Vector3, alcance: float, potencia: float) -> void:
	potencia = minf(potencia, 16.0)
	var sh := Shader.new()
	sh.code = CODIGO_VIENTO
	var abre := alcance * 0.42
	for k in 4:
		var f := k / 3.0
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("ruido", Texturas.dar("ruido"))
		m.set_shader_parameter("fuerza", minf(0.8, 0.36 + potencia * 0.045) * lerpf(1.0, 0.55, f))
		m.set_shader_parameter("rapidez", lerpf(2.4, 1.3, f))
		m.set_shader_parameter("corre", Vector2(0.37 * k + randf(), 0.23 * k))
		var n := _malla(_tubo(0.25 + 0.3 * f, abre * (0.35 + 0.65 * f), alcance), m, desde)
		n.look_at(desde + dir, Vector3.UP)
		n.rotation.z = randf() * TAU
		var t := n.create_tween()
		t.tween_method(func(e: float) -> void: m.set_shader_parameter("edad", e), 0.0, 1.0, 0.75 + potencia * 0.02)
		t.tween_callback(n.queue_free)
	# El polvo que levanta del piso.
	var p := _emisor("bocanada", false, 4, 14 + int(potencia * 4), 0.9, 0.7, 2.4, [Color(0.6, 0.6, 0.62, 0), Color(0.6, 0.6, 0.62, 0.3), Color(0.6, 0.6, 0.62, 0)])
	p.one_shot = true
	p.explosiveness = 0.75
	p.direction = dir
	p.spread = 22.0
	p.flatness = 0.8
	p.initial_velocity_min = alcance * 0.5
	p.initial_velocity_max = alcance * 1.6
	p.damping_max = alcance * 0.8
	p.gravity = Vector3.UP * 0.5
	_soltar(p, Vector3(desde.x, 0.3, desde.z) + dir * 0.5, 1.2)


func explosion(donde: Vector3, cadena: Array, potencia: float, radio: float, propia := true) -> void:
	potencia = minf(potencia, 18.0)
	var fuerte := clampf(potencia / 8.0, 0.0, 1.5)
	for p in Poderes.CANTIDAD:
		var n := cadena.count(p)
		if n > 0:
			brote(p, donde, int((7 + potencia * 4) * (0.6 + mini(n, 4) * 0.4)), 3.0 + radio * 2.2, 0.7 + potencia * 0.17, 0.5 + fuerte * 0.5)
	var color: Color = Poderes.COLORES[cadena[0]]
	onda(Vector3(donde.x, 0.05, donde.z), color, radio, 0.35 + fuerte * 0.25, 0.4 + potencia * 0.12)
	destello(donde + Vector3.UP, color, 2.5 + potencia * 0.8, radio * 2.5, 0.3 + fuerte * 0.5)
	fogon(donde, color, radio * 2.2, 0.2 + fuerte * 0.15)
	if potencia > 2.5:
		_cupula(donde, color, radio * 0.75, 0.35 + fuerte * 0.25)
		humo(donde, 8 + int(potencia * 2.5), 0.9 + fuerte * 1.3)
		_calcar("quemado", 1, Vector3(donde.x, 0, donde.z), radio * 1.5, Color(0.02, 0.02, 0.025, 0.7))
	if potencia > 4.0:
		onda(Vector3(donde.x, 0.4, donde.z), Color(1, 0.95, 0.85), radio * 1.6, 0.6, 0.8)
		fogon(donde, Color.WHITE, radio * 1.6, 0.14)
		chispas(donde, color, 20 + int(potencia * 4), 14.0 + potencia * 1.5, 0.9)
		# La de un amigo no te frena: te correría el ritmo.
		Juego.actual.hud.fogonazo(color, (0.08 + fuerte * 0.2) * (1.0 if propia else 0.4))
		if propia:
			frenar(0.04 + fuerte * 0.06)
		for i in int(potencia):  # cascotes
			var o := Objeto.roca(randf_range(0.15, 0.34), Color(0.36, 0.34, 0.38), 0.2, 3.0)
			o.remove_from_group("movible")
			o.collision_layer = Objeto.RESTOS
			Juego.actual.add_child(o)
			var a := randf() * TAU
			o.global_position = donde + Vector3(cos(a), 0.4, sin(a)) * 0.6
			o.linear_velocity = Vector3(cos(a) * randf_range(2, 8), randf_range(6, 14), sin(a) * randf_range(2, 8))
	sacudir((0.12 + potencia * 0.085) * (1.0 if propia else 0.5))


func _cupula(donde: Vector3, color: Color, radio: float, segundos: float) -> void:
	var e := SphereMesh.new()
	e.radius = 1.0
	e.height = 2.0
	e.radial_segments = 12
	e.rings = 6
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = CODIGO_CUPULA
	m.set_shader_parameter("ruido", Texturas.dar("ruido"))
	m.set_shader_parameter("tinte", color)
	var n := _malla(e, m, donde)
	n.rotation.y = randf() * TAU
	n.scale = Vector3.ONE * radio * 0.3
	var t := n.create_tween()
	t.tween_property(n, "scale", Vector3.ONE * radio, segundos).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	t.parallel().tween_method(func(e: float) -> void: m.set_shader_parameter("edad", e), 0.0, 1.0, segundos)
	t.tween_callback(n.queue_free)


# --- Sangre y marcas en el piso --------------------------------------------

func _calcar(textura: String, cuadros: int, donde: Vector3, tam: float, color: Color) -> void:
	var m := sprite(textura, false, 1, false).duplicate() as StandardMaterial3D
	m.albedo_color = color
	m.render_priority = -1
	m.uv1_scale = Vector3(1.0 / cuadros, 1, 1)
	m.uv1_offset = Vector3(float(randi() % cuadros) / cuadros, 0, 0)
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * tam
	var l := Juego.LADO / 2.0 - 0.5
	_vuelta_calco = (_vuelta_calco + 1) % 100
	var n := _malla(plano, m, Vector3(clampf(donde.x, -l, l), 0.008 + _vuelta_calco * 0.0002, clampf(donde.z, -l, l)))
	n.rotation.y = randf() * TAU
	_calcos.append(n)
	var t := n.create_tween()
	t.tween_interval(14.0)
	t.tween_property(m, "albedo_color:a", 0.0, 4.0)
	t.tween_callback(_borrar_calco.bind(n))
	if _calcos.size() > MAX_CALCOS:
		_borrar_calco(_calcos[0])


func _borrar_calco(n: MeshInstance3D) -> void:
	_calcos.erase(n)
	n.queue_free()


func manchar(donde: Vector3, tam: float) -> void:
	_calcar("mancha", 4, donde, tam, SANGRE.darkened(randf() * 0.3))


## Salpicón: gotas en el aire, una neblina roja y las manchas donde caen.
func sangrar(donde: Vector3, dir: Vector3, cuanta: int) -> void:
	var p := _emisor("gota", false, 1, cuanta * 4, 0.9, 0.11, 0.6, [SANGRE.lightened(0.12), SANGRE, SANGRE])
	p.gravity = Vector3.DOWN * 15.0
	var sale := (dir.normalized() + Vector3.UP * 0.8).normalized()
	_disparar(p, donde, 8.0, sale, 50.0)
	p.damping_min = 0.0
	p.damping_max = 1.0
	var niebla := _emisor("bocanada", false, 4, 3 + cuanta / 2, 0.45, 0.5, 2.0, [Color(SANGRE.lightened(0.05), 0.7), Color(SANGRE, 0.4), Color(SANGRE, 0)])
	niebla.gravity = Vector3.DOWN * 2.0
	_disparar(niebla, donde, 2.5, sale, 60.0)
	Juego.actual.sonidos.tocar("chof", randf_range(0.8, 1.3), -8.0)
	for i in cuanta:
		var a := randf() * TAU
		var cae := donde + Vector3(dir.x, 0, dir.z).limit_length(2.5) * randf() + Vector3(cos(a), 0, sin(a)) * randf_range(0.1, 1.5)
		var t := create_tween()
		t.tween_interval(randf_range(0.15, 0.6))
		t.tween_callback(manchar.bind(cae, randf_range(0.35, 1.1)))


## Lo que le sale a un muñón, a borbotones.
static func borboton() -> CPUParticles3D:
	var p := _emisor("gota", false, 1, 26, 0.7, 0.1, 0.7, [SANGRE.lightened(0.12), SANGRE, SANGRE])
	p.explosiveness = 0.55
	p.spread = 16.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.gravity = Vector3.DOWN * 13.0
	return p


# --- Cámara y tiempo -------------------------------------------------------

## Un temblor de fondo, mientras dure.
func temblar(cuanto: float) -> void:
	_trauma = maxf(_trauma, cuanto)


func sacudir(cuanto: float) -> void:
	_trauma = minf(1.0, _trauma + cuanto)


func frenar(segundos: float) -> void:
	Engine.time_scale = 0.08
	await get_tree().create_timer(segundos, true, false, true).timeout
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	_trauma = maxf(0.0, _trauma - delta * 1.5)
	var s := _trauma * _trauma * 0.9 * Opciones.temblor
	var cam := Juego.actual.camara
	cam.h_offset = randf_range(-s, s)
	cam.v_offset = randf_range(-s, s)
