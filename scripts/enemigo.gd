class_name Enemigo
extends Dummy
## Un bicho que ataca. Se rige por lo mismo que los magos: lo empujan, se cae, pierde miembros.
## Va por el que está más cerca, y más todavía por el que está cargando un hechizo grande.
## Piensa sólo en la máquina que manda; las demás lo copian.

enum { DUENDE, BRUJO, OGRO }
## `peso` divide lo que lo empujan; `aviso` son los segundos que levanta los brazos antes de pegar.
const TIPOS := [
	{"nombre": "duende", "vida": 35.0, "peso": 0.7, "talla": 0.75, "rapidez": 4.4, "alcance": 1.3, "aviso": 0.35, "espera": 1.0, "dano": 7.0,
		"piel": Color(0.45, 0.62, 0.25), "ropa": Color(0.35, 0.26, 0.18), "pantalon": Color(0.28, 0.2, 0.15)},
	{"nombre": "brujo", "vida": 55.0, "peso": 1.0, "talla": 1.0, "rapidez": 2.6, "alcance": 11.0, "aviso": 0.8, "espera": 2.6, "dano": 20.0,
		"piel": Color(0.62, 0.6, 0.7), "ropa": Color(0.4, 0.14, 0.34), "pantalon": Color(0.24, 0.1, 0.24)},
	{"nombre": "ogro", "vida": 280.0, "peso": 4.0, "talla": 1.75, "rapidez": 1.8, "alcance": 2.6, "aviso": 1.0, "espera": 1.6, "dano": 34.0,
		"piel": Color(0.5, 0.42, 0.38), "ropa": Color(0.3, 0.3, 0.34), "pantalon": Color(0.22, 0.2, 0.22)}]

var tipo := DUENDE
var _d: Dictionary
var _enfria := 1.0  # falta para poder pegar de nuevo
var _prepara := 0.0  # está por pegar
var _pared: Muro  # le pega a esta pared, no a un mago
var _rodea := 0.0
var _lado := Vector3.ZERO
var _donde := Vector3.ZERO  # dónde cae el golpe que prepara
var _quieto := 0.0


func _ready() -> void:
	_d = TIPOS[tipo]
	vida_max = _d.vida
	peso = _d.peso
	talla = _d.talla
	_armar_dummy(_d.piel, _d.ropa, _d.pantalon)
	for s: float in [-1.0, 1.0]:  # los ojos brillan: de lejos se ve que está vivo
		var ojo := MeshInstance3D.new()
		ojo.mesh = Efectos.caja(Vector3(0.09, 0.06, 0.04))
		ojo.position = Vector3(s * 0.09, 0.24, -0.19)
		var m := Efectos.mate(Color(1, 0.8, 0.2))
		m.emission_enabled = true
		m.emission = Color(1, 0.55, 0.1)
		m.emission_energy_multiplier = 2.0
		ojo.material_override = m
		partes["cabeza"].add_child(ojo)
	match tipo:
		DUENDE:
			for s: float in [-1.0, 1.0]:
				adornar("cabeza", Efectos.caja(Vector3(0.24, 0.1, 0.06)), Vector3(s * 0.28, 0.26, 0), _d.piel)
			adornar("brazo_d", Efectos.caja(Vector3(0.05, 0.05, 0.5)), Vector3(0, -0.56, -0.25), Color(0.7, 0.7, 0.75))
		BRUJO:
			adornar("cabeza", Efectos.cono(0.26, 0.02, 0.6), Vector3(0, 0.66, 0), _d.ropa)
			adornar("torso", Efectos.cono(0.42, 0.24, 0.7), Vector3(0, -0.55, 0), _d.ropa)
		OGRO:
			for s: float in [-1.0, 1.0]:
				adornar("cabeza", Efectos.cono(0.06, 0.01, 0.26), Vector3(s * 0.14, 0.48, 0), Color(0.85, 0.8, 0.68))
			adornar("brazo_d", Efectos.caja(Vector3(0.22, 0.22, 0.9)), Vector3(0, -0.6, -0.4), Color(0.38, 0.25, 0.14))


## Sale de nuevo en otro lugar: los muertos se reusan.
func nacer(donde: Vector3) -> void:
	casa = donde
	vida = vida_max
	_enfria = randf_range(0.5, 1.2)
	_prepara = 0.0
	_rodea = 0.0
	lento = 0.0
	tirador = 0
	volver()


func _tras_morir() -> void:
	pass  # no vuelve solo: lo trae la próxima ronda


## Sus pedazos son de cada máquina: con muchos bichos, mandarlos todos sería demasiado.
func _numerar() -> Dictionary:
	return {}


func _blanco() -> Mago:
	var mejor: Mago = null
	var menos := 99999.0
	for m: Mago in Juego.actual.magos.values():
		if m.muerto:
			continue
		# Cargar los atrae.
		var cuesta := m.global_position.distance_to(global_position) - 2.0 * minf(6.0, m.conjuro.cadena.size())
		if cuesta < menos:
			menos = cuesta
			mejor = m
	return mejor


func _decidir(delta: float) -> void:
	andar = Vector3.ZERO
	var ritmo := _ritmo()
	if sostenido or caido > 0.0 or congelado > 0.0 or _tambaleo > 0.5:
		_prepara = 0.0
		return
	_enfria -= delta * ritmo
	if _prepara > 0.0:
		_prepara -= delta * ritmo
		if _prepara <= 0.0:
			_enfria = _d.espera
			_pegar()
		return
	var m := _blanco()
	if m == null:
		return
	var hacia := (m.global_position - global_position) * Vector3(1, 0, 1)
	var lejos := hacia.length()
	var dir := hacia.normalized()
	if _rodea > 0.0:
		_rodea -= delta
		dir = (_lado + dir * 0.25).normalized()
	elif lejos < _d.alcance and m.altura < 2.0 + _d.alcance:
		mirar(hacia, 0.3)
		if _enfria <= 0.0:
			_levantar(m.global_position * Vector3(1, 0, 1), null)
		elif tipo == BRUJO and lejos < 5.0:
			andar = -dir * _d.rapidez * ritmo
		return
	mirar(dir, 0.2)
	var piernas := int(tiene("pierna_i")) + int(tiene("pierna_d"))
	andar = dir * _d.rapidez * ritmo * [0.45, 0.7, 1.0][piernas]
	# Una pared en el medio: el ogro la rompe, los demás la rodean.
	for i in get_slide_collision_count():
		var contra := get_slide_collision(i).get_collider() as Node  # null si ya lo borraron
		var pared := contra.get_parent() as Muro if contra != null else null
		if pared == null:
			continue
		if tipo == OGRO:
			if _enfria <= 0.0:
				_levantar(global_position + dir * 1.6, pared)
		elif _rodea <= 0.0:
			_lado = pared.global_basis.x * (1.0 if pared.to_local(global_position).x >= 0.0 else -1.0)
			_rodea = 0.8
		return
	# Trabado contra otra cosa: prueba por un costado.
	_quieto = _quieto + delta if get_position_delta().length() < andar.length() * delta * 0.25 else 0.0
	if _quieto > 0.4:
		_quieto = 0.0
		_lado = dir.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
		_rodea = 0.7


func _levantar(donde: Vector3, pared: Muro) -> void:
	_prepara = _d.aviso
	_pared = pared
	_donde = donde
	Red.mundo("bicho_levanta", [indice, _d.aviso / _ritmo(), donde])


## En todas las máquinas: se ve venir.
func levantar(segundos: float, donde: Vector3) -> void:
	alza = segundos + 0.1
	if tipo == OGRO:
		Juego.actual.efectos.aviso(donde, 2.2, segundos, Color(1, 0.3, 0.15))
	elif tipo == BRUJO:
		Juego.actual.sonidos.tocar("tele", 1.5, -12.0)


func _pegar() -> void:
	var dano: float = _d.dano
	var dir := ((_donde - global_position) * Vector3(1, 0, 1)).normalized()
	match tipo:
		BRUJO:
			Red.mundo("dardo", [Red.nuevo_id(), global_position + Vector3.UP * 1.2 + dir * 0.7, dir])
			return
		OGRO:
			Red.mundo("porrazo", [_donde])
	if is_instance_valid(_pared):
		Red.mundo("pared", [_pared.numero, dano * 0.2])
		return
	for m: Mago in Juego.actual.magos.values():
		var fuera := (m.global_position - (_donde if tipo == OGRO else global_position)) * Vector3(1, 0, 1)
		if m.muerto or m.altura > 2.5 or fuera.length() > (2.2 if tipo == OGRO else 1.8):
			continue
		var empuja := dir * 15.0 + Vector3.UP * 6.0 if tipo == OGRO else dir * 5.0
		Juego.actual.hechizos.lastimar(m, dano, empuja, Poderes.PIEDRA if tipo == OGRO else -1, 3.0 if tipo == OGRO else 1.0)
