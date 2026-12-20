class_name Circulo
extends MeshInstance3D
## El ritmo, dibujado en el piso bajo el mago. Hay dos cosas y nada más:
##   · LA ZONA, quieta: una franja pintada. Mide justo lo que se perdona, y las runas del medio,
##     justo lo perfecto.
##   · LAS LÍNEAS, que se cierran desde afuera. Cuando una entra en la zona, se aprieta.
## Una nota que se mantiene es una línea con cola, como en el Guitar Hero: se suelta cuando la
## punta de la cola entra en la zona.

const LADO := 5.6
const MAX_AROS := 6
const CODIGO := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D runas : repeat_enable, filter_nearest;
uniform sampler2D ruido : repeat_enable, filter_nearest;
uniform vec3 tinte = vec3(1.0);
uniform float lado = 5.6;
uniform float vivo = 0.0;
uniform float encendido = 0.0;
uniform float perfecto = 0.0;
uniform float golpe = 0.0;
uniform float temblor = 0.0;
uniform float cola_desde = -1.0;
uniform float cola_hasta = -1.0;
uniform float zona = 0.25;
uniform float centro = 0.10;
uniform float aros[6];
uniform int cuantos = 0;
const float R = 1.2;
const float PASO = 1.1;

void fragment() {
	vec2 p = (floor(UV * 256.0) + 0.5) / 256.0;
	p = (p - 0.5) * lado;
	float a = atan(p.x, -p.y) / TAU + 0.5;
	float r = length(p);
	float sucio = texture(ruido, p * 0.35 + vec2(TIME * 0.11, TIME * 0.07)).r;
	r += (sucio - 0.5) * temblor * 0.45;
	float f = (r - R) / PASO;  // en pulsos: 0 es el momento justo

	// La zona: un área de color, sin bordes dibujados.
	vec3 color = tinte * 0.75;
	float alfa = step(abs(f), zona) * (0.20 + 0.20 * encendido) * (0.8 + 0.4 * sucio);
	float alto = (f + centro) / (2.0 * centro);
	if (alto > 0.0 && alto < 1.0) {
		float runa = texture(runas, vec2(a + TIME * 0.012, 1.0 - alto)).a;
		alfa += 0.10 + 0.15 * encendido;
		color = mix(color, mix(tinte, vec3(1.0), 0.3 + perfecto * 0.7), runa);
		alfa = max(alfa, runa * (0.55 + 0.45 * encendido));
	}
	// La cola de lo que se mantiene.
	if (cola_hasta > cola_desde && f > cola_desde && f < cola_hasta) {
		float ver = 0.5 * clamp(1.6 - f, 0.0, 1.0);
		color = mix(color, mix(tinte, vec3(1.0), 0.25), ver);
		alfa = max(alfa, ver + 0.15);
	}
	// Las líneas: casi blancas, para que nunca se confundan con la zona.
	for (int i = 0; i < cuantos; i++) {
		float cerca = clamp(1.45 - aros[i], 0.0, 1.0);
		float l = step(abs(f - aros[i]), 0.026) * cerca;
		color = mix(color, mix(tinte, vec3(1.0), 0.8), l);
		alfa = max(alfa, l);
	}
	float g = step(abs(f - (1.0 - golpe) * 0.55), 0.05) * golpe;
	color = mix(color, tinte, g);
	alfa = max(alfa, g * 0.9);
	ALBEDO = color * 1.15;
	ALPHA = clamp(alfa * vivo, 0.0, 1.0);
}"""

var _mat := ShaderMaterial.new()
var opaco := 1.0  # el de un amigo se ve más apagado
var _vivo := 0.0
var _golpe := 0.0
var _encendido := 0.0
var _roto := 0.0
var _tinte := Color.WHITE


func _ready() -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * LADO
	mesh = plano
	_mat.shader = Shader.new()
	_mat.shader.code = CODIGO
	_mat.set_shader_parameter("runas", Texturas.dar("runas"))
	_mat.set_shader_parameter("ruido", Texturas.dar("ruido"))
	_mat.set_shader_parameter("lado", LADO)
	_mat.set_shader_parameter("zona", Conjuro.MARGEN_BIEN)
	_mat.set_shader_parameter("centro", Conjuro.MARGEN_PERFECTO)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true


func golpear(color: Color, perfecto: bool) -> void:
	_tinte = color
	_golpe = 1.0 if perfecto else 0.6


func romper() -> void:
	_roto = 1.0


func actualizar(c: Conjuro, donde: Vector3, delta: float) -> void:
	global_position = Vector3(donde.x, 0.045, donde.z)
	var andando := c.activo() or c.espera_racha >= 0.0
	var meta := 0.0
	if andando:
		meta = 1.0 if c.activo() else 0.45
	_vivo = move_toward(_vivo, meta, delta * (8.0 if meta > 0.0 else 3.0))
	_golpe = maxf(0.0, _golpe - delta * 4.0)
	_roto = maxf(0.0, _roto - delta * 1.6)
	var calidad := c.ahora() if andando else Conjuro.MAL
	_encendido = move_toward(_encendido, [0.0, 0.55, 1.0][calidad], delta * 14.0)

	var aros := PackedFloat32Array()
	var cola := Vector2(-1, -1)
	if andando and (c.figura != -1 or c.rayo > 0.0 or not c.completo()):
		var antes := 0.0
		for n: Array in c.proximas():
			if n[0] < 1.45 and aros.size() < MAX_AROS:
				aros.append(n[0])
			if n[1] == Conjuro.SOLTAR:
				cola = Vector2(antes, n[0])
			antes = maxf(0.0, n[0])
	_mat.set_shader_parameter("cuantos", aros.size())
	aros.resize(MAX_AROS)
	_mat.set_shader_parameter("aros", aros)
	_mat.set_shader_parameter("cola_desde", cola.x)
	_mat.set_shader_parameter("cola_hasta", cola.y)
	# Cuanto más la dejás esperar, más se deforma.
	var espera := c.tiempo / c.periodo() if c.figura == -1 and c.activo() and c.rayo <= 0.0 else 1.2 + 2.0 * (maxf(0.0, c.calor() - 0.5) if c.con_frase() else c.calor())
	_mat.set_shader_parameter("temblor", clampf((espera - 1.2) * 0.6, 0.0, 1.5) + _roto * 2.0)
	_mat.set_shader_parameter("tinte", _tinte.lerp(Color(1, 0.12, 0.08), maxf(_roto, clampf((espera - 1.5) * 0.6, 0.0, 1.0))))
	_mat.set_shader_parameter("encendido", _encendido)
	_mat.set_shader_parameter("perfecto", 1.0 if calidad == Conjuro.PERFECTO else 0.0)
	_mat.set_shader_parameter("golpe", _golpe)
	_mat.set_shader_parameter("vivo", maxf(_vivo, _roto) * opaco)
