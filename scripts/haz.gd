class_name Haz
extends Puesto
## Luz: un rayo continuo que sale mientras dura. Barrés con el mouse, pero gira despacio: hay que
## anticiparse. Atraviesa a los bichos y lo frenan las paredes.

const LATIDO := 0.12
const LARGO := 30.0
const CODIGO := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
uniform sampler2D ruido : repeat_enable, filter_nearest;
uniform vec3 tinte = vec3(1.0);
uniform float largo = 10.0;
uniform float fuerza = 1.0;
void fragment() {
	vec2 uv = vec2(UV.x * 2.0, UV.y * 2.0 * largo * 0.09 + TIME * 3.2);
	uv = (floor(uv * 48.0) + 0.5) / 48.0;
	float n = texture(ruido, uv).r;
	float centro = pow(abs(dot(NORMAL, VIEW)), 1.6);
	float onda = smoothstep(0.35, 0.7, n);
	float nervio = smoothstep(0.45, 0.95, centro + onda * 0.15);
	ALBEDO = mix(tinte * vec3(1.0, 0.8, 0.42), vec3(1.0, 0.99, 0.94), nervio);
	ALPHA = fuerza * (centro * (0.3 + 0.3 * onda) + nervio * 0.45);
}"""

var golpe: Golpe
var desde: Variant = null  # null: sale del mago; si no, de un punto fijo (un doble)
var dir := Vector3.FORWARD
var abre := 0.0  # cuánto se aparta del cursor, si salen varios
var _dura := 1.0
var _late := 0.0
var _ticks := 0
var _suena := 0.0
var _largo := 0.5
var _alcance := LARGO
var _radio := 0.3
var _tubo := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
static var _shader: Shader  # uno para todos: compilarlo en cada uno da un tirón
var _punta := Node3D.new()
var _luz := OmniLight3D.new()


func armar() -> void:
	add_to_group("haz")
	_dura = minf(6.0, 0.9 + 0.32 * golpe.potencia)
	vida = _dura
	_radio = 0.22 + minf(0.7, 0.05 * golpe.potencia)
	var c := Efectos.cono(1.0, 1.0, 1.0)
	c.radial_segments = 10
	c.cap_top = false
	c.cap_bottom = false
	_tubo.mesh = c
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODIGO
	_mat.shader = _shader
	_mat.set_shader_parameter("ruido", Texturas.dar("ruido"))
	var tinte: Color = Poderes.COLORES[golpe.forma]
	for p: int in Poderes.ATAQUES:  # los que se suman lo tiñen
		if golpe.mod(p) > 0:
			tinte = tinte.lerp(Poderes.COLORES[p], minf(0.6, 0.2 + 0.1 * golpe.mod(p)))
			_punta.add_child(Efectos.estela(p, 0.5 + 0.06 * golpe.mod(p), 16 + golpe.mod(p) * 4))
	_mat.set_shader_parameter("tinte", tinte)
	_tubo.material_override = _mat
	_tubo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tubo.rotation.x = -PI / 2.0
	add_child(_tubo)
	_punta.add_child(Efectos.nucleo(golpe.forma, 0.3 + _radio * 0.5))
	_luz.light_color = tinte
	_luz.light_energy = 3.0
	_luz.omni_range = 7.0
	_punta.add_child(_luz)
	add_child(_punta)
	_colocar()


func _colocar() -> void:
	var m: Mago = Juego.actual.magos.get(quien)
	global_position = desde if desde != null else m.global_position + Vector3.UP * (1.2 + m.altura) + dir * 0.6
	global_basis = Basis.looking_at(dir)
	var y := clampf(vida * 5.0, 0.0, 1.0) * clampf((_dura - vida) * 8.0, 0.1, 1.0)
	_tubo.position.z = -_largo / 2.0
	_tubo.scale = Vector3(_radio * y * 1.5, _largo, _radio * y * 1.5)
	_mat.set_shader_parameter("largo", _largo)
	_mat.set_shader_parameter("fuerza", y * randf_range(0.85, 1.0))
	_punta.position.z = -_largo


## Hasta dónde llega: pasa a través de cuerpos y cosas, no de paredes.
func _medir() -> void:
	var no: Array[RID] = []
	_largo = _alcance
	for i in 24:
		var q := PhysicsRayQueryParameters3D.create(global_position, global_position + dir * _alcance, 1, no)
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		if r.is_empty():
			return
		if r.collider is Cuerpo or r.collider is Objeto:
			no.append(r.rid)
			continue
		_largo = maxf(0.3, global_position.distance_to(r.position))
		var muro := (r.collider as Node).get_parent() as Muro
		if muro != null and Red.manda() and _late <= 0.0:
			Red.mundo("pared", [muro.numero, 0.15 + 0.03 * golpe.potencia])
		return


func _physics_process(delta: float) -> void:
	var m: Mago = Juego.actual.magos.get(quien)
	if m == null or (desde == null and (m.muerto or m.caido > 0.0 or m.electrico > 0.0 or m.congelado > 0.0)):
		queue_free()
		return
	var meta := (m.mira - global_position) * Vector3(1, 0, 1)
	if meta.length() > 0.8:
		var giro := _gira() * delta
		dir = dir.rotated(Vector3.UP, clampf(dir.signed_angle_to(meta.normalized().rotated(Vector3.UP, abre), Vector3.UP), -giro, giro)).normalized()
	if desde == null and abre == 0.0:
		m.alumbrar(dir)
	_late -= delta
	_medir()
	_colocar()
	_suena -= delta
	if _suena <= 0.0:
		_suena = 0.55
		m.sonar(_suena_a(), randf_range(0.95, 1.05), -7.0)
	if _late <= 0.0:
		_late = LATIDO
		_ticks += 1
		m.sacudir(0.06)
		Juego.actual.efectos.chispas(_punta.global_position, Poderes.COLORES[golpe.forma], 5, 6.0, 0.4, -dir)
		for c: Cadaver in todos("cadaver"):
			if _toca(c.donde()):
				c.golpear(c.donde(), 1.0, golpe.potencia * 0.3, dir)
		if Red.manda():
			_quemar()
	super(delta)


func _gira() -> float:
	return 1.5 + 1.2 * golpe.mod(Poderes.TELEQUINESIS) + 0.4 * golpe.mod(Poderes.VIENTO)


func _por_latido() -> float:
	return golpe.dano() * 1.7 * LATIDO / _dura


func _empujon() -> float:
	return 1.6


func _suena_a() -> String:
	return "luz"


func _toca(donde: Vector3) -> bool:
	var v := (donde - global_position) * Vector3(1, 0, 1)
	var a_lo_largo := v.dot(dir)
	return a_lo_largo > 0.0 and a_lo_largo < _largo + 0.5 and (v - dir * a_lo_largo).length() < _radio + 0.45


func _quemar() -> void:
	var h := Juego.actual.hechizos
	var dano := _por_latido()
	var primero: Node3D = null
	for n in h.moviles(quien):
		if _toca(n.global_position):
			h.tocar(n, golpe, dano, dir * _empujon(), quien, dir * 0.2)
			if primero == null and n is Cuerpo:
				primero = n
	if primero != null and golpe.mod(Poderes.RAYO) > 0 and _ticks % 5 == 0:
		h._saltar(primero.global_position + Vector3.UP, primero, golpe, quien)
