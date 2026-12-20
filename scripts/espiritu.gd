class_name Espiritu
extends Enemigo
## Un soldado fantasma que pelea para el que lo invocó. La potencia con que salió decide el
## tamaño, la vida y el golpe; los otros elementos del golpe le encienden la espada, y cada
## espadazo lleva lo mismo que llevaría una bola con esos elementos.

const APARECE := 0.5
const SE_VA := 1.5

var golpe: Golpe
var _cuerpo := ShaderMaterial.new()
var _filo := ShaderMaterial.new()
var _tinte: Color
var _resto := 0.0  # lo que le queda, en cada máquina, para verlo irse
var _edad := 0.0


func _init() -> void:
	tipo = ESPIRITU


func _datos() -> Dictionary:
	var d: Dictionary = TIPOS[ESPIRITU].duplicate()
	var p := golpe.potencia
	var piedra := golpe.mod(Poderes.PIEDRA)
	d.talla = minf(4.2, 0.55 + 0.26 * p)
	d.peso = d.talla * d.talla * (1.0 + 0.4 * piedra)
	d.vida = (30.0 + 24.0 * p) * (1.0 + 0.35 * piedra)
	d.dano = 5.0 + 3.2 * p
	d.alcance = 0.8 + 0.85 * d.talla
	d.rapidez = minf(9.0, 3.6 * (1.0 + 0.3 * golpe.mod(Poderes.VIENTO)) / (1.0 + 0.12 * piedra))
	d.aviso = 0.3 + 0.1 * d.talla
	return d


func _ready() -> void:
	super()
	var color := golpe.color_mod()
	_tinte = Poderes.COLORES[Poderes.ESPIRITU].lerp(color, 0.3)
	for d: Array in [[_cuerpo, _tinte], [_filo, color]]:
		var s := Shader.new()
		s.code = Ascenso.CODIGO_GIGANTE
		d[0].shader = s
		d[0].set_shader_parameter("ruido", Texturas.dar("ruido"))
		d[0].set_shader_parameter("tinte", d[1])
	# Casco con cresta, hombreras, escudo y faldón.
	adornar("cabeza", Efectos.cono(0.27, 0.16, 0.26), Vector3(0, 0.42, 0), _tinte)
	adornar("cabeza", Efectos.caja(Vector3(0.06, 0.2, 0.46)), Vector3(0, 0.6, 0.02), _tinte)
	for s: float in [-1.0, 1.0]:
		adornar("brazo_i" if s < 0.0 else "brazo_d", Efectos.caja(Vector3(0.3, 0.16, 0.32)), Vector3(s * 0.05, 0.04, 0), _tinte)
	adornar("torso", Efectos.cono(0.4, 0.27, 0.42), Vector3(0, -0.48, 0), _tinte)
	var ancho := 0.5 if golpe.mod(Poderes.PIEDRA) == 0 else 0.8
	adornar("brazo_i", Efectos.caja(Vector3(0.08, ancho * 1.3, ancho)), Vector3(-0.16, -0.42, 0), _tinte)
	for m: MeshInstance3D in _mallas():
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m.mesh is BoxMesh and (m.mesh as BoxMesh).size.y < 0.07:  # los ojos
			m.material_override = Efectos.mate(Color.WHITE).duplicate()
			(m.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		else:
			m.material_override = _cuerpo
	for pieza: Array in [[Vector3(0.09, 0.05, 1.25), Vector3(0, -0.56, -0.78)], [Vector3(0.4, 0.08, 0.08), Vector3(0, -0.56, -0.16)]]:
		var m := MeshInstance3D.new()
		m.mesh = Efectos.caja(pieza[0])
		m.position = pieza[1]
		m.material_override = _filo
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		partes["brazo_d"].add_child(m)
	# Cada elemento arde en la espada con su materia.
	for p in Poderes.ATAQUES:
		if golpe.mod(p) > 0:
			var e := Efectos.estela(p, 0.13 * sqrt(talla), 6 + 3 * mini(4, golpe.mod(p)))
			e.position = Vector3(0, -0.56, -0.8)
			partes["brazo_d"].add_child(e)
	var luz := OmniLight3D.new()
	luz.light_color = _tinte
	luz.light_energy = 0.5
	luz.omni_range = 2.5 + 1.5 * talla
	luz.position.y = 1.2 * talla
	add_child(luz)


## Sale del piso, en todas las máquinas.
func aparecer(donde: Vector3, de: int, segundos: float) -> void:
	nacer(donde)
	bando = de
	dura = segundos
	_resto = segundos
	for m: Mago in Juego.actual.magos.values():  # es un fantasma: no le corta el paso a nadie
		add_collision_exception_with(m)
	var e := Juego.actual.efectos
	e.brote(Poderes.ESPIRITU, donde + Vector3.UP * 0.4, 10 + int(4 * talla), 2.0 + talla, 0.4 + 0.2 * talla, 0.8)
	e.onda(donde * Vector3(1, 0, 1) + Vector3.UP * 0.05, _tinte, 1.4 * talla, 0.5, 0.4 + 0.2 * talla)
	e.sacudir(0.08 * talla)


func _physics_process(delta: float) -> void:
	super(delta)
	if muerto:
		return
	_edad += delta
	_resto -= delta
	var hay := minf(1.0, _edad / APARECE)
	modelo.scale = Vector3(talla, talla * hay, talla)
	var fuerza := hay * clampf(_resto / SE_VA, 0.15, 1.0)
	_cuerpo.set_shader_parameter("fuerza", 0.75 * fuerza)
	_filo.set_shader_parameter("fuerza", 1.3 * fuerza)


## Con telequinesis va al que tenga cerca tu cursor.
func _blanco() -> Cuerpo:
	var mago: Mago = Juego.actual.magos.get(bando)
	if golpe.mod(Poderes.TELEQUINESIS) == 0 or mago == null:
		return super()
	var mejor: Cuerpo = null
	var menos := 99999.0
	for c in _rivales():
		var lejos := c.global_position.distance_to(mago.mira)
		if lejos < menos:
			menos = lejos
			mejor = c
	return mejor


## Un espadazo le pega a todo lo que tenga adelante.
func _pegar() -> void:
	var dir := ((_donde - global_position) * Vector3(1, 0, 1)).normalized()
	Red.mundo("espadazo", [indice])
	var primero: Cuerpo = null
	for c in _rivales():
		var fuera := (c.global_position - global_position) * Vector3(1, 0, 1)
		var ancho := 0.5 * (c as Dummy).talla if c is Dummy else 0.3
		if fuera.length() > _d.alcance + 0.5 + ancho or c.global_position.y > 1.0 + 2.0 * talla:
			continue
		if fuera.length() > 0.6 * talla + ancho and fuera.normalized().dot(dir) < 0.3:
			continue
		Juego.actual.hechizos.tocar(c, golpe, _d.dano * (1.5 if furia > 0.0 else 1.0), dir * (4.0 + 1.3 * golpe.potencia) + Vector3.UP * (1.0 + 0.5 * golpe.potencia), bando, dir)
		if primero == null:
			primero = c
	if primero != null:
		Juego.actual.hechizos._saltar(primero.global_position + Vector3.UP, primero, golpe, bando)


## El arco que deja la espada, en todas las máquinas.
func espadazo() -> void:
	alza = 0.0
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var color := golpe.color_mod()
	var lejos: float = _d.alcance + 0.5
	for k in 10:
		for v: Array in [[k, 0], [k + 1, 0], [k + 1, 1], [k, 0], [k + 1, 1], [k, 1]]:
			var f: float = v[0] / 10.0
			var r: float = lejos * (0.62 + 0.38 * v[1])
			t.set_color(Color(color, f * (0.15 + 0.7 * v[1])))
			t.add_vertex(Vector3(sin(lerpf(1.2, -1.2, f)) * r, 0, -cos(lerpf(1.2, -1.2, f)) * r))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	var arco := MeshInstance3D.new()
	arco.mesh = t.commit()
	arco.material_override = m
	arco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Juego.actual.add_child(arco)
	arco.global_position = global_position + Vector3.UP * 0.7 * talla
	arco.rotation.y = rotation.y
	var tw := arco.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.28)
	tw.tween_callback(arco.queue_free)
	Juego.actual.sonidos.tocar("lanzar", clampf(1.5 - 0.2 * talla, 0.6, 1.4), -9.0 + talla)
	if talla > 2.0:
		Juego.actual.efectos.sacudir(0.06 * talla)


## No es de carne: ni pierde partes ni se tiñe.
func arrancar(_nombre: String, _velocidad: Vector3) -> void:
	pass


func cubrir(_color: Color, _brillo := Color.BLACK) -> void:
	pass
