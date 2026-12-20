class_name Orbe
extends Node3D
## La bola de fuego, con todo lo que le cambiaron: vuela, dobla, atraviesa, cruza puertas y estalla.

var golpe: Golpe
var quien := 1
var hechizo := 0  # con qué número lo conocen todos
var direccion := Vector3.FORWARD
var _vida := 1.7
var _rapidez := 16.0
var _giro := 0.0
var astilla := false  # un pedazo de otra que se quebró
var _se_debilita := false
var _se_quiebra := false
var _talla := 1.0
var _trazo := Vector3.INF  # desde dónde falta dibujar la línea
var _quedan := 0  # cuerpos que todavía atraviesa
var _pasados: Array[RID] = []
var _esfera := CapsuleShape3D.new()  # alta: le pega también al que el golpe anterior levantó


func _ready() -> void:
	_rapidez = golpe.rapidez()
	_giro = 2.4 * golpe.mod(Poderes.TELEQUINESIS)
	_vida += minf(3.0, 0.4 * golpe.mod(Poderes.TELEQUINESIS))
	_quedan = golpe.atraviesa()
	if Experimentos.de_bolas():
		_vida = [0.85, 13.0 / _rapidez, 2.5][Experimentos.valor(Experimentos.PROYECTILES, Experimentos.ALCANCE)]
		_se_debilita = not golpe.es_aire() and Experimentos.valor(Experimentos.PROYECTILES, Experimentos.AL_PEGAR) == 0
		_se_quiebra = golpe.forma == Poderes.FUEGO and golpe.es_veloz() and Experimentos.valor(Experimentos.PROYECTILES, Experimentos.AL_PEGAR) == 3
	if astilla:
		_vida = 0.4
		_rapidez = 15.0
		_quedan = 0
		_se_quiebra = false
	_esfera.radius = clampf(0.3 + 0.05 * golpe.potencia, 0.35, 0.8)
	_esfera.height = 2.6
	var r := 0.16 + 0.08 * minf(golpe.potencia, 14.0)
	var puestos := []
	for p: int in golpe.cadena:
		if p in puestos:
			continue
		var n := Efectos.nucleo(p, r * (1.0 if puestos.is_empty() else 0.45 + 0.08 * mini(6, golpe.mod(p))))
		add_child(n)
		n.add_child(Efectos.estela(p, r * 1.2, 26 if puestos.is_empty() else mini(40, 10 + golpe.mod(p) * 5)))
		if not puestos.is_empty():  # los que se suman giran alrededor
			n.position = Vector3.RIGHT.rotated(Vector3.UP, puestos.size() * 2.1) * r * 1.3
		puestos.append(p)
	if Puesto.todos("orbe").size() < 10:
		var luz := OmniLight3D.new()
		luz.light_color = Poderes.COLORES[golpe.forma]
		luz.light_energy = 2.0 + golpe.potencia * 0.5
		luz.omni_range = 5.0 + golpe.potencia
		add_child(luz)
	add_to_group("orbe")


func _physics_process(delta: float) -> void:
	_vida -= delta
	var mago: Mago = Juego.actual.magos.get(quien)
	if _giro > 0.0 and mago != null:
		var hacia := (mago.mira - global_position) * Vector3(1, 0, 1)
		if hacia.length() > 0.5:
			var a := direccion.signed_angle_to(hacia.normalized(), Vector3.UP)
			direccion = direccion.rotated(Vector3.UP, clampf(a, -_giro * delta, _giro * delta))
	rotate_y(9.0 * delta)
	# De a pasitos: con mucho viento, en un cuadro cruza media arena.
	var falta := _rapidez * delta
	if _trazo == Vector3.INF:
		_trazo = global_position
	while falta > 0.0:
		var paso := minf(falta, 0.45)
		falta -= paso
		global_position += direccion * paso
		global_position.y = lerpf(global_position.y, 1.2, minf(1.0, paso * 0.4))
		for p: Puertas in Puesto.todos("puertas"):
			var sale: Variant = p.cruzar(self, global_position)
			if sale != null:
				_trazar()
				global_position = sale
				_trazo = sale
		if _trazo.distance_to(global_position) > 2.0:
			_trazar()
		for c: Cadaver in Puesto.todos("cadaver"):  # a una estatua de hielo le pega
			if c.con == Poderes.HIELO and Vector2(c.donde().x - global_position.x, c.donde().z - global_position.z).length() < 0.7:
				_llegar()
				return
		if _choca():
			_llegar()
			return
	if Experimentos.de_bolas():  # no llega a ningún lado: se deshace en el aire
		scale = Vector3.ONE * maxf(0.05, _talla * clampf(_vida / 0.2, 0.0, 1.0))
		if _vida <= 0.0:
			Juego.actual.efectos.humo(global_position, 4, 0.35)
			queue_free()
		return
	if _vida <= (0.0 if Red.manda() else -0.6):
		_llegar()


## Muy rápida no se ve: se ve por dónde pasó.
func _trazar() -> void:
	if _rapidez > 40.0 and _trazo.distance_to(global_position) > 0.1:
		Juego.actual.efectos.trazo(_trazo, global_position, Poderes.COLORES[golpe.forma].lerp(Poderes.COLORES[Poderes.VIENTO], 0.5), 0.15 + 0.04 * minf(8.0, golpe.potencia))
	_trazo = global_position


## Si tocó algo que no puede atravesar.
func _choca() -> bool:
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = _esfera
	consulta.transform = Transform3D(Basis(), global_position + Vector3.UP * 0.7)
	var no: Array[RID] = _pasados.duplicate()
	for m: Mago in Juego.actual.magos.values():
		if m.quien == quien or not Red.se_lastiman():
			no.append(m.get_rid())
	for d in Juego.actual.dummies:  # los muertos que levantó alguien no estorban
		if d.bando != 0:
			no.append(d.get_rid())
	consulta.exclude = no
	consulta.collision_mask = 1
	for r: Dictionary in get_world_3d().direct_space_state.intersect_shape(consulta, 6):
		if _se_quiebra and (r.collider is Cuerpo or r.collider is Objeto):
			_pasados.append(r.rid)
			_quebrar(r.collider, r.rid)
			return true
		if _quedan <= 0 or not (r.collider is Cuerpo or r.collider is Objeto):
			return true
		_quedan -= 1
		_pasados.append(r.rid)
		Juego.actual.efectos.chispas(global_position, Poderes.COLORES[golpe.forma], 12, 9.0, 0.6, direccion)
		if Red.manda():
			Juego.actual.hechizos.tocar(r.collider, golpe, golpe.dano() * 0.7, direccion * (12.0 + 3.0 * golpe.potencia) + Vector3.UP * 4.0 if golpe.es_aire() else direccion * (6.0 + golpe.potencia), quien, direccion)
		if _se_debilita:  # dejó un fuego en ése
			golpe.potencia *= (_quedan + 1.0) / (_quedan + 2.0)
			_talla = sqrt((_quedan + 1.0) / (golpe.atraviesa() + 1.0))
	return false


## La veloz pega y se parte: los pedazos siguen, abiertos en abanico.
func _quebrar(contra: Node3D, rid: RID) -> void:
	if Red.manda():
		Juego.actual.hechizos.tocar(contra, golpe, golpe.dano() * 0.7, direccion * (6.0 + golpe.potencia), quien, direccion)
	Juego.actual.efectos.chispas(global_position, Poderes.COLORES[golpe.forma], 20, 10.0, 0.6, direccion)
	var n := mini(6, 2 + golpe.mod(Poderes.VIENTO))
	for i in n:
		var o := Orbe.new()
		o.golpe = Golpe.con([golpe.forma], golpe.potencia * 1.4 / n)
		o.quien = quien
		o.hechizo = hash([hechizo, "astilla", i])
		o.direccion = direccion.rotated(Vector3.UP, lerpf(-0.75, 0.75, i / (n - 1.0)))
		o.astilla = true
		o._pasados = [rid]
		Juego.actual.add_child(o)
		o.global_position = global_position


func _llegar() -> void:
	if _se_quiebra and not _pasados.is_empty():
		queue_free()
		return
	_trazar()
	if Red.manda():
		Juego.actual.hechizos.impacto(global_position, golpe, quien, hechizo, direccion)
		queue_free()
	else:
		# Acá ya chocó: se esconde hasta que el que manda diga dónde estalla.
		visible = false
		set_physics_process(false)
		get_tree().create_timer(2.0).timeout.connect(queue_free)
