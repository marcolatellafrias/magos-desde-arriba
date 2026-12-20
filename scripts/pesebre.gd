class_name Pesebre
extends Node3D
## Lo que se prende en una ruina. Todo de la misma piedra, sin color: el elemento se sabe por el signo
## grabado. Al acertar, el signo se enciende apenas. El de cualquiera lleva un círculo.
## Hay cuatro estilos, que se cambian con una perilla:
##   ESTELAS   lajas paradas con el signo y una inscripción
##   BRASEROS  un cuenco con cenizas y una tablita; al acertar, un fuego bajo
##   IDOLOS    cabezas de piedra que miran para arriba; se les encienden los ojos
##   LOSAS     piedras chatas en el piso; la luz sale por lo grabado

enum { ESTELAS, BRASEROS, IDOLOS, LOSAS }
const PIEDRA := Color(0.35, 0.345, 0.35)
const HUECO := Color(0.12, 0.117, 0.12)
## La luz corre por el tallado desde una punta, queda en el fondo y late apenas, despareja.
const TALLADO := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float va = 0.0;
uniform bool al_reves = false;
uniform vec3 tono : source_color;
uniform vec3 hueco : source_color;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float lleno = smoothstep(0.0, 0.15, va * 1.15 - (al_reves ? 1.0 - UV.x : UV.x));
	float costado = abs(UV.y * 2.0 - 1.0);
	float late = 0.6 + 0.2 * sin(TIME * 1.1 + p.x * 13.0 + sin(p.y * 17.0 + TIME * 0.4) * 2.0);
	ALBEDO = mix(hueco, tono * late * (1.0 - 0.6 * costado * costado), lleno);
}"""
static var _tallado: Shader

var poder := 0
var estilo := ESTELAS
var alto := 0.0  # cuánto se levanta del piso
var _signo: ShaderMaterial
var _ojos: StandardMaterial3D
var _fuego: Hoguera
var _polvo: CPUParticles3D
var _cae: CPUParticles3D
var _luz := OmniLight3D.new()
var _va := 0.0
var _meta := 0.0
var _golpe := 0.0  # recién acertada: la luz salta y se calma


static func de(cual: int, como: int, altura: float) -> Pesebre:
	var p := Pesebre.new()
	p.poder = cual
	p.estilo = como
	p.alto = altura
	return p


## El color de cada elemento, gastado. Nada grita.
static func tono(cual: int) -> Color:
	match cual:
		Hoguera.CUALQUIERA:
			return Color(0.74, 0.7, 0.62)
		Poderes.FUEGO:
			return Color(0.8, 0.4, 0.22)
		Poderes.VIENTO:
			return Color(0.45, 0.66, 0.58)
		Poderes.TIEMPO:
			return Color(0.78, 0.62, 0.3)
	return (Poderes.COLORES[cual] as Color).lerp(Color(0.6, 0.58, 0.55), 0.45)


## El signo de cada uno, en un cuadrado de -0.5 a 0.5, con la y para arriba.
static func lineas(cual: int) -> Array[PackedVector2Array]:
	var res: Array[PackedVector2Array] = []
	match cual:
		Hoguera.CUALQUIERA:
			var c := PackedVector2Array()
			for k in 21:
				c.append(Vector2.from_angle(TAU * k / 20.0) * 0.4)
			res.append(c)
		Poderes.FUEGO:
			res.append(PackedVector2Array([Vector2(-0.46, -0.4), Vector2(0, 0.5), Vector2(0.46, -0.4), Vector2(-0.46, -0.4)]))
		Poderes.VIENTO:
			var c := PackedVector2Array()
			for k in 31:
				c.append(Vector2.from_angle(-0.6 + TAU * 1.6 * k / 30.0) * lerpf(0.06, 0.48, k / 30.0))
			res.append(c)
		Poderes.TIEMPO:
			res.append(PackedVector2Array([Vector2(-0.36, 0.48), Vector2(0.36, 0.48), Vector2(-0.36, -0.48), Vector2(0.36, -0.48), Vector2(-0.36, 0.48)]))
		Poderes.TELEQUINESIS:  # un ojo
			res.append(_arco(Vector2(0, -0.3), 0.6, 0.55, PI - 0.55))
			res.append(_arco(Vector2(0, 0.3), 0.6, -0.55, 0.55 - PI))
			res.append(_arco(Vector2.ZERO, 0.11, 0, TAU))
		Poderes.RAYO:
			res.append(PackedVector2Array([Vector2(0.16, 0.5), Vector2(-0.26, 0.0), Vector2(0.24, 0.02), Vector2(-0.16, -0.5)]))
		Poderes.PIEDRA:
			res.append(PackedVector2Array([Vector2(-0.22, 0.4), Vector2(0.24, 0.42), Vector2(0.47, 0.02), Vector2(0.26, -0.4), Vector2(-0.24, -0.4), Vector2(-0.46, -0.04), Vector2(-0.22, 0.4)]))
			res.append(PackedVector2Array([Vector2(-0.22, 0.4), Vector2(0.02, 0.06), Vector2(0.47, 0.02)]))
			res.append(PackedVector2Array([Vector2(0.02, 0.06), Vector2(-0.24, -0.4)]))
		Poderes.ECO:  # algo, y lo que repite
			for k in 3:
				res.append(_arco(Vector2(-0.36, 0), 0.22 + 0.28 * k, -0.8, 0.8))
		Poderes.PORTAL:
			var puerta := PackedVector2Array([Vector2(-0.32, -0.46)])
			puerta.append_array(_arco(Vector2(0, 0.14), 0.32, PI, 0))
			puerta.append(Vector2(0.32, -0.46))
			res.append(puerta)
			res.append(PackedVector2Array([Vector2(-0.46, -0.46), Vector2(0.46, -0.46)]))
		Poderes.HIELO:
			for k in 3:
				var v := Vector2.from_angle(PI / 2.0 + k * PI / 3.0) * 0.48
				res.append(PackedVector2Array([v, -v]))
				for s: float in [-1.0, 1.0]:
					res.append(PackedVector2Array([s * v + s * v.rotated(0.9) * 0.36 - s * v * 0.3, s * v * 0.6, s * v + s * v.rotated(-0.9) * 0.36 - s * v * 0.3]))
		Poderes.VIDA:  # la cruz con asa
			var asa := PackedVector2Array([Vector2(0, 0.02)])
			asa.append_array(_arco(Vector2(0, 0.28), 0.19, -PI / 2.0 + 0.5, PI * 1.5 - 0.5))
			asa.append(Vector2(0, 0.02))
			res.append(asa)
			res.append(PackedVector2Array([Vector2(0, 0.02), Vector2(0, -0.5)]))
			res.append(PackedVector2Array([Vector2(-0.32, -0.04), Vector2(0.32, -0.04)]))
		Poderes.LUZ:
			res.append(_arco(Vector2.ZERO, 0.19, 0, TAU))
			for k in 8:
				var v := Vector2.from_angle(TAU * k / 8.0)
				res.append(PackedVector2Array([v * 0.31, v * 0.48]))
		Poderes.PLANTA:
			res.append(PackedVector2Array([Vector2(0, -0.48), Vector2(0, 0.1)]))
			for s: float in [-1.0, 1.0]:
				res.append(PackedVector2Array([Vector2(0, -0.12), Vector2(s * 0.3, -0.04), Vector2(s * 0.44, 0.26), Vector2(s * 0.14, 0.18), Vector2(0, -0.12)]))
			res.append(PackedVector2Array([Vector2(0, 0.1), Vector2(-0.12, 0.3), Vector2(0, 0.5), Vector2(0.12, 0.3), Vector2(0, 0.1)]))
		Poderes.NECROMANCIA:  # la luna que se apaga
			var luna := _arco(Vector2.ZERO, 0.46, 0.75, TAU - 0.75)
			luna.append_array(_arco(Vector2(0.2, 0), 0.34, -1.16, -TAU + 1.16))
			luna.append(luna[0])
			res.append(luna)
		Poderes.ESPIRITU:
			var alma := PackedVector2Array([Vector2(-0.34, -0.46)])
			alma.append_array(_arco(Vector2(0, 0.14), 0.34, PI, 0))
			alma.append_array(PackedVector2Array([Vector2(0.34, -0.46), Vector2(0.17, -0.28), Vector2(0, -0.46), Vector2(-0.17, -0.28), Vector2(-0.34, -0.46)]))
			res.append(alma)
			for s: float in [-1.0, 1.0]:
				res.append(PackedVector2Array([Vector2(s * 0.12, 0.2), Vector2(s * 0.12, 0.08)]))
		_:
			res.append(PackedVector2Array([Vector2(0, 0.48), Vector2(0.4, 0), Vector2(0, -0.48), Vector2(-0.4, 0), Vector2(0, 0.48)]))
	return res


static func _arco(centro: Vector2, r: float, desde: float, hasta: float) -> PackedVector2Array:
	var res := PackedVector2Array()
	for k in 17:
		res.append(centro + Vector2.from_angle(lerpf(desde, hasta, k / 16.0)) * r)
	return res


## El trazo, gastado: no tiene el mismo ancho en todos lados. En la UV van el avance y el costado.
static func _malla_signo(cual: int, tam: float) -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var todas := Pesebre.lineas(cual)
	var total := 0.0
	for l in todas:
		for i in l.size() - 1:
			total += l[i].distance_to(l[i + 1])
	var va := 0.0
	for l in todas:
		for i in l.size() - 1:
			var largo := l[i].distance_to(l[i + 1])
			var partes := maxi(1, int(largo / 0.07))
			var d := (l[i + 1] - l[i]).normalized()
			for k in partes:
				var a := l[i].lerp(l[i + 1], float(k) / partes) * tam
				var b := l[i].lerp(l[i + 1], float(k + 1) / partes) * tam
				var g := tam * (0.05 + 0.02 * sin(a.x * 57.0 + a.y * 91.0 + cual))
				var al := d.orthogonal() * g
				a -= d * g * 0.6
				b += d * g * 0.6
				var u0 := (va + largo * k / partes) / total
				var u1 := (va + largo * (k + 1) / partes) / total
				for q: Array in [[a - al, u0, 0], [b - al, u1, 0], [b + al, u1, 1], [a - al, u0, 0], [b + al, u1, 1], [a + al, u0, 1]]:
					t.set_normal(Vector3.BACK)
					t.set_uv(Vector2(q[1], q[2]))
					t.add_vertex(Vector3(q[0].x, q[0].y, 0))
			va += largo
	return t.commit()


## Un bloque que se angosta para arriba, apoyado en y = 0.
static func _bloque(abajo: Vector2, arriba: Vector2, alto_: float) -> ArrayMesh:
	var v: Array[Vector3] = []
	for q: Array in [[abajo, 0.0], [arriba, alto_]]:
		for e: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			v.append(Vector3(e.x * q[0].x / 2.0, q[1], e.y * q[0].y / 2.0))
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Array in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7]]:
		t.set_normal((v[c[1]] - v[c[0]]).cross(v[c[3]] - v[c[0]]).normalized())
		for k: int in [0, 2, 1, 0, 3, 2]:
			t.add_vertex(v[c[k]])
	return t.commit()


## Un punto de la cara de adelante de un bloque, a esa parte de su altura, mirando como la cara.
func _cara(abajo: Vector2, arriba: Vector2, alto_: float, base: float, parte: float, padre: Node3D = self) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(0, base + alto_ * parte, lerpf(abajo.y, arriba.y, parte) / 2.0)
	n.rotation.x = -atan2((abajo.y - arriba.y) / 2.0, alto_)
	padre.add_child(n)
	return n


func _ready() -> void:
	rotation.y = 0.13 * sin(position.x * 7.0 + position.z * 3.0)  # el tiempo las movió
	var sale := Vector3.ZERO  # de dónde sale la luz
	match estilo:
		ESTELAS:
			sale = _estela()
		BRASEROS:
			sale = _brasero()
		IDOLOS:
			sale = _idolo()
		LOSAS:
			sale = _losa()
	_luz.light_color = Pesebre.tono(poder)
	_luz.omni_range = 2.2
	_luz.light_energy = 0.0
	_luz.position = sale + Vector3(0, 0.15, 0.25)
	add_child(_luz)
	_particulas(sale)


## Lo que suelta prendida: pocas y chicas, y cada elemento a su manera. Al prenderse, además, se
## desprende el polvo que tapaba lo grabado.
func _particulas(sale: Vector3) -> void:
	var c := Pesebre.tono(poder).srgb_to_linear()
	var nada := Color(c, 0.0)
	var p: CPUParticles3D
	match poder:
		Poderes.FUEGO:  # brasas que suben y se apagan
			p = Efectos._emisor("chispa", true, 1, 5, 2.0, 0.05, 0.3, [nada, Color(c, 0.9), Color(c * 0.5, 0.7), nada])
			p.direction = Vector3.UP
			p.spread = 25.0
			p.initial_velocity_min = 0.25
			p.initial_velocity_max = 0.6
			p.gravity = Vector3(0.1, 0.1, 0)
		Poderes.VIENTO:  # polvo que gira alrededor
			p = Efectos._emisor("brillo", true, 1, 9, 2.6, 0.05, 0.6, [nada, Color(c, 0.6), nada])
			p.direction = Vector3.RIGHT
			p.spread = 180.0
			p.flatness = 1.0
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 0.5
			p.radial_accel_min = -1.2
			p.radial_accel_max = -0.8
			p.tangential_accel_min = 0.7
			p.tangential_accel_max = 1.0
			p.gravity = Vector3(0, 0.12, 0)
		Poderes.TIEMPO:  # arena que cae para arriba, cada vez más lenta
			p = Efectos._emisor("chispa", true, 1, 10, 2.8, 0.03, 1.0, [nada, Color(c, 0.8), Color(c, 0.8), nada])
			p.direction = Vector3.UP
			p.spread = 2.0
			p.initial_velocity_min = 0.5
			p.initial_velocity_max = 0.7
			p.damping_min = 0.22
			p.damping_max = 0.25
			p.gravity = Vector3.ZERO
		_:  # polvo quieto en el aire
			p = Efectos._emisor("brillo", true, 1, 6, 3.2, 0.05, 0.8, [nada, Color(c, 0.5), nada])
			p.spread = 180.0
			p.initial_velocity_min = 0.03
			p.initial_velocity_max = 0.12
			p.gravity = Vector3(0, 0.03, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.28
	p.position = sale
	p.emitting = false
	add_child(p)
	_polvo = p
	_cae = Efectos._emisor("bocanada", false, 4, 9, 1.1, 0.13, 2.0, [Color(0.2, 0.19, 0.18, 0.5), Color(0.16, 0.155, 0.15, 0.3), Color(0.14, 0.14, 0.14, 0)])
	_cae.one_shot = true
	_cae.explosiveness = 0.85
	_cae.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_cae.emission_sphere_radius = 0.25
	_cae.direction = Vector3(0, 0.2, 1)
	_cae.spread = 40.0
	_cae.initial_velocity_min = 0.2
	_cae.initial_velocity_max = 0.6
	_cae.gravity = Vector3(0, -1.3, 0)
	_cae.position = sale
	_cae.emitting = false
	add_child(_cae)


## Unos cascotes al pie: hace mucho que están ahí.
func _cascotes(lejos: float) -> void:
	for k in 3:
		var a := 0.5 + k * 1.1 + position.x
		_pieza(Efectos.piedra(k), PIEDRA.darkened(0.2), Vector3(cos(a) * lejos, 0.04, absf(sin(a)) * lejos)).scale = Vector3.ONE * (0.13 + 0.05 * k)


func _estela() -> Vector3:
	var h := 1.3 + alto * 0.5
	var abajo := Vector2(0.98, 0.72)
	var arriba := Vector2(0.74, 0.16)
	_pieza(Pesebre._bloque(Vector2(1.2, 0.95), Vector2(1.08, 0.84), 0.14), PIEDRA.darkened(0.25), Vector3.ZERO)
	_pieza(Pesebre._bloque(abajo, arriba, h), PIEDRA, Vector3(0, 0.12, 0))
	_pieza(Pesebre._bloque(Vector2(0.5, 0.16), Vector2(0.34, 0.1), 0.16), PIEDRA, Vector3(-0.1, 0.12 + h, 0))  # la punta, rota
	var cara := _cara(abajo, arriba, h, 0.12, 0.68)
	_grabar(Vector3(0, 0, 0.006), 0.5, cara)
	for k in 3:  # la inscripción
		for q in 3:
			var ancho := 0.09 + 0.08 * fmod(k * 1.7 + q * 2.3 + absf(position.x), 1.0)
			_pieza(Efectos.caja(Vector3(ancho, 0.025, 0.008)), PIEDRA.darkened(0.4), Vector3(-0.2 + q * 0.2, -0.42 - k * 0.09, 0), cara)
	_cascotes(0.75)
	return cara.position + Vector3(0, 0, 0.08)


## Un bloque ahuecado arriba. El signo está tallado en el frente, en un rebaje de la misma piedra.
func _brasero() -> Vector3:
	var h := 0.72 + alto * 0.6
	var abajo := Vector2(1.16, 1.16)
	var arriba := Vector2(0.86, 0.74)
	_pieza(Pesebre._bloque(Vector2(1.34, 1.34), Vector2(1.24, 1.24), 0.12), PIEDRA.darkened(0.25), Vector3.ZERO)
	_pieza(Pesebre._bloque(abajo, arriba, h), PIEDRA, Vector3(0, 0.1, 0))
	var y := 0.1 + h
	_pieza(Ruina._redondo(0.33, 0.02, 9), HUECO, Vector3(0, y, 0))
	for k in 5:  # carbones viejos
		var a := TAU * k / 5.0
		_pieza(Efectos.piedra(k), Color(0.15, 0.14, 0.14), Vector3(cos(a) * 0.17, y + 0.02, sin(a) * 0.17)).scale = Vector3.ONE * 0.17
	var cara := _cara(abajo, arriba, h, 0.1, 0.5)
	_pieza(Efectos.caja(Vector3(0.64, 0.6, 0.004)), PIEDRA.darkened(0.16), Vector3.ZERO, cara)
	_grabar(Vector3(0, 0, 0.008), 0.46, cara)
	_cascotes(0.85)
	_fuego = Hoguera.de(poder, 0.55)
	_fuego.tinte = Pesebre.tono(poder)
	_fuego.position.y = y + 0.06
	add_child(_fuego)
	return Vector3(0, y + 0.2, 0.1)


## Una cabeza derecha, hundida en el piso. La frente se va para atrás, y ahí tiene el signo.
func _idolo() -> Vector3:
	var y := 0.1 + alto * 0.7
	_pieza(Pesebre._bloque(Vector2(1.16, 1.2), Vector2(1.06, 1.1), y), PIEDRA.darkened(0.22), Vector3.ZERO)
	var abajo := Vector2(0.84, 1.04)
	var medio := Vector2(0.88, 0.84)
	_pieza(Pesebre._bloque(abajo, medio, 0.64), PIEDRA, Vector3(0, y, 0))
	_pieza(Pesebre._bloque(Vector2(0.98, 0.98), Vector2(0.94, 0.86), 0.12), PIEDRA.darkened(0.06), Vector3(0, y + 0.6, 0))  # las cejas
	var frente := Vector2(0.88, 0.84)
	var punta := Vector2(0.66, 0.26)
	_pieza(Pesebre._bloque(frente, punta, 0.66), PIEDRA.lightened(0.02), Vector3(0, y + 0.72, 0))
	for s: float in [-1.0, 1.0]:  # las orejas
		_pieza(Pesebre._bloque(Vector2(0.12, 0.34), Vector2(0.1, 0.26), 0.5), PIEDRA.darkened(0.1), Vector3(s * 0.47, y + 0.14, -0.05))
	var cara := _cara(abajo, medio, 0.64, y, 0.5)
	_pieza(Pesebre._bloque(Vector2(0.24, 0.3), Vector2(0.12, 0.12), 0.44), PIEDRA.lightened(0.03), Vector3(0, -0.16, 0), cara)
	_pieza(Efectos.caja(Vector3(0.34, 0.035, 0.01)), HUECO, Vector3(0, -0.23, 0), cara)
	for s: float in [-1.0, 1.0]:
		var ojo := _pieza(Efectos.caja(Vector3(0.2, 0.1, 0.01)), HUECO, Vector3(s * 0.24, 0.08, 0), cara)
		if _ojos == null:
			_ojos = ojo.material_override
		ojo.material_override = _ojos
	var arriba := _cara(frente, punta, 0.66, y + 0.72, 0.46)
	_grabar(Vector3(0, 0, 0.006), 0.46, arriba)
	_cascotes(0.8)
	return arriba.position + Vector3(0, 0, 0.1)


func _losa() -> Vector3:
	var y := 0.14 + alto * 0.45
	_pieza(Ruina._redondo(0.72, y, 8), PIEDRA.darkened(0.18), Vector3(0, y / 2.0, 0))
	_pieza(Ruina._redondo(0.62, 0.05, 8), PIEDRA, Vector3(0, y + 0.02, 0))
	var arriba := Node3D.new()
	arriba.position.y = y + 0.05
	arriba.rotation.x = -PI / 2.0
	add_child(arriba)
	_grabar(Vector3.ZERO, 0.68, arriba)
	return Vector3(0, y + 0.12, 0)


## El material de algo tallado que se enciende de una punta a la otra, con `va` de 0 a 1.
static func tallado(cual: int) -> ShaderMaterial:
	if _tallado == null:
		_tallado = Shader.new()
		_tallado.code = TALLADO
	var m := ShaderMaterial.new()
	m.shader = _tallado
	m.set_shader_parameter("tono", Pesebre.tono(cual))
	m.set_shader_parameter("hueco", HUECO)
	m.set_shader_parameter("va", 0.0)
	return m


func _grabar(donde: Vector3, tam: float, padre: Node3D) -> void:
	var malla := Pesebre._malla_signo(poder, tam)
	# el borde de abajo del tallado agarra la luz
	var borde := _pieza(malla, PIEDRA.lightened(0.14), donde + Vector3(0.008, -0.014, -0.002) * tam * 2.0, padre)
	borde.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(borde.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	var s := _pieza(malla, HUECO, donde, padre)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_signo = Pesebre.tallado(poder)
	s.material_override = _signo


func _pieza(malla: Mesh, color: Color, donde: Vector3, padre: Node3D = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = Efectos.mate(color)
	m.position = donde
	padre.add_child(m)
	return m


## Cuánto de lo grabado está encendido. Con varias vueltas, se llena un poco en cada una.
func llenar(cuanto: float) -> void:
	if is_equal_approx(cuanto, _meta):
		return
	if cuanto > _meta:
		_cae.restart()
		_golpe = 1.0
	_meta = cuanto
	_polvo.emitting = cuanto > 0.0
	if _fuego != null:
		_fuego.prender(cuanto > 0.0)


func _process(delta: float) -> void:
	if _va == 0.0 and _meta == 0.0:
		_luz.visible = false
		return
	_va = move_toward(_va, _meta, delta * (2.2 if _meta > _va else 1.2))
	_golpe = move_toward(_golpe, 0.0, delta * 2.0)
	var c := Pesebre.tono(poder)
	var respira := _va * (0.9 + 0.1 * sin(Time.get_ticks_msec() * 0.002 + position.x * 3.0))
	_signo.set_shader_parameter("va", _va)
	if _ojos != null:
		_ojos.emission_enabled = true
		_ojos.emission = c
		_ojos.emission_energy_multiplier = respira * 0.5
	_luz.visible = _va > 0.0
	_luz.light_energy = respira * 0.28 + _golpe * 0.5
