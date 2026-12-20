class_name Hoguera
extends Node3D
## Un fuego del color de un elemento: la llama, las chispas que se escapan y la luz que tiembla.
## Chico sirve de vela. Arranca apagado.

const CUALQUIERA := -1  # el fuego de todos: cada lengua es de un color distinto
const DE_TODOS := [Color(1.0, 0.35, 0.08), Color(0.25, 1.0, 0.65), Color(0.75, 0.35, 1.0), Color(1.0, 0.85, 0.2)]

var poder := 0
var talla := 1.0
var tinte: Variant = null  # un color más sobrio que el suyo
var prendida := false
var _partes: Array[CPUParticles3D] = []
var _luz: OmniLight3D
var _fuerza := 0.0


static func de(cual: int, cuanto: float) -> Hoguera:
	var h := Hoguera.new()
	h.poder = cual
	h.talla = cuanto
	return h


## El color del fuego: más cargado que el del elemento, para que no se laven uno con otro.
static func color(cual: int) -> Color:
	match cual:
		CUALQUIERA:
			var t := Time.get_ticks_msec() * 0.0012
			var i := int(t) % DE_TODOS.size()
			return (DE_TODOS[i] as Color).lerp(DE_TODOS[(i + 1) % DE_TODOS.size()], smoothstep(0.6, 1.0, fmod(t, 1.0)))
		Poderes.FUEGO:
			return Color(1.0, 0.3, 0.05)
		Poderes.VIENTO:
			return Color(0.12, 0.95, 0.6)
		Poderes.TIEMPO:
			return Color(1.0, 0.78, 0.1)
	return Poderes.COLORES[cual]


func _ready() -> void:
	var c: Color = tinte if tinte != null else Color.WHITE if poder == CUALQUIERA else Hoguera.color(poder)
	var chica := talla < 0.5
	var vivo := c.srgb_to_linear()  # el color de las partículas va en lineal: si no, sale pálido
	var nace := (Color(1.0, 0.52, 0.1) if poder == Poderes.FUEGO and tinte == null else c.lerp(Color(1.0, 0.8, 0.5), 0.3) if tinte != null else c.lerp(Color.WHITE, 0.35)).srgb_to_linear()
	# Sin sumar luz, así no se lava a blanco. La llama: nace ancha y se afina al subir.
	var llama := Efectos._emisor("lengua", false, 4, 9 if chica else 26, 0.62, talla * 0.85, 1.0,
		[Color(nace, 0.0), Color(nace, 0.95), Color(vivo, 0.9), Color(vivo.darkened(0.4), 0.75), Color(vivo.darkened(0.8), 0.0)])
	llama.angle_min = -14.0
	llama.angle_max = 14.0
	llama.anim_speed_min = 1.0
	llama.anim_speed_max = 1.0
	llama.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	llama.emission_sphere_radius = talla * (0.05 if chica else 0.16)
	llama.direction = Vector3.UP
	llama.spread = 12.0
	llama.initial_velocity_min = talla * 1.2
	llama.initial_velocity_max = talla * 2.3
	llama.gravity = Vector3.UP * talla * 1.5
	var curva := Curve.new()
	curva.max_value = 1.2
	for p: Vector2 in [Vector2(0, 0.5), Vector2(0.2, 1.15), Vector2(0.6, 0.7), Vector2(1, 0.15)]:
		curva.add_point(p)
	llama.scale_amount_curve = curva
	_partes.append(llama)
	if not chica and tinte == null:
		var chispas := Efectos._emisor("brillo", true, 1, 7, 1.3, talla * 0.11, 0.2, [Color(c.lerp(Color.WHITE, 0.5), 1), Color(c, 0.9), Color(c, 0)])
		chispas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		chispas.emission_sphere_radius = talla * 0.25
		chispas.direction = Vector3.UP
		chispas.spread = 35.0
		chispas.initial_velocity_min = 0.8
		chispas.initial_velocity_max = 2.2
		chispas.gravity = Vector3.UP * 0.8
		chispas.tangential_accel_min = -2.0
		chispas.tangential_accel_max = 2.0
		_partes.append(chispas)
		_luz = OmniLight3D.new()
		_luz.light_color = c
		_luz.omni_range = 4.0 * talla
		_luz.position.y = 0.6 * talla
		_luz.light_energy = 0.0
		add_child(_luz)
	for p in _partes:
		if poder == CUALQUIERA and tinte == null:
			var g := Gradient.new()
			g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
			g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
			g.colors = PackedColorArray(DE_TODOS.map(func(q: Color) -> Color: return q.srgb_to_linear()))
			p.color_initial_ramp = g
		p.emitting = prendida
		add_child(p)


func prender(si: bool) -> void:
	if si == prendida:
		return
	prendida = si
	for p in _partes:
		p.emitting = si


func _process(delta: float) -> void:
	if _luz == null:
		return
	_fuerza = move_toward(_fuerza, 1.0 if prendida else 0.0, delta * 4.0)
	_luz.visible = _fuerza > 0.0
	var t := Time.get_ticks_msec() * 0.001 + get_instance_id() % 97
	_luz.light_energy = _fuerza * talla * (1.5 + 0.3 * sin(t * 13.0) + 0.25 * sin(t * 7.3))
	if poder == CUALQUIERA:
		_luz.light_color = Hoguera.color(poder)
