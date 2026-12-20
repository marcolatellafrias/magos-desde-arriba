class_name Frasco
extends Objeto
## Una poción en el aire. Se rompe contra lo primero que toca y moja a todos los que estén cerca,
## amigos o no. Es una cosa más del mundo: el viento la desvía y la telequinesis la ataja.

const GRAVEDAD := 19.6
const ALCANCE := 13.0
const PARTE := 0.7  # tirada rinde menos que tomada, pero les llega a todos

var tipo := "curar"
var calidad := 1
var _roto := false
var _parado := 0.0


## Radio de lo que moja.
static func radio(calidad_: int) -> float:
	return 2.2 + 0.4 * calidad_


static func cuanto(tipo_: String, calidad_: int) -> float:
	return Items.TIPOS[tipo_].valores[calidad_ - 1] * PARTE


## Con qué velocidad sale para caer justo ahí.
static func tiro(desde: Vector3, hasta: Vector3) -> Vector3:
	var t := vuelo(desde, hasta)
	return (hasta - desde) / t + Vector3.UP * 0.5 * GRAVEDAD * t


static func vuelo(desde: Vector3, hasta: Vector3) -> float:
	return clampf(desde.distance_to(hasta) / 12.0, 0.45, 1.0)


static func crear_frasco(tipo_: String, calidad_: int) -> Frasco:
	var f := Frasco.new()
	f.tipo = tipo_
	f.calidad = calidad_
	var m := Items.modelo(tipo_)
	m.scale = Vector3.ONE * 0.75
	f.add_child(m)
	f.preparar(Vector3(0.4, 0.5, 0.4), 0.5, 0.0)
	f.gravity_scale = GRAVEDAD / float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	f.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	f.angular_velocity = Vector3(7, 2, 5)
	var luz := OmniLight3D.new()
	luz.light_color = Items.TIPOS[tipo_].color
	luz.light_energy = 1.2
	luz.omni_range = 3.5
	f.add_child(luz)
	var cola := Efectos._emisor("gota", true, 1, 14, 0.5, 0.12, 0.3, [Color(Items.TIPOS[tipo_].color, 0.9), Color(Items.TIPOS[tipo_].color, 0.0)])
	f.add_child(cola)
	return f


func _llevado() -> bool:
	return Juego.actual.hechizos.agarres.values().any(func(a: Hechizos.Agarre) -> bool: return self in a.cosas)


## Si quedó apoyada después de que la soltaron, se rompe igual.
func _physics_process(delta: float) -> void:
	super(delta)
	if copia != null or _roto:
		return
	_parado = _parado + delta if linear_velocity.length() < 1.0 and not _llevado() else 0.0
	if _parado > 0.25:
		romper()


func _al_chocar(_otro: Node) -> void:
	if copia == null and not _llevado():
		romper()


## La rompe el que manda, y les avisa a todos a quiénes mojó.
func romper() -> void:
	if _roto or not Red.manda():
		return
	_roto = true
	var j := Juego.actual
	var mojados := PackedInt32Array()
	for c: Cuerpo in j.magos.values() + (j.dummies as Array):
		if not c.muerto and ((c.global_position - global_position) * Vector3(1, 0, 1)).length() < radio(calidad) + (0.4 * (c as Dummy).talla if c is Dummy else 0.3):
			mojados.append(j.id_de(c))
	var donde := global_position
	Red.mundo("rompe", [tipo, calidad, donde, mojados])
	Red.mundo("quitar", [red_id])
	if tipo == "revivir":
		_levantar(donde)
	elif tipo == "bomba":
		var fuegos := []
		fuegos.resize(Items.TIPOS.bomba.valores[calidad - 1])
		fuegos.fill(Poderes.FUEGO)
		j.hechizos.impacto(donde, Golpe.con(fuegos, fuegos.size() * 1.3), tirador)
	if not carga.is_empty():  # la tiraron con un hechizo encima
		j.hechizos.estallar(donde, carga)


## La de vuelta levanta a los magos caídos; si no hay ninguno, a los bichos muertos, de tu lado.
func _levantar(donde: Vector3) -> void:
	var j := Juego.actual
	var alguno := false
	for m: Mago in j.magos.values():
		if m.espera_vida and m.nivel != Muertes.DESINTEGRADO and ((m.global_position - donde) * Vector3(1, 0, 1)).length() < radio(calidad) + 0.5:
			alguno = true
			Red.mundo("revive", [m.quien, cuanto(tipo, calidad) * (0.5 if m.nivel == Muertes.DESMEMBRADO else 1.0)])
	if not alguno and j.magos.has(tirador):
		j.hechizos._levantar(j.magos[tirador], 2.0 * calidad, donde, calidad)


## En todas las máquinas. A un mago se lo aplica la suya.
static func mojar(tipo_: String, calidad_: int, donde: Vector3, mojados: PackedInt32Array) -> void:
	var j := Juego.actual
	var color: Color = Items.TIPOS[tipo_].color
	var piso := donde * Vector3(1, 0, 1) + Vector3.UP * 0.06
	var r := radio(calidad_)
	j.efectos.onda(piso, color, r, 0.45, 0.5)
	j.efectos.chispas(piso + Vector3.UP * 0.3, color, 30, 7.0, 0.25, Vector3.UP)
	j.efectos.humo(piso + Vector3.UP * 0.3, 14, r * 0.45, color.darkened(0.25))
	j.efectos.destello(piso + Vector3.UP, color, 3.0, r * 2.0, 0.5)
	j.efectos._calcar("quemado", 1, piso, r * 1.7, Color(color.darkened(0.45), 0.6))
	j.sonidos.tocar("hielo", 1.3, -5.0)
	j.sonidos.tocar("chof", 1.2, -6.0)
	if tipo_ == "bomba" or tipo_ == "revivir":
		return
	var c := cuanto(tipo_, calidad_)
	for id in mojados:
		var n := j.cosa(id)
		if n is Mago:
			if (n as Mago).es_mio:
				(n as Mago).pocima(tipo_, c)
		elif n is Dummy:
			(n as Dummy).pocima(tipo_, c)
