class_name Enemigo
extends Dummy
## Un bicho que ataca. Se rige por lo mismo que los magos: lo empujan, se cae, pierde miembros.
## Va por el que está más cerca, y más todavía por el que está cargando un hechizo grande.
## Piensa sólo en la máquina que manda; las demás lo copian.

enum { DUENDE, BRUJO, OGRO, MUNECO, ESPIRITU, GUARDIAN }
## `peso` divide lo que lo empujan; `aviso` son los segundos que levanta los brazos antes de pegar.
const TIPOS := [
	{"nombre": "duende", "vida": 35.0, "peso": 0.7, "talla": 0.75, "rapidez": 4.4, "alcance": 1.3, "aviso": 0.35, "espera": 1.0, "dano": 7.0,
		"piel": Color(0.45, 0.62, 0.25), "ropa": Color(0.35, 0.26, 0.18), "pantalon": Color(0.28, 0.2, 0.15)},
	{"nombre": "brujo", "vida": 55.0, "peso": 1.0, "talla": 1.0, "rapidez": 2.6, "alcance": 11.0, "aviso": 0.8, "espera": 2.6, "dano": 20.0,
		"piel": Color(0.62, 0.6, 0.7), "ropa": Color(0.4, 0.14, 0.34), "pantalon": Color(0.24, 0.1, 0.24)},
	{"nombre": "ogro", "vida": 280.0, "peso": 4.0, "talla": 1.75, "rapidez": 1.8, "alcance": 2.6, "aviso": 1.0, "espera": 1.6, "dano": 34.0,
		"piel": Color(0.5, 0.42, 0.38), "ropa": Color(0.3, 0.3, 0.34), "pantalon": Color(0.22, 0.2, 0.22)},
	{"nombre": "muñeco", "vida": 60.0, "peso": 1.0, "talla": 1.0, "rapidez": 3.2, "alcance": 1.3, "aviso": 0.4, "espera": 1.0, "dano": 12.0,  # un dummy levantado
		"piel": Color(0.86, 0.72, 0.45), "ropa": Color(0.72, 0.55, 0.32), "pantalon": Color(0.5, 0.36, 0.22)},
	{"nombre": "espíritu", "vida": 60.0, "peso": 1.0, "talla": 1.0, "rapidez": 3.6, "alcance": 1.6, "aviso": 0.4, "espera": 1.0, "dano": 10.0,  # los números salen de Espiritu
		"piel": Color.WHITE, "ropa": Color.WHITE, "pantalon": Color.WHITE},
	{"nombre": "guardián", "vida": 420.0, "peso": 7.0, "talla": 2.4, "rapidez": 2.1, "alcance": 3.6, "aviso": 0.95, "espera": 1.3, "dano": 36.0,  # el de una ruina
		"piel": Color(0.36, 0.35, 0.36), "ropa": Color(0.27, 0.265, 0.28), "pantalon": Color(0.22, 0.215, 0.23)}]
const ABANICO := 5  # dardos que tira de lejos

var tipo := DUENDE
var _d: Dictionary
var _enfria := 1.0  # falta para poder pegar de nuevo
var _prepara := 0.0  # está por pegar
var _pared: Muro  # le pega a esta pared, no a un mago
var _rodea := 0.0
var _lado := Vector3.ZERO
var _donde := Vector3.ZERO  # dónde cae el golpe que prepara
var _quieto := 0.0
var _lejos := false  # el guardián está por tirar, no por pegar
var dura := 0.0  # segundos que le quedan a uno levantado
var _humea: CPUParticles3D
var _aro: MeshInstance3D  # en el piso, para no confundirlo con un enemigo


## El ogro y el guardián pegan parecido: un porrazo en el piso.
func _grande() -> bool:
	return tipo in [OGRO, GUARDIAN]


func _datos() -> Dictionary:
	return TIPOS[tipo]


func _ready() -> void:
	_d = _datos()
	vida_max = _d.vida
	if tipo == GUARDIAN:  # más magos, más aguante
		vida_max *= 0.5 + 0.5 * Juego.actual.magos.size()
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
		GUARDIAN:
			for s: float in [-1.0, 1.0]:
				adornar("cabeza", Efectos.cono(0.09, 0.05, 0.3), Vector3(s * 0.24, 0.42, 0), Color(0.5, 0.46, 0.38))
				adornar("cabeza", Efectos.cono(0.05, 0.0, 0.3), Vector3(s * 0.27, 0.68, 0), Color(0.5, 0.46, 0.38))
			adornar("torso", Efectos.caja(Vector3(0.95, 0.24, 0.5)), Vector3(0, 0.3, 0), Color(0.3, 0.295, 0.3))
			adornar("brazo_d", Efectos.caja(Vector3(0.3, 0.36, 0.36)), Vector3(0, -0.6, -0.1), Color(0.3, 0.295, 0.3))
			adornar("brazo_i", Efectos.caja(Vector3(0.3, 0.36, 0.36)), Vector3(0, -0.6, -0.1), Color(0.3, 0.295, 0.3))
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
	prisa = 0.0
	furia = 0.0
	tirador = 0
	bando = 0
	piel_muerta = Color(0, 0, 0, 0)
	volver()


## Lo levantan de entre los muertos, en todas las máquinas. Al que murió en pedazos le faltan las
## piernas: se arrastra.
func levantarse(donde: Vector3, de: int, como: int, segundos: float) -> void:
	nacer(donde)
	bando = de
	dura = segundos
	piel_muerta = Color(0.2, 0.24, 0.2, 0.78)
	if como == Muertes.DESMEMBRADO:
		for p: String in ["pierna_i", "pierna_d"]:
			partes[p].visible = false
	if _humea == null:
		_humea = Efectos.estela(Poderes.NECROMANCIA, 0.35 * talla, 9)
		_humea.position.y = 1.3 * talla
		add_child(_humea)
		_aro = MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.62 * talla
		t.outer_radius = 0.7 * talla
		_aro.mesh = t
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Poderes.COLORES[Poderes.NECROMANCIA]
		_aro.material_override = m
		_aro.scale.y = 0.2
		_aro.position.y = 0.05
		add_child(_aro)
	Juego.actual.efectos.brote(Poderes.NECROMANCIA, donde + Vector3.UP * 0.4, 30, 4.0, 0.8, 0.9)


func _physics_process(delta: float) -> void:
	super(delta)
	if _humea != null:
		_humea.emitting = bando != 0 and not muerto
		_aro.visible = _humea.emitting
	if bando != 0 and not muerto and Red.manda():
		dura -= delta
		if dura <= 0.0:
			_morir(Vector3.ZERO)


## Un levantado no deja cuerpo: no se lo puede levantar dos veces.
func _morir(impulso: Vector3, con := -1, fuerza := 1.0) -> void:
	if bando != 0:
		lento = 0.0
		con = Poderes.ESPIRITU if tipo == ESPIRITU else Poderes.NECROMANCIA
		fuerza = 99.0
	super(impulso, con, fuerza)


func _tras_morir() -> void:
	pass  # no vuelve solo: lo trae la próxima ronda


## Sus pedazos son de cada máquina: con muchos bichos, mandarlos todos sería demasiado.
func _numerar() -> Dictionary:
	return {}


## A quiénes les pega: los bichos, a los magos y a sus muertos; los muertos, a los bichos.
func _rivales() -> Array[Cuerpo]:
	var res: Array[Cuerpo] = []
	if bando == 0:
		for m: Mago in Juego.actual.magos.values():
			if not m.muerto:
				res.append(m)
	for d in Juego.actual.dummies:
		if d != self and not d.muerto and ((d.bando == 0) != (bando == 0) or (furia > 0.0 and bando == 0)):  # furioso, le pega a cualquiera
			res.append(d)
	return res


func _blanco() -> Cuerpo:
	var mejor: Cuerpo = null
	var menos := 99999.0
	for c in _rivales():
		var cuesta := c.global_position.distance_to(global_position)
		if c is Mago:  # cargar los atrae
			cuesta -= 2.0 * minf(6.0, (c as Mago).conjuro.cadena.size())
		if cuesta < menos:
			menos = cuesta
			mejor = c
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
	if ciego > 0.0:  # no ve a nadie: camina a los tumbos
		_rodea -= delta
		if _rodea <= 0.0:
			_rodea = randf_range(0.4, 0.9)
			_lado = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		andar = _lado * _d.rapidez * 0.5 * ritmo
		mirar(_lado, 0.15)
		return
	var m := _blanco()
	var sigue := m == null and bando != 0  # sin nadie a quien pegarle, va con el que lo levantó
	if sigue:
		m = Juego.actual.magos.get(bando)
	if m == null or (sigue and m.global_position.distance_to(global_position) < 3.5):
		return
	var hacia := (m.global_position - global_position) * Vector3(1, 0, 1)
	var lejos := hacia.length()
	var dir := hacia.normalized()
	if _rodea > 0.0:
		_rodea -= delta
		dir = (_lado + dir * 0.25).normalized()
	elif not sigue and lejos < _d.alcance + (0.4 * m.talla if m is Dummy else 0.0) and m.altura < 2.0 + _d.alcance:
		mirar(hacia, 0.3)
		if _enfria <= 0.0:
			_levantar(m.global_position * Vector3(1, 0, 1), null)
		elif tipo == BRUJO and lejos < 5.0:
			andar = -dir * _d.rapidez * ritmo
		return
	if tipo == GUARDIAN and _enfria <= 0.0 and lejos > 6.0 and lejos < 13.0:  # de lejos, un abanico
		_lejos = true
		_levantar(m.global_position * Vector3(1, 0, 1), null)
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
		if _grande():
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
	if _grande() and donde.distance_to(global_position) < 6.0:
		Juego.actual.efectos.aviso(donde, 2.2, segundos, Color(1, 0.3, 0.15))
	elif tipo == BRUJO:
		Juego.actual.sonidos.tocar("tele", 1.5, -12.0)


func _pegar() -> void:
	var dano: float = _d.dano * (1.5 if furia > 0.0 else 1.0)
	var dir := ((_donde - global_position) * Vector3(1, 0, 1)).normalized()
	if _lejos:
		_lejos = false
		for k in ABANICO:
			Red.mundo("dardo", [Red.nuevo_id(), global_position + Vector3.UP * 1.2 + dir * 1.4, dir.rotated(Vector3.UP, (k - (ABANICO - 1) / 2.0) * 0.22), bando])
		return
	match tipo:
		BRUJO:
			Red.mundo("dardo", [Red.nuevo_id(), global_position + Vector3.UP * 1.2 + dir * 0.7, dir, bando])
			return
		OGRO, GUARDIAN:
			Red.mundo("porrazo", [_donde])
	if is_instance_valid(_pared):
		Red.mundo("pared", [_pared.numero, dano * 0.2])
		return
	for c in _rivales():
		var fuera := (c.global_position - (_donde if _grande() else global_position)) * Vector3(1, 0, 1)
		if c.altura > 2.5 or fuera.length() > (2.2 if _grande() else 1.8) + (0.5 * (c as Dummy).talla if c is Dummy else 0.0):
			continue
		var empuja := dir * 15.0 + Vector3.UP * 6.0 if _grande() else dir * 5.0
		var con := Poderes.PIEDRA if _grande() else -1
		if c is Mago:
			Juego.actual.hechizos.lastimar(c as Mago, dano, empuja, con, 3.0 if _grande() else 1.0)
		else:
			(c as Dummy).tirador = bando
			(c as Dummy).recibir(dano * (1.6 if bando != 0 else 1.0), empuja, con, 3.0 if _grande() else 1.0)
