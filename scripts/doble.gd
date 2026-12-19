class_name Doble
extends Puesto
## Eco, primero en la cadena: un doble tuyo que repite lo que lanzás, a media fuerza.

const FUERZA := 0.5

var _cuerpo := MagoCuerpo.new()
var _mat := ShaderMaterial.new()


func armar(mago: Mago) -> void:
	add_to_group("doble")
	_cuerpo.vestir(Red.jugadores[mago.quien].aspecto)
	add_child(_cuerpo)
	_cuerpo.armar_mago()
	_cuerpo.collision_layer = 0
	_cuerpo.collision_mask = 0
	_mat.shader = Shader.new()
	_mat.shader.code = Ascenso.CODIGO_GIGANTE
	_mat.set_shader_parameter("ruido", Texturas.dar("ruido"))
	_mat.set_shader_parameter("tinte", Poderes.COLORES[Poderes.ECO])
	for n in _cuerpo.modelo.find_children("*", "MeshInstance3D", true, false) + (_cuerpo.telas as Array):
		(n as MeshInstance3D).material_override = _mat
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	adornar(self, 0.5)


func mano() -> Vector3:
	return global_position + Vector3.UP * 1.2


func apuntar(adonde: Vector3) -> void:
	_cuerpo.mirar(adonde - global_position)
	_cuerpo.pose = 1.3


func terminar() -> void:
	Juego.actual.efectos.brote(Poderes.ECO, mano(), 16, 4.0, 0.5, 0.5)
	queue_free()


func _physics_process(delta: float) -> void:
	_mat.set_shader_parameter("fuerza", clampf(vida, 0.0, 1.0) * 1.6)
	var mago: Mago = Juego.actual.magos.get(quien)
	if mago != null and golpe.mod(Poderes.TELEQUINESIS) > 0:
		# Con telequinesis va hacia el cursor.
		var va := (mago.mira - global_position) * Vector3(1, 0, 1)
		if va.length() > 0.3:
			global_position += va.normalized() * minf(va.length(), 2.5 * golpe.mod(Poderes.TELEQUINESIS) * delta)
	_cuerpo.pose = move_toward(_cuerpo.pose, 0.0, delta * 2.0)
	_cuerpo._animar(delta)
	_cuerpo.flamear(delta)
	super(delta)
