class_name Cuerpo
extends CharacterBody3D
## Muñeco de cajas que camina, se cae y se desarma. Lo comparten el mago y los dummies.

const GRAVEDAD := 22.0
const PARTES := ["cabeza", "brazo_i", "brazo_d", "pierna_i", "pierna_d", "torso"]

var modelo := Node3D.new()
var partes := {}  # nombre -> Node3D (el hombro, la cadera, el cuello…)
var empuje := Vector3.ZERO  # velocidad que le dan los golpes
var andar := Vector3.ZERO  # velocidad que elige
var muerto := false
var peso := 1.0  # lo que cuesta empujarlo
var talla := 1.0
var tirador := 0  # el último que le pegó
var fuego := 0.0  # segundos que le quedan ardiendo
var frio := 0.0  # de 0 a 1: cada vez más lento; al llegar a 1 se congela
var congelado := 0.0
var _tibio := 0.0  # recién descongelado: cuesta más volver a congelarlo
var _bloque: MeshInstance3D
var _escarcha: CPUParticles3D
var sostenido := false
var caido := 0.0
var roce := 14.0  # cuánto lo frena el piso cuando lo empujan
var pose := 0.0  # brazos al frente, de 0 a 1
var altura := 0.0  # cuánto flota sobre el piso
var inclina := Vector2.ZERO  # adelante-atrás y costado
var zancada := 1.0
var balanceo := 0.0
var volando := false  # lo tiraron y está en el aire
var _ids := {}  # parte -> id con que todos conocen el trozo que sale
var _fase := 0.0
var _munones := {}  # nombre -> tapa roja que queda en el cuerpo
var _sangrado := 0.0
var _gotea := 0.0
var _colision := CollisionShape3D.new()


func armar(piel: Color, ropa: Color, pantalon: Color) -> void:
	add_child(modelo)
	_parte("torso", Vector3(0, 1.02, 0), Vector3.ZERO, Vector3(0.52, 0.64, 0.32), ropa)
	_parte("cabeza", Vector3(0, 1.38, 0), Vector3(0, 0.2, 0), Vector3(0.36, 0.36, 0.36), piel)
	_parte("brazo_i", Vector3(-0.35, 1.28, 0), Vector3(0, -0.28, 0), Vector3(0.17, 0.62, 0.17), ropa.lightened(0.12))
	_parte("brazo_d", Vector3(0.35, 1.28, 0), Vector3(0, -0.28, 0), Vector3(0.17, 0.62, 0.17), ropa.lightened(0.12))
	_parte("pierna_i", Vector3(-0.14, 0.7, 0), Vector3(0, -0.35, 0), Vector3(0.2, 0.7, 0.22), pantalon)
	_parte("pierna_d", Vector3(0.14, 0.7, 0), Vector3(0, -0.35, 0), Vector3(0.2, 0.7, 0.22), pantalon)
	modelo.scale = Vector3.ONE * talla
	_capsula()


func _capsula() -> void:
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.35 * talla
	capsula.height = 1.7 * talla
	_colision.shape = capsula
	_colision.position.y = 0.85 * talla
	add_child(_colision)


func _parte(nombre: String, donde: Vector3, centro: Vector3, tamano: Vector3, color: Color) -> void:
	_pivote(nombre, donde, centro, tamano)
	adornar(nombre, Efectos.caja(tamano), centro, color)


func _pivote(nombre: String, donde: Vector3, centro: Vector3, tamano: Vector3) -> void:
	var pivote := Node3D.new()
	pivote.position = donde
	pivote.set_meta("centro", centro)
	pivote.set_meta("tamano", tamano)
	modelo.add_child(pivote)
	partes[nombre] = pivote
	if nombre != "torso":
		var tapa := MeshInstance3D.new()
		tapa.mesh = Efectos.caja(Vector3(0.17, 0.1, 0.17))
		tapa.material_override = Efectos.mate(Efectos.SANGRE)
		tapa.position = donde * Vector3(0.82, 1, 1)
		tapa.visible = false
		modelo.add_child(tapa)
		_munones[nombre] = tapa


## Cuelga algo de una parte: se va con ella si la arrancan.
func adornar(nombre: String, malla: Mesh, donde: Vector3, color: Color) -> void:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.position = donde
	m.material_override = Efectos.mate(color)
	partes[nombre].add_child(m)


func tiene(nombre: String) -> bool:
	return partes[nombre].visible


func arrancar(nombre: String, velocidad: Vector3) -> void:
	if not tiene(nombre):
		return
	var pivote: Node3D = partes[nombre]
	var trozo := Objeto.new()
	var centro: Vector3 = pivote.get_meta("centro")
	for m in pivote.get_children():
		var copia := m.duplicate() as Node3D
		copia.position = (copia.position - centro) * talla
		copia.scale *= talla
		trozo.add_child(copia)
	trozo.preparar(pivote.get_meta("tamano") * talla, 0.6 * talla, 7.0)
	trozo.sangra = 2.0
	# La punta cortada, roja y chorreando.
	var corte := MeshInstance3D.new()
	corte.mesh = Efectos.caja(Vector3(0.15, 0.06, 0.15))
	corte.material_override = Efectos.mate(Efectos.SANGRE)
	corte.position = -centro * talla
	trozo.add_child(corte)
	var sale := Efectos.borboton()
	sale.position = -centro * talla
	sale.direction = Vector3.UP if centro.y <= 0.0 else Vector3.DOWN
	trozo.add_child(sale)
	Juego.actual.add_child(trozo)
	Juego.actual.registrar(trozo, _ids.get(nombre, 0))
	_ids.erase(nombre)
	trozo.add_collision_exception_with(self)
	trozo.global_transform = Transform3D(pivote.global_basis.orthonormalized(), pivote.to_global(centro))
	trozo.linear_velocity = velocidad
	trozo.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	Juego.actual.efectos.sangrar(pivote.global_position, velocidad * 0.25, 5)
	pivote.visible = false
	if _munones.has(nombre) and tiene("torso"):
		_munones[nombre].visible = true
		_sangrado = 3.0
		var chorro := Efectos.borboton()
		chorro.direction = pivote.position * Vector3(1, 0, 1) + Vector3.UP * (0.35 if pivote.position.y > 0.8 else -0.1)
		_munones[nombre].add_child(chorro)
		var t := chorro.create_tween()
		t.tween_interval(3.0)
		t.tween_callback(func() -> void: chorro.emitting = false)
		t.tween_interval(1.0)
		t.tween_callback(chorro.queue_free)


func reponer(nombre: String) -> void:
	partes[nombre].visible = true
	if _munones.has(nombre):
		_munones[nombre].visible = false


func desarmar(impulso: Vector3, dispersion: float) -> void:
	# El torso al final: mientras está, los demás dejan muñón.
	for nombre: String in PARTES:
		var a := randf() * TAU
		arrancar(nombre, impulso + Vector3(cos(a), randf_range(0.7, 1.5), sin(a)) * dispersion)
	for tapa: Node3D in _munones.values():
		tapa.visible = false
	Juego.actual.efectos.sangrar(global_position + Vector3.UP, impulso, 14)
	Juego.actual.efectos.manchar(global_position, 2.6)
	_sangrado = 0.0
	muerto = true
	sostenido = false
	_colision.set_deferred("disabled", true)


func enfriar(cuanto: float) -> void:
	if muerto or congelado > 0.0 or cuanto <= 0.0:
		return
	frio += cuanto * (0.3 if _tibio > 0.0 else 1.0)
	if frio >= 1.0:
		congelado = minf(3.5, 1.3 + 0.6 * (frio - 1.0))
		frio = 0.0


func _templar(delta: float) -> void:
	_tibio -= delta
	frio = maxf(0.0, frio - 0.15 * delta)
	if congelado > 0.0:
		congelado -= delta
		if congelado <= 0.0:
			_tibio = 2.5
	_mostrar_frio()


## El bloque de hielo y la escarcha, en todas las máquinas.
func _mostrar_frio() -> void:
	if _escarcha == null and frio > 0.1:
		_escarcha = Efectos.estela(Poderes.HIELO, 0.45, 14)
		_escarcha.position.y = 1.0
		add_child(_escarcha)
	if _escarcha != null:
		_escarcha.emitting = frio > 0.1 and not muerto
	var hay := congelado > 0.0 and not muerto
	if hay and _bloque == null:
		_bloque = MeshInstance3D.new()
		_bloque.mesh = Efectos.piedra(5)
		var m := Efectos.mate(Color(0.6, 0.85, 1.0, 0.6), "piedra")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color(0.2, 0.45, 0.7)
		m.emission_energy_multiplier = 0.6
		_bloque.material_override = m
		_bloque.scale = Vector3(1.35, 2.5, 1.35)
		_bloque.visible = false
		add_child(_bloque)
	if _bloque != null and _bloque.visible != hay:
		_bloque.visible = hay
		_bloque.position.y = 1.0 + altura
		Juego.actual.efectos.brote(Poderes.HIELO, global_position + Vector3.UP * (1.0 + altura), 22, 6.0, 0.6, 0.6)
		Juego.actual.sonidos.tocar("hielo", 0.9 if hay else 1.4, -5.0)


func rearmar() -> void:
	frio = 0.0
	congelado = 0.0
	fuego = 0.0
	for nombre: String in PARTES:
		reponer(nombre)
	muerto = false
	caido = 0.0
	empuje = Vector3.ZERO
	andar = Vector3.ZERO
	_colision.set_deferred("disabled", false)
	modelo.rotation = Vector3.ZERO
	modelo.position = Vector3.ZERO
	modelo.scale = Vector3.ONE * 0.05
	create_tween().tween_property(modelo, "scale", Vector3.ONE * talla, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func empujar(impulso: Vector3) -> void:
	impulso /= peso
	empuje += impulso
	if Vector2(impulso.x, impulso.z).length() > 8.5:
		caido = maxf(caido, 0.75)


func mirar(dir: Vector3, peso := 1.0) -> void:
	if Vector2(dir.x, dir.z).length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), peso)


## Devuelve la rapidez que perdió contra algo.
func mover(delta: float) -> float:
	if muerto:
		return 0.0
	if not sostenido:
		empuje.y -= GRAVEDAD * delta
	if is_on_floor():
		caido = maxf(0.0, caido - delta)
	var camina := andar * (1.0 - 0.65 * minf(1.0, frio)) if caido <= 0.0 and not sostenido and congelado <= 0.0 else Vector3.ZERO
	velocity = empuje + camina
	var antes := velocity
	move_and_slide()
	var perdida := (antes - velocity).length()
	if get_slide_collision_count() > 0:
		empuje = velocity - camina
	if is_on_floor() and not sostenido:
		# Roce con el piso.
		var plano := Vector2(empuje.x, empuje.z).move_toward(Vector2.ZERO, roce * (0.2 if congelado > 0.0 else 1.0) * delta)  # congelado, resbala
		empuje = Vector3(plano.x, maxf(empuje.y, -0.5), plano.y)
	volando = not is_on_floor() and empuje.length() > 8.0
	_animar(delta)
	_gotear(delta)
	return perdida


func _gotear(delta: float) -> void:
	_sangrado -= delta
	_gotea -= delta
	if _sangrado > 0.0 and _gotea <= 0.0:
		_gotea = 0.14
		Juego.actual.efectos.manchar(global_position + Vector3(randf() - 0.5, 0, randf() - 0.5) * 0.7, randf_range(0.25, 0.6))


func _animar(delta: float) -> void:
	var paso := Vector2(andar.x, andar.z).length()
	_fase += paso * delta * 2.6
	var abre := sin(_fase) * minf(1.0, paso / 3.0) * 0.8 * zancada
	partes["pierna_i"].rotation.x = abre
	partes["pierna_d"].rotation.x = -abre
	var agita := sin(Time.get_ticks_msec() * 0.03) * 1.2 if sostenido or caido > 0.0 else 0.0
	partes["brazo_i"].rotation.x = lerpf(-abre, 1.5, pose) + agita
	partes["brazo_d"].rotation.x = lerpf(abre, 1.5, pose) - agita
	# Sin piernas queda apoyado en el torso; con una, torcido.
	var piernas := int(tiene("pierna_i")) + int(tiene("pierna_d"))
	var tirado := caido > 0.0 or volando
	var ladeo := 0.0
	if piernas == 1:
		ladeo = 0.22 if tiene("pierna_d") else -0.22
	var alto := (-0.68 if piernas == 0 and altura < 0.1 else 0.0) + altura + balanceo
	if tirado:
		alto = 0.2
	var peso := minf(1.0, 10.0 * delta)
	modelo.rotation.x = lerp_angle(modelo.rotation.x, 1.45 if tirado else inclina.x, peso)
	modelo.rotation.z = lerp_angle(modelo.rotation.z, ladeo + inclina.y, peso)
	modelo.position.y = lerpf(modelo.position.y, alto, peso)
