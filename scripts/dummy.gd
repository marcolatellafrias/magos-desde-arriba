class_name Dummy
extends Cuerpo
## Blanco de práctica: no ataca, pierde partes con el daño, muere y reaparece en su lugar.

var casa := Vector3.ZERO
var vida_max := 100.0
var vida := vida_max
var lento := 0.0  # segundos que le quedan con el tiempo frenado
var alza := 0.0  # segundos con los brazos en alto: está por pegar
var _arena: CPUParticles3D
var carga := {}  # hechizo que lleva encima si lo tiran con telequinesis
var prisa := 0.0  # segundos que le quedan de lo que le salpicó una poción
var furia := 0.0
var bando := 0  # 0: bicho; si no, el mago que lo levantó de entre los muertos
var indice := 0  # cuál es, para las otras máquinas
var _copia := Copia.new()
var _desarmando := false
var _calma := 0.0
var _quema := 0.5  # para mostrar lo que le saca el fuego


func _ready() -> void:
	_armar_dummy(Color(0.86, 0.72, 0.45), Color(0.72, 0.55, 0.32), Color(0.5, 0.36, 0.22))
	adornar("torso", Efectos.caja(Vector3(0.3, 0.3, 0.04)), Vector3(0, 0.05, -0.17), Color(0.85, 0.15, 0.12))
	adornar("torso", Efectos.caja(Vector3(0.13, 0.13, 0.05)), Vector3(0, 0.05, -0.18), Color(0.95, 0.92, 0.85))
	adornar("cabeza", Efectos.caja(Vector3(0.07, 0.07, 0.03)), Vector3(-0.09, 0.24, -0.18), Color(0.1, 0.08, 0.08))
	adornar("cabeza", Efectos.caja(Vector3(0.07, 0.07, 0.03)), Vector3(0.09, 0.24, -0.18), Color(0.1, 0.08, 0.08))


func _armar_dummy(piel: Color, ropa: Color, pantalon: Color) -> void:
	vida = vida_max
	platform_floor_layers = 0  # si no, uno que aparece encima de otro sale despedido con él
	armar(piel, ropa, pantalon)
	_arena = Efectos.estela(Poderes.TIEMPO, 0.6 * talla, 14)
	_arena.position.y = talla
	_arena.emitting = false
	add_child(_arena)
	add_to_group("movible")


## `con`: de qué elemento es el golpe (-1, ninguno). `fuerza`: cuántos eslabones pesa.
func recibir(dano: float, impulso: Vector3, con := -1, fuerza := 1.0) -> void:
	if muerto or not Red.manda():
		return
	mirar(-impulso)
	var estaba := congelado > 0.0
	if estaba and dano >= 10.0:  # congelado se rompe
		congelado = 0.01
		dano *= 1.6
	empujar(impulso)
	vida -= dano
	_calma = 0.0
	if dano >= 4.0:
		Red.mundo("numero", [global_position + Vector3.UP * 2.0, roundi(dano)])
	if cargado > 0.0 and electrico <= 0.0 and dano >= 4.0:
		_saltar_descarga(dano, fuerza)
	if muerto:
		return
	if vida <= 0.0:
		_morir(impulso, Poderes.HIELO if estaba else con, fuerza)
		return
	# Un golpe fuerte de verdad se lleva un miembro.
	if fuerza >= Muertes.PARTE + (Muertes.PESADO if peso >= 3.0 else 0.0) and dano >= 15.0:
		var quedan: Array[String] = []
		for nombre: String in ["brazo_i", "brazo_d", "pierna_i", "pierna_d"]:
			if tiene(nombre):
				quedan.append(nombre)
		if not quedan.is_empty():
			arrancar(quedan.pick_random(), impulso * 0.7 + Vector3.UP * 4.0)


## Estaba con descarga: la mitad del golpe le salta al más cercano, una sola vez.
func _saltar_descarga(dano: float, fuerza: float) -> void:
	cargado = 0.0
	var mejor: Dummy = null
	var menos := 5.5
	for d in Juego.actual.dummies:
		var lejos := d.global_position.distance_to(global_position)
		if d != self and not d.muerto and d.bando == 0 and lejos < menos:
			menos = lejos
			mejor = d
	if mejor == null:
		return
	Red.mundo("rayo", [global_position + Vector3.UP * talla, mejor.global_position + Vector3.UP * mejor.talla])
	mejor.tirador = tirador
	mejor.recibir(dano * 0.5, (mejor.global_position - global_position).normalized() * 4.0, Poderes.RAYO, fuerza * 0.5)


## Lo salpicó una poción. Es la misma que toma un mago: al bicho también le hace bien, salvo que
## la calma lo frena y la furia no le deja distinguir a los suyos.
func pocima(tipo: String, cuanto: float) -> void:
	match tipo:
		"curar":
			if Red.manda():
				vida = minf(vida_max, vida + cuanto)
		"prisa":
			prisa = maxf(prisa, cuanto)
		"fuerza":
			furia = maxf(furia, cuanto)
		"calma":
			lento = maxf(lento, cuanto)


func _salpicado(delta: float) -> void:
	for e: Array in [[prisa, "prisa"], [furia, "fuerza"]]:
		if e[0] > 0.0 and randf() < 6.0 * delta:
			Juego.actual.efectos.chispas(global_position + Vector3.UP * randf_range(0.5, 1.8) * talla, Items.TIPOS[e[1]].color, 4, 2.5, 0.2, Vector3.UP)
	prisa -= delta
	furia -= delta


func quemar(segundos: float) -> void:
	if not muerto:
		fuego = maxf(fuego, segundos)


func _morir(impulso: Vector3, con := -1, fuerza := 1.0) -> void:
	if lento > 0.0:  # con el tiempo frenado, se le viene todo encima
		con = Poderes.TIEMPO
	carga = {}
	var cuanto := Muertes.nivel(fuerza, peso)
	Red.mundo("dummy_muere", [indice, impulso * 0.6, con, cuanto, _numerar() if cuanto == Muertes.DESMEMBRADO else {}])
	_tras_morir()


## Con qué número conocen todos a cada pedazo.
func _numerar() -> Dictionary:
	var ids := {}
	for nombre: String in PARTES:
		ids[nombre] = Red.nuevo_id()
	return ids


func _tras_morir() -> void:
	await get_tree().create_timer(2.2).timeout
	if muerto and not Juego.actual.oleadas.activa:
		vida = vida_max
		Red.mundo("dummy_vuelve", [indice])


## Lo saca de la arena sin que se muera.
func esconder() -> void:
	muerto = true
	visible = false
	sostenido = false
	fuego = 0.0
	electrico = 0.0
	cargado = 0.0
	ciego = 0.0
	raiz = 0.0
	lento = 0.0
	prisa = 0.0
	furia = 0.0
	_mostrar_estados(0.0)
	_arena.emitting = false
	_colision.set_deferred("disabled", true)


func volver() -> void:
	visible = true
	alza = 0.0
	global_position = casa
	_copia = Copia.new()
	rearmar()
	Juego.actual.efectos.humo(casa + Vector3.UP * 0.5, 10, 0.8, Color(0.5, 0.48, 0.45))


func morir(impulso: Vector3, con: int, cuanto: int, ids: Dictionary) -> void:
	_ids = ids.duplicate()
	_desarmando = true
	morir_como(impulso, con, cuanto)
	_desarmando = false
	_ids = {}
	lento = 0.0
	_arena.emitting = false
	Juego.actual.efectos.sacudir(0.1 * cuanto)
	Juego.actual.sonidos.tocar("golpe", 0.6, -4.0)


## Un miembro suelto: el que manda avisa a todos, y `perder` lo saca.
func arrancar(nombre: String, velocidad: Vector3) -> void:
	if _desarmando:
		super(nombre, velocidad)
	elif tiene(nombre):
		Red.mundo("dummy_pierde", [indice, nombre, velocidad, _numerar().get(nombre, 0)])


func perder(nombre: String, velocidad: Vector3, id: int) -> void:
	_ids = {nombre: id}
	super.arrancar(nombre, velocidad)


# --- Para las otras máquinas -------------------------------------------------

## Lugar, giro, paso, y cómo está.
func foto() -> PackedFloat32Array:
	var como := int(caido > 0.0) + 2 * int(sostenido) + 4 * int(fuego > 0.0) + 8 * int(volando) + 16 * int(frio > 0.1) + 32 * int(congelado > 0.0) + 64 * int(lento > 0.0) + 128 * int(electrico > 0.0) + 256 * int(cargado > 0.0) + 512 * int(_tambaleo > 0.3) + 1024 * int(ciego > 0.0) + 2048 * int(raiz > 0.0)
	return PackedFloat32Array([global_position.x, global_position.y, global_position.z, rotation.y, Vector2(andar.x, andar.z).length(), como])


func recibir_foto(f: PackedFloat32Array) -> void:
	if muerto:
		return
	_copia.poner(Vector3(f[0], f[1], f[2]), Quaternion(Vector3.UP, f[3]))
	andar = Vector3(f[4], 0, 0)
	var como := int(f[5])
	caido = 0.3 if como & 1 else 0.0
	sostenido = como & 2 != 0
	fuego = 1.0 if como & 4 else 0.0
	volando = como & 8 != 0
	frio = 0.5 if como & 16 else 0.0
	congelado = 1.0 if como & 32 else 0.0
	lento = 1.0 if como & 64 else 0.0
	electrico = 1.0 if como & 128 else 0.0
	cargado = 1.0 if como & 256 else 0.0
	ciego = 1.0 if como & 1024 else 0.0
	raiz = 1.0 if como & 2048 else 0.0
	if como & 512:
		_tambaleo = maxf(_tambaleo, 0.7)
	_mostrar_frio()


func _physics_process(delta: float) -> void:
	if muerto or Juego.actual.parado > 0.0:
		return
	alza -= delta
	_salpicado(delta)
	pose = move_toward(pose, 1.6 if alza > 0.0 else 0.0, delta * (4.0 if alza > 0.0 else 9.0))
	_arena.emitting = lento > 0.0
	_mostrar_estados(delta)
	if not Red.manda():
		if not _copia.vacia():
			global_transform = _copia.leer()
		_animar(delta)
		_gotear(delta)
		return
	_templar(delta)
	lento -= delta
	if fuego > 0.0:
		fuego -= delta
		vida -= 8.0 * delta
		_quema -= delta
		if _quema <= 0.0:
			_quema = 0.5
			Red.mundo("numero", [global_position + Vector3.UP * 2.0, 4])
		if vida <= 0.0:
			_morir(Vector3.UP * 2.0, Poderes.FUEGO)
			return
	if electrico > 0.0:
		andar = Vector3.ZERO
	else:
		_decidir(delta)
	var rapidez := empuje.length()
	var perdida := mover(delta)
	if perdida > 9.0 and not sostenido:
		_estrellarse(rapidez, perdida)
	elif global_position.y < -15.0:
		_morir(Vector3.ZERO)


## Qué tan rápido vive: con el tiempo frenado, a un tercio.
func _ritmo() -> float:
	return (0.33 if lento > 0.0 else 1.0) * (1.5 if prisa > 0.0 else 1.0)


func _decidir(delta: float) -> void:
	# Cuando lo dejan tranquilo, vuelve caminando a su lugar.
	_calma = 0.0 if sostenido or caido > 0.0 else _calma + delta
	var vuelta := casa - global_position
	vuelta.y = 0.0
	andar = Vector3.ZERO
	if _calma > 2.0:
		if vuelta.length() > 0.3:
			andar = vuelta.normalized() * 2.2
			mirar(andar, 0.15)
		else:
			mirar(Juego.actual.mago_cercano(global_position).global_position - global_position, 0.1)


## Chocó fuerte contra una pared, el piso u otro dummy.
func _estrellarse(rapidez: float, perdida: float) -> void:
	for i in get_slide_collision_count():
		var golpe := get_slide_collision(i)
		var blanco := golpe.get_collider() as Mago
		if blanco != null and tirador != 0 and blanco.quien != tirador:
			Juego.actual.hechizos.pegar(blanco, rapidez * 1.6, -golpe.get_normal() * rapidez * 0.6, tirador)
		var otro := golpe.get_collider() as Dummy
		if otro != null and otro != self and not (otro.bando != 0 and otro.bando == tirador):  # lo que tira un mago no voltea a los suyos
			otro.recibir(rapidez * 1.6, -golpe.get_normal() * rapidez * 0.6, Poderes.PIEDRA, rapidez / 12.0)
	Juego.actual.sonidos.tocar("golpe", 0.8, -6.0)
	if not carga.is_empty():
		var c := carga
		carga = {}
		Juego.actual.hechizos.estallar(global_position + Vector3.UP * 0.4, c)
	recibir(perdida * 1.8, -empuje * 0.2, Poderes.VIENTO, perdida / 8.0)
