class_name Circulo
extends MeshInstance3D
## El ritmo, dibujado en el piso bajo el mago. Hay dos cosas y nada más:
##   · LA ZONA, quieta: una franja pintada. Mide justo lo que se perdona, y las runas del medio,
##     justo lo perfecto.
##   · LAS LÍNEAS, que se cierran desde afuera. Cuando una entra en la zona, se aprieta.
## Una nota que se mantiene es una línea con cola, como en el Guitar Hero: se suelta cuando la
## punta de la cola entra en la zona.

## Las formas de dibujarlo: se cambian con la C y quedan guardadas en Opciones.
const ESTILOS := [["Runas", "la de siempre"], ["Limpio", "aros perfectos; tiemblan sólo las runas"], ["Surco", "una zanja en el piso que se prende"],
	["Luz", "un charco de luz que se achica"], ["Polvo", "el hechizo chupa el polvo del piso"], ["Reloj", "las notas giran y se tocan adelante del mago"],
	["Latido", "el piso late bajo los pies"], ["Nada", "sin círculo: de oído y mirando al mago"]]
const NADA := 7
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
uniform int estilo = 0;
const float R = 1.2;
const float PASO = 1.1;

vec3 claro() { return mix(tinte, vec3(1.0), 0.8); }

// Cuánto hay de la cola de lo que se mantiene, de 0 a 1.
float cola(float f) {
	return cola_hasta > cola_desde ? step(cola_desde, f) * step(f, cola_hasta) * clamp(1.6 - f, 0.0, 1.0) : 0.0;
}

// Las líneas que se cierran.
float lineas(float f, float grueso, float blando) {
	float l = 0.0;
	for (int i = 0; i < cuantos; i++) {
		l = max(l, (1.0 - smoothstep(grueso, grueso + blando, abs(f - aros[i]))) * clamp(1.45 - aros[i], 0.0, 1.0));
	}
	return l;
}

// 0: una franja de color con runas, y líneas que se cierran.
vec4 runico(float f, float a, float sucio) {
	vec3 color = tinte * 0.75;
	float alfa = step(abs(f), zona) * (0.20 + 0.20 * encendido) * (0.8 + 0.4 * sucio);
	float alto = (f + centro) / (2.0 * centro);
	if (alto > 0.0 && alto < 1.0) {
		float runa = texture(runas, vec2(a + TIME * 0.012, 1.0 - alto)).a;
		alfa += 0.10 + 0.15 * encendido;
		color = mix(color, mix(tinte, vec3(1.0), 0.3 + perfecto * 0.7), runa);
		alfa = max(alfa, runa * (0.55 + 0.45 * encendido));
	}
	float c = cola(f) * 0.5;
	color = mix(color, mix(tinte, vec3(1.0), 0.25), c);
	alfa = max(alfa, c > 0.0 ? c + 0.15 : 0.0);
	float l = lineas(f, 0.026, 0.001);
	return vec4(mix(color, claro(), l), max(alfa, l));
}

// 1: lo mismo, limpio: todo redondo y parejo. Las runas quedan adentro, y lo que tiembla son ellas.
vec4 limpio(float f, float a, float r, float sucio) {
	float borde = 0.02;
	float alfa = (1.0 - smoothstep(zona, zona + borde, abs(f))) * (0.16 + 0.14 * encendido);
	vec3 color = tinte * 0.8;
	float medio = 1.0 - smoothstep(centro - borde, centro, abs(f));
	color = mix(color, mix(tinte, vec3(1.0), 0.15 + 0.85 * perfecto), medio);
	alfa = max(alfa, medio * (0.45 + 0.45 * encendido));
	float alto = (r + (sucio - 0.5) * temblor * 0.5 - 0.5) / 0.24;
	if (alto > 0.0 && alto < 1.0) {
		alfa = max(alfa, texture(runas, vec2(a - TIME * 0.02, 1.0 - alto)).a * 0.45);
	}
	float c = cola(f) * 0.5;
	color = mix(color, mix(tinte, vec3(1.0), 0.25), c);
	alfa = max(alfa, c);
	float l = lineas(f, 0.02, borde);
	return vec4(mix(color, claro(), l), max(alfa, l));
}

// 2: una zanja tallada en el piso. Lo que se cierra es brasa, y al llegar la zanja se prende.
vec4 surco(float f, float a, float sucio, vec2 p) {
	float grano = texture(ruido, p * 0.9).r;
	float hondo = 1.0 - smoothstep(centro * 1.1, centro * 1.5, abs(f) + (grano - 0.5) * 0.08);
	float grieta = step(abs(f), zona) * step(0.60, grano);
	vec3 color = mix(vec3(0.015), tinte, hondo * encendido * (0.5 + 0.5 * sucio));
	color = mix(color, vec3(1.0, 0.95, 0.85), hondo * perfecto * 0.7);
	float alfa = max(hondo * 0.85, grieta * (0.45 + 0.3 * encendido));
	float c = cola(f) * (0.25 + 0.5 * step(0.45, sucio));
	color = mix(color, tinte * 0.9, c);
	alfa = max(alfa, c);
	float l = lineas(f + (grano - 0.5) * 0.05, 0.035, 0.03) * (0.65 + 0.5 * sucio);
	return vec4(mix(color, mix(tinte, vec3(1.0, 0.9, 0.6), 0.55), l), max(alfa, l));
}

// 3: un charco de luz que se achica hasta entrar justo en un círculo de runas.
vec4 luz(float f, float a, float sucio) {
	float borde = cuantos > 0 ? aros[0] : -2.0;
	float ver = cuantos > 0 ? clamp(1.45 - borde, 0.0, 1.0) : 0.0;
	float adentro = 1.0 - smoothstep(borde - 0.01, borde + 0.02, f);
	vec3 color = mix(tinte, vec3(1.0), 0.25);
	float alfa = adentro * ver * (0.10 + 0.16 * smoothstep(borde - 0.7, borde, f));
	float alto = (f + centro) / (2.0 * centro);
	if (alto > 0.0 && alto < 1.0) {
		float runa = texture(runas, vec2(a + TIME * 0.012, 1.0 - alto)).a;
		color = mix(color, mix(tinte, vec3(1.0), 0.4 + 0.6 * perfecto), runa);
		alfa = max(alfa, runa * (0.6 + 0.4 * encendido));
		alfa = max(alfa, 0.5 * perfecto);
	}
	alfa = max(alfa, step(abs(f), zona) * 0.16 * encendido);
	alfa = max(alfa, cola(f) * 0.35);
	float l = lineas(f, 0.012, 0.03);
	return vec4(mix(color, claro(), l), max(alfa, l * 0.9));
}

// 4: polvo que el hechizo chupa del piso. Se siente más de lo que se lee.
vec4 polvo(float f, float a, float sucio) {
	float hilos = texture(ruido, vec2(a * 5.0, f * 0.30 + TIME * 0.25)).r;
	vec3 color = mix(tinte, vec3(0.8, 0.75, 0.7), 0.45);
	float alfa = exp(-f * f / (centro * centro * 0.8)) * (0.16 + 0.45 * encendido);
	color = mix(color, vec3(1.0), perfecto * exp(-f * f / 0.02));
	alfa = max(alfa, cola(f) * 0.6 * step(0.42, hilos));
	for (int i = 0; i < cuantos; i++) {
		float d = f - aros[i];
		float nube = exp(-d * d / (d > 0.0 ? 0.030 : 0.004)) * clamp(1.45 - aros[i], 0.0, 1.0);
		alfa = max(alfa, nube * smoothstep(0.30, 0.62, hilos + 0.28 * nube) * 0.85);
	}
	return vec4(color, alfa);
}

// 5: un reloj. Las notas dan vuelta por el círculo y se tocan cuando llegan adelante.
vec4 reloj(float a, float r, float sucio) {
	const float VUELTA = 0.25;  // por pulso
	float g = (fract(a + 0.5) - 0.5) / VUELTA;  // en pulsos; 0 es adelante del mago: atrás lo tapa el cuerpo
	float lejos = abs(r - R) / 0.2;
	float pista = 1.0 - smoothstep(0.85, 1.0, lejos);
	vec3 color = tinte * 0.5;
	float alfa = pista * 0.22;
	float puerta = pista * (1.0 - smoothstep(zona, zona + 0.015, abs(g)));
	color = mix(color, tinte * 0.8, puerta);
	alfa = max(alfa, puerta * (0.45 + 0.2 * encendido));
	float justo = (1.0 - smoothstep(centro, centro + 0.015, abs(g))) * (1.0 - smoothstep(1.3, 1.45, lejos));
	color = mix(color, mix(tinte, vec3(1.0), 0.2 + 0.8 * perfecto), justo);
	alfa = max(alfa, justo * (0.5 + 0.4 * encendido));
	float c = pista * cola(g) * 0.6;
	color = mix(color, mix(tinte, vec3(1.0), 0.25), c);
	alfa = max(alfa, c);
	for (int i = 0; i < cuantos; i++) {
		vec2 d = vec2((g - aros[i]) * VUELTA * TAU * R, r - R);
		float bola = (1.0 - smoothstep(0.17, 0.20, length(d))) * clamp((1.6 - aros[i]) * 3.0, 0.0, 1.0);
		color = mix(color, claro(), bola);
		alfa = max(alfa, bola);
	}
	return vec4(color, alfa);
}

// 6: nada que leer: el piso late bajo los pies, y destella en el momento justo.
vec4 latido(float r, float sucio) {
	float cerca = 0.0;
	for (int i = 0; i < cuantos; i++) {
		cerca = max(cerca, 1.0 - min(1.0, abs(aros[i]) * (aros[i] < 0.0 ? 3.0 : 1.0)));
	}
	float mantiene = cola_hasta > cola_desde ? 0.35 : 0.0;
	float ancho = 0.75 + 0.55 * cerca * cerca;
	float halo = 1.0 - smoothstep(ancho * 0.35, ancho, r + (sucio - 0.5) * 0.15);
	vec3 color = mix(tinte, vec3(1.0), perfecto * 0.5);
	float anillo = (1.0 - smoothstep(0.03, 0.06, abs(r - ancho))) * perfecto;
	return vec4(color, max(halo * max(mantiene, 0.10 + 0.65 * cerca * cerca), anillo));
}

void fragment() {
	bool suave = estilo == 1 || estilo == 3 || estilo == 5;
	vec2 p = suave ? UV : (floor(UV * 256.0) + 0.5) / 256.0;
	p = (p - 0.5) * lado;
	float a = atan(p.x, -p.y) / TAU + 0.5;
	float r = length(p);
	float sucio = texture(ruido, p * 0.35 + vec2(TIME * 0.11, TIME * 0.07)).r;
	float movido = r + (sucio - 0.5) * temblor * 0.45;
	float f = (movido - R) / PASO;  // en pulsos: 0 es el momento justo
	vec4 c;
	if (estilo == 1) {
		c = limpio((r + (sucio - 0.5) * max(0.0, temblor - 0.6) * 0.3 - R) / PASO, a, r, sucio);
	} else if (estilo == 2) {
		c = surco(f, a, sucio, p);
	} else if (estilo == 3) {
		c = luz(f, a, sucio);
	} else if (estilo == 4) {
		c = polvo(f, a, sucio);
	} else if (estilo == 5) {
		c = reloj(a, movido, sucio);
	} else if (estilo == 6) {
		c = latido(movido, sucio);
	} else {
		c = runico(f, a, sucio);
	}
	float g = step(abs(f - (1.0 - golpe) * 0.55), 0.05) * golpe;
	ALBEDO = mix(c.rgb, tinte, g) * 1.15;
	ALPHA = clamp(max(c.a, g * 0.9) * vivo, 0.0, 1.0);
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
	visible = Opciones.circulo != NADA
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
	if c.pide():
		var antes := 0.0
		for n: Array in c.proximas():
			if n[0] < 1.45 and aros.size() < MAX_AROS:
				aros.append(n[0])
			if n[1] == Conjuro.SOLTAR:
				cola = Vector2(antes, n[0])
			antes = maxf(0.0, n[0])
	_mat.set_shader_parameter("estilo", Opciones.circulo)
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
