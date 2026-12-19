class_name Cuerpo
extends CharacterBody3D
## Muñeco de cajas que camina, se cae y se desarma. Lo comparten el mago y los dummies.

const GRAVEDAD := 22.0
const TUMBA := 12.0  # empujón (por unidad de peso) desde el que te tira al piso; menos, sólo te corre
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
var electrico := 0.0  # segundos con espasmos: no camina ni hace nada
var cargado := 0.0  # después le quedan chispas: el próximo golpe salta a otro
var ciego := 0.0  # encandilado: no ve a quién pegarle
var raiz := 0.0  # clavado en el lugar
var piel_muerta := Color(0, 0, 0, 0)  # de qué color es, si lo levantaron de entre los muertos
var nivel := 0  # cómo quedó al morir (ver Muertes)
var marcha := 1.0  # -1 si camina para atrás
var _de_que := -1  # el elemento que lo mató
var _cadaver: Cadaver
var _manto: StandardMaterial3D
var _cubierto := false
var _tizne := 0.0  # cuánto lo ennegreció el fuego
var _tambaleo := 0.0  # lo corrieron sin tirarlo
var _llama: CPUParticles3D
var _ramas: Node3D
var _destellos: CPUParticles3D
var _humo: CPUParticles3D
var _chispas: CPUParticles3D
var _fogata: OmniLight3D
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
	var seca := _de_que in Muertes.SECAS
	trozo.collision_layer = Objeto.RESTOS
	trozo.sangra = 0.0 if seca else 2.0
	# La punta cortada, roja y chorreando.
	var corte := MeshInstance3D.new()
	corte.mesh = Efectos.caja(Vector3(0.15, 0.06, 0.15))
	corte.material_override = Efectos.mate(Muertes.color(_de_que) if seca else Efectos.SANGRE)
	corte.position = -centro * talla
	trozo.add_child(corte)
	var sale := Efectos.borboton()
	sale.position = -centro * talla
	sale.direction = Vector3.UP if centro.y <= 0.0 else Vector3.DOWN
	if seca:
		sale.free()
	else:
		trozo.add_child(sale)
	Juego.actual.add_child(trozo)
	Juego.actual.registrar(trozo, _ids.get(nombre, 0))
	_ids.erase(nombre)
	trozo.add_collision_exception_with(self)
	trozo.global_transform = Transform3D(pivote.global_basis.orthonormalized(), pivote.to_global(centro))
	trozo.linear_velocity = velocidad
	trozo.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	if not seca:
		Juego.actual.efectos.sangrar(pivote.global_position, velocidad * 0.25, 5)
	pivote.visible = false
	if _munones.has(nombre) and tiene("torso") and not muerto:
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
	if not _de_que in Muertes.SECAS:
		Juego.actual.efectos.sangrar(global_position + Vector3.UP, impulso, 14)
		Juego.actual.efectos.manchar(global_position, 2.6)


## La muerte, en todas las máquinas: el elemento dice cómo queda, y el nivel, cuánto.
func morir_como(impulso: Vector3, con: int, cuanto: int) -> void:
	_de_que = con
	nivel = cuanto
	muerto = true
	sostenido = false
	fuego = 0.0
	frio = 0.0
	congelado = 0.0
	electrico = 0.0
	cargado = 0.0
	ciego = 0.0
	raiz = 0.0
	caido = 0.0
	_sangrado = 0.0
	_mostrar_frio()
	_mostrar_estados(0.0)
	_colision.set_deferred("disabled", true)
	_apagar()
	match cuanto:
		Muertes.ENTERO:
			if con == Poderes.PORTAL:  # la mitad quedó del otro lado
				for p: String in ["pierna_i", "pierna_d"]:
					arrancar(p, -impulso * 0.5 + Vector3.UP * 3.0)
			_cadaver = Cadaver.de(self, con, impulso)
		Muertes.DESMEMBRADO:
			var color := Muertes.color(con)
			if color.a > 0.0:
				cubrir(color, Color(0.1, 0.22, 0.34) if con == Poderes.HIELO else Color.BLACK)
			if con == Poderes.HIELO:
				Muertes.astillar(global_position, talla, impulso)
			elif con == Poderes.RAYO or con == Poderes.FUEGO:
				Juego.actual.efectos.humo(global_position + Vector3.UP * talla, 8, 0.7)
			desarmar(impulso, 5.0)
		_:
			modelo.visible = false
			Muertes.desintegrar(global_position, con, impulso, talla)


## Lo que haya que calmar cuando deja de moverse solo.
func _apagar() -> void:
	pass


func electrocutar(segundos: float) -> void:
	if muerto or segundos <= 0.0:
		return
	electrico = maxf(electrico, segundos / sqrt(peso))
	cargado = 5.0


func _mallas() -> Array[Node]:
	return modelo.find_children("*", "MeshInstance3D", true, false)


## Una capa de color encima de todo el cuerpo. Transparente la saca.
func cubrir(color: Color, brillo := Color.BLACK) -> void:
	tiznar(color)
	var hay := color.a > 0.01
	if hay:
		if _manto == null:
			_manto = Muertes.manto()
		_manto.albedo_color = color
		_manto.emission = brillo
	if hay != _cubierto:
		_cubierto = hay
		for m: MeshInstance3D in _mallas():
			m.material_overlay = _manto if hay else null


## La ropa suelta, si tiene.
func tiznar(_color_: Color) -> void:
	pass


## Que se note que arde o que lo agarró la corriente. En todas las máquinas.
func _mostrar_estados(delta: float) -> void:
	var arde := fuego > 0.0 and not muerto
	var corriente := electrico > 0.0 and not muerto
	if arde and _llama == null:
		_llama = Efectos.estela(Poderes.FUEGO, 0.42 * talla, 30)
		_llama.position.y = 0.8 * talla
		_llama.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_llama.emission_box_extents = Vector3(0.28, 0.75, 0.28) * talla
		_llama.gravity = Vector3.UP * 6.0
		add_child(_llama)
		_humo = Efectos._emisor("bocanada", false, 4, 12, 1.5, 0.55 * talla, 2.4, [Color(0.1, 0.09, 0.1, 0.0), Color(0.12, 0.11, 0.12, 0.6), Color(0.3, 0.3, 0.32, 0)])
		_humo.gravity = Vector3.UP * 4.0
		_humo.position.y = 1.7 * talla
		_humo.anim_speed_min = 1.0
		_humo.anim_speed_max = 1.0
		add_child(_humo)
		_fogata = OmniLight3D.new()
		_fogata.light_color = Color(1, 0.5, 0.15)
		_fogata.omni_range = 4.5 * talla
		_fogata.position.y = 1.4 * talla
		add_child(_fogata)
	if _llama != null:
		_llama.emitting = arde
		_humo.emitting = arde
		_fogata.visible = arde
		_fogata.light_energy = randf_range(1.4, 2.6)
	if (corriente or cargado > 0.0) and _chispas == null and not muerto:
		_chispas = Efectos.estela(Poderes.RAYO, 0.5 * talla, 16)
		_chispas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_chispas.emission_box_extents = Vector3(0.35, 0.8, 0.35) * talla
		_chispas.position.y = 0.9 * talla
		add_child(_chispas)
	if _chispas != null:
		_chispas.emitting = corriente or (cargado > 0.0 and not muerto and randf() < 0.25)
	_mostrar_agarre()
	if muerto:
		return
	_tizne = move_toward(_tizne, 0.72 if arde else 0.0, delta * (0.4 if arde else 0.12))
	if corriente:
		if randf() < 0.12:
			Juego.actual.efectos.chispas(global_position + Vector3.UP * randf_range(0.4, 1.6) * talla, Poderes.COLORES[Poderes.RAYO], 6, 6.0, 0.45)
		# Parpadea entre blanco y negro, como si se le vieran los huesos.
		var blanco := randf() < 0.5
		cubrir(Color(0.75, 0.92, 1.0, 0.75) if blanco else Color(0.03, 0.04, 0.1, 0.8), Color(0.35, 0.6, 1.0) if blanco else Color.BLACK)
	elif frio > 0.1 and not arde:
		cubrir(Color(Muertes.ESCARCHA, frio * 0.5))
	elif piel_muerta.a > 0.0 and _tizne < 0.1:
		cubrir(piel_muerta)
	else:
		cubrir(Color(Muertes.CARBON, _tizne), Color(0.5, 0.12, 0.02) * (_tizne if arde else 0.0))


## Las raíces que lo clavan, y los destellos del encandilado.
func _mostrar_agarre() -> void:
	var agarrado := raiz > 0.0 and not muerto
	if agarrado and _ramas == null:
		_ramas = Node3D.new()
		add_child(_ramas)
	if _ramas != null and agarrado != _ramas.has_meta("hay"):
		for r in _ramas.get_children():
			r.queue_free()
		if agarrado:
			_ramas.set_meta("hay", true)
			for i in 9:
				var a := TAU * i / 9.0
				var r := Raices.espina(Vector3(cos(a), 0, sin(a)) * 0.42 * talla, randf_range(0.7, 1.25) * talla, 0.0, _ramas)
				r.rotation = Vector3(-sin(a) * 0.45, a, cos(a) * 0.45)
		else:
			_ramas.remove_meta("hay")
			Juego.actual.efectos.brote(Poderes.PLANTA, global_position + Vector3.UP * 0.4, 10, 3.0, 0.4, 0.5)
	var ve_blanco := ciego > 0.0 and not muerto
	if ve_blanco and _destellos == null:
		_destellos = Efectos.estela(Poderes.LUZ, 0.42 * talla, 12)
		_destellos.position.y = 1.6 * talla
		add_child(_destellos)
	if _destellos != null:
		_destellos.emitting = ve_blanco


func enfriar(cuanto: float) -> void:
	if muerto or congelado > 0.0 or cuanto <= 0.0:
		return
	frio += cuanto * (0.3 if _tibio > 0.0 else 1.0)
	if frio >= 1.0:
		congelado = minf(3.5, 1.3 + 0.6 * (frio - 1.0))
		frio = 0.0


func _templar(delta: float) -> void:
	_tibio -= delta
	electrico -= delta
	ciego -= delta
	raiz -= delta
	cargado -= delta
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
	electrico = 0.0
	cargado = 0.0
	ciego = 0.0
	raiz = 0.0
	nivel = 0
	_de_que = -1
	_tizne = 0.0
	_tambaleo = 0.0
	if _cadaver != null:
		if is_instance_valid(_cadaver) and _cadaver.mago != null:
			_cadaver.queue_free()
		_cadaver = null
	for m: MeshInstance3D in _mallas():
		m.material_overlay = null
	_manto = null  # los pedazos que quedaron por ahí se guardan el viejo
	_cubierto = false
	tiznar(Color(0, 0, 0, 0))
	modelo.visible = true
	for nombre: String in PARTES:
		partes[nombre].rotation = Vector3.ZERO
		partes[nombre].scale = Vector3.ONE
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
	if raiz > 0.0:  # clavado casi no se mueve, salvo que lo arranquen de cuajo
		if Vector2(impulso.x, impulso.z).length() > TUMBA * 1.7:
			raiz = 0.0
		else:
			impulso *= 0.15
	var plano := Vector2(impulso.x, impulso.z).length()
	if plano > TUMBA:
		caido = maxf(caido, minf(1.8, 0.55 + (plano - TUMBA) * 0.06))
	elif plano > 2.0 and caido <= 0.0:  # lo corre, y sigue parado
		_tambaleo = minf(1.0, 0.35 + plano / TUMBA)
		impulso.y = minf(impulso.y, 1.5)
	empuje += impulso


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
	var camina := andar * (1.0 - 0.65 * minf(1.0, frio)) if caido <= 0.0 and not sostenido and congelado <= 0.0 and electrico <= 0.0 and raiz <= 0.0 else Vector3.ZERO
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
	volando = not is_on_floor() and empuje.length() > 8.0 and (caido > 0.0 or sostenido)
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
	_fase += paso * delta * 2.6 * marcha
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
	modelo.rotation.x = lerp_angle(modelo.rotation.x, 1.45 if tirado else inclina.x + _tambaleo * 0.5, peso)
	modelo.rotation.z = lerp_angle(modelo.rotation.z, ladeo + inclina.y, peso)
	modelo.position.y = lerpf(modelo.position.y, alto, peso)
	_tambaleo = maxf(0.0, _tambaleo - delta * 2.2)
	_temblar()


## Espasmos, o los brazos que buscan el equilibrio.
func _temblar() -> void:
	if electrico > 0.0:
		modelo.rotation += Vector3(randf_range(-0.14, 0.14), randf_range(-0.1, 0.1), randf_range(-0.18, 0.18))
		for p: String in ["brazo_i", "brazo_d", "cabeza"]:
			partes[p].rotation = Vector3(randf_range(-0.2, 0.7), 0, randf_range(0.2, 1.2) * (-1.0 if p == "brazo_i" else 1.0)) if p != "cabeza" else Vector3(randf_range(-0.2, 0.5), randf_range(-0.4, 0.4), 0)
	elif _tambaleo > 0.0:
		partes["brazo_i"].rotation.z -= _tambaleo * 1.3
		partes["brazo_d"].rotation.z += _tambaleo * 1.3
