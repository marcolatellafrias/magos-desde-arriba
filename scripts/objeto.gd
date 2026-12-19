class_name Objeto
extends RigidBody3D
## Cosa suelta con física: rocas, cajas, esquirlas y miembros arrancados. La telequinesis la agarra.

const RESTOS := 2  # capa de lo que quedó tirado: no traba al que camina ni frena hechizos

var carga := {}  # hechizo que lleva encima y estalla al primer golpe fuerte
var tirador := 0  # quién lo mandó a volar: a ése no lo lastima; si fue nadie, a nadie
var red_id := 0  # el mismo en todas las máquinas; 0 = cada una tiene el suyo
var copia: Copia = null  # si lo simula otro
var sangra := 0.0  # segundos que va dejando manchas
var _velocidad_antes := Vector3.ZERO
var _gotea := 0.0


static func crear(tamano: Vector3, color: Color, masa: float, vida := 0.0) -> Objeto:
	var o := Objeto.new()
	var malla := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = tamano
	malla.mesh = caja
	malla.material_override = Efectos.mate(color)
	o.add_child(malla)
	o.preparar(tamano, masa, vida)
	return o


static func roca(lado: float, color: Color, masa: float, vida := 0.0, semilla := randi()) -> Objeto:
	var o := Objeto.new()
	var malla := MeshInstance3D.new()
	malla.mesh = Efectos.piedra(semilla)
	malla.scale = Vector3.ONE * lado * 1.1
	malla.material_override = Efectos.mate(color, "piedra")
	o.add_child(malla)
	o.preparar(Vector3.ONE * lado * 0.85, masa, vida)
	return o


func preparar(tamano: Vector3, masa: float, vida: float) -> void:
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamano
	col.shape = forma
	add_child(col)
	mass = masa
	contact_monitor = true
	max_contacts_reported = 4
	continuous_cd = true
	add_to_group("movible")
	body_entered.connect(_al_chocar)
	if vida > 0.0:
		tree_entered.connect(func() -> void:
			var t := create_tween()
			t.tween_interval(vida)
			t.tween_callback(quitar))


## Lo que todos comparten lo saca sólo el que manda.
func quitar() -> void:
	if red_id > 0 and Red.activa:
		if Red.manda():
			Red.mundo("quitar", [red_id])
	else:
		queue_free()


func _physics_process(delta: float) -> void:
	if copia != null:
		if not copia.vacia():
			var antes := global_position
			var ahora := copia.leer()
			_velocidad_antes = (ahora.origin - antes) / delta
			global_transform = ahora
		_manchar(delta, _velocidad_antes.length())
		return
	_velocidad_antes = linear_velocity
	_manchar(delta, linear_velocity.length())
	if global_position.y < -20.0:
		quitar()


func _manchar(delta: float, rapidez: float) -> void:
	if sangra > 0.0:
		sangra -= delta
		_gotea -= delta
		if _gotea <= 0.0 and rapidez > 1.0 and global_position.y < 1.3:
			_gotea = randf_range(0.06, 0.3)
			Juego.actual.efectos.manchar(global_position, randf_range(0.25, 0.8))


func _al_chocar(otro: Node) -> void:
	var rapidez := _velocidad_antes.length()
	if rapidez < 5.0 or copia != null:
		return
	Juego.actual.sonidos.tocar("golpe", randf_range(0.8, 1.2), -14.0)
	if otro is Dummy:
		(otro as Dummy).recibir(rapidez * 1.3 * sqrt(mass), _velocidad_antes * minf(0.5, mass * 0.2), Poderes.PIEDRA, rapidez * sqrt(mass) / 15.0)
	elif otro is Mago and tirador != 0 and (otro as Mago).quien != tirador:
		Juego.actual.hechizos.pegar(otro, rapidez * 1.3 * sqrt(mass), _velocidad_antes * minf(0.5, mass * 0.2), tirador, 0.0, Poderes.PIEDRA, rapidez * sqrt(mass) / 15.0)
	if not carga.is_empty():
		var c := carga
		carga = {}
		Juego.actual.hechizos.estallar(global_position, c)
