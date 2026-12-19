class_name Aura
extends MeshInstance3D
## Vida, manteniendo: un círculo quieto alrededor del mago. Cura en cada pulso acertado a todos los
## de adentro (ver Hechizos.latido); acá sólo se ve.

const RADIO := 4.2
const CODIGO := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D ruido : repeat_enable, filter_nearest;
uniform vec3 tinte = vec3(1.0);
uniform float late = 0.0;
uniform float vivo = 0.0;
void fragment() {
	vec2 p = (floor(UV * 200.0) + 0.5) / 200.0;
	p = (p - 0.5) * 2.0;
	float r = length(p);
	float n = texture(ruido, p * 0.9 + vec2(TIME * 0.05, TIME * 0.08)).r;
	float orilla = step(0.96, r) * step(r, 1.0);
	float fondo = step(r, 1.0) * smoothstep(0.68, 1.0, r) * (0.3 + 0.7 * step(0.5, n)) * 0.4;
	ALBEDO = mix(tinte, vec3(1.0), late * 0.4);
	ALPHA = vivo * max(orilla * (0.4 + 0.5 * late), fondo * (0.6 + late));
}"""

var _mat := ShaderMaterial.new()
static var _shader: Shader  # uno para todos: compilarlo en cada uno da un tirón
var _late := 1.0
var _vivo := 0.0


func _ready() -> void:
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * RADIO * 2.0
	mesh = q
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODIGO
	_mat.shader = _shader
	_mat.set_shader_parameter("ruido", Texturas.dar("ruido"))
	_mat.set_shader_parameter("tinte", Poderes.COLORES[Poderes.VIDA])
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true


func latir() -> void:
	_late = 1.0


func seguir(donde: Vector3, delta: float) -> void:
	global_position = Vector3(donde.x, 0.035, donde.z)
	_late = maxf(0.0, _late - delta * 2.0)
	_vivo = minf(1.0, _vivo + delta * 4.0)
	_mat.set_shader_parameter("late", _late)
	_mat.set_shader_parameter("vivo", _vivo)
