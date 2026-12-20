class_name Maniqui
extends Dummy
## Una figura de muestra: camina en su lugar con un efecto puesto, que no se gasta nunca. No se muere.
## Los elementos se lo cambian según la tabla de Estados; al rato vuelve a estar como empezó.

const PASEO := 0.65
const VUELVE := 6.0

var numero := 0
var de_base := ""  # el efecto que muestra
var estado := ""
var mal := -1  # o, en la otra rama, cuál de Males
var dicho := ""  # lo último que le pasó, para el cartel
var dicho_hace := 99.0
var _faltan := 0.0
var _lado := 1.0
var _ve_mal := Vector3.ZERO
var _gotas := 0.0


func _ready() -> void:
	_armar_dummy(Color(0.8, 0.7, 0.52), Color(0.62, 0.53, 0.4), Color(0.45, 0.37, 0.28))
	for s: float in [-0.09, 0.09]:
		adornar("cabeza", Efectos.caja(Vector3(0.07, 0.07, 0.03)), Vector3(s, 0.24, -0.18), Color(0.1, 0.08, 0.08))
	_lado = 1.0 if numero % 2 == 0 else -1.0
	estado = de_base
	if mal != -1:
		Males.marcar(self, [mal])


func recibir(_dano: float, impulso: Vector3, con := -1, _fuerza := 1.0) -> void:
	if muerto or not Red.manda():
		return
	empujar(impulso.limit_length(7.0))
	if con != -1 and mal == -1:
		Red.mundo("muestra", [numero, con])


func _morir(_impulso: Vector3, _con := -1, _fuerza := 1.0) -> void:
	pass


## Le llegó un elemento. En todas las máquinas.
func llega(elemento: int) -> void:
	if muerto or mal != -1:
		return
	var j := Juego.actual
	var pecho := global_position + Vector3.UP
	j.efectos.brote(elemento, pecho, 14, 4.0, 0.5, 0.45)
	var r := Estados.pasa(estado, elemento)
	if r.is_empty():
		_decir("nada")
		return
	var antes := estado
	poner(r[0], r[2])
	match r[1]:
		"vapor":
			j.efectos.humo(pecho, 12, 0.8, Color(0.8, 0.85, 0.9))
			j.sonidos.tocar("puf", 1.5, -6.0)
		"contagia":
			for v: Maniqui in vecinos():
				v.poner(estado, "le pasó")
				j.efectos.trazo(pecho, v.global_position + Vector3.UP, Estados.LISTA[estado].color, 0.18)
		"salta":
			for v: Maniqui in vecinos().slice(0, 1):
				j.efectos.rayo(pecho, v.global_position + Vector3.UP, Poderes.COLORES[Poderes.RAYO], 0.16)
				v.poner("electrocutado", "le saltó")
		"estalla":
			j.efectos.explosion(pecho, [Poderes.FUEGO, Poderes.FUEGO], 2.0, 2.4)
			empujar(Vector3(0, 5, 0))
		"quiebra":
			morir(Vector3.UP * 4.0, Poderes.HIELO if antes == "congelado" else Poderes.PIEDRA, Muertes.DESMEMBRADO, {})
			_faltan = 2.6


func vecinos() -> Array:
	return Juego.actual.muestrario.figuras.filter(func(m: Maniqui) -> bool: return m != self and not m.muerto and m.casa.distance_to(casa) < 3.2)


func poner(cual: String, por: String) -> void:
	estado = cual
	_faltan = VUELVE
	_decir(por)


func _decir(que: String) -> void:
	dicho = que
	dicho_hace = 0.0


func _physics_process(delta: float) -> void:
	dicho_hace += delta
	if estado != de_base:
		_faltan -= delta
		if _faltan <= 0.0:
			if muerto:
				volver()
			estado = de_base
	if muerto or Juego.actual.parado > 0.0:
		return
	vida = vida_max
	fuego = 1.0 if estado == "llamas" else 0.0
	frio = 0.75 if estado == "frio" else 0.0
	congelado = 1.0 if estado == "congelado" else 0.0
	electrico = 1.0 if estado == "electrocutado" else 0.0
	cargado = 1.0 if estado == "cargado" else 0.0
	ciego = 1.0 if estado == "encandilado" else 0.0
	raiz = 1.0 if estado == "raices" else 0.0
	lento = 1.0 if estado == "lento" else 0.0
	prisa = 1.0 if estado == "apurado" else 0.0
	furia = 1.0 if estado == "furioso" else 0.0
	_arena.emitting = lento > 0.0
	_salpicado(delta)
	_mostrar_frio()
	_mostrar_estados(delta)
	_pasear(delta)
	mover(delta)
	var lejos := (casa - global_position) * Vector3(1, 0, 1)
	if lejos.length() > 1.4 or congelado > 0.0 or estado == "piedra" or raiz > 0.0 or electrico > 0.0:
		global_position += lejos * minf(1.0, 2.0 * delta)
	if global_position.y < -3.0:
		global_position = casa


## Va y viene, así se ve cómo camina cada uno.
func _pasear(delta: float) -> void:
	andar = Vector3.ZERO
	if electrico > 0.0 or estado == "piedra":
		return
	var x := global_position.x - casa.x
	if x * _lado > PASEO:
		_lado = -_lado
	var paso: float = 1.5 * _ritmo() * (Males.factor({mal: 0.0}, "paso") if mal != -1 else 1.0)
	var dir := Vector3(_lado, 0, clampf((casa.z - global_position.z) * 2.0, -1, 1))
	if ciego > 0.0:  # para cualquier lado
		if randf() < 3.0 * delta or _ve_mal == Vector3.ZERO:
			_ve_mal = (Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) + (casa - global_position) * Vector3(1, 0, 1)).normalized()
		dir = _ve_mal
	elif estado == "furioso":
		paso *= 1.3
		pose = 0.8
	mirar(dir, minf(1.0, 8.0 * delta))
	andar = dir.normalized() * paso


func _mostrar_estados(delta: float) -> void:
	super(delta)
	if muerto:
		return
	var ef := Juego.actual.efectos
	_gotas -= delta
	match estado:
		"mojado":
			cubrir(Color(0.1, 0.25, 0.5, 0.5))
			if _gotas <= 0.0:
				_gotas = 0.16
				ef.chispas(global_position + Vector3(randf_range(-0.3, 0.3), randf_range(0.5, 1.6), randf_range(-0.3, 0.3)), Color(0.5, 0.75, 1.0), 2, 1.2, 0.16, Vector3.DOWN)
		"piedra":
			cubrir(Color(0.5, 0.49, 0.46, 0.94))
		"veneno":
			cubrir(Color(0.3, 0.55, 0.08, 0.5))
			if _gotas <= 0.0:
				_gotas = 0.35
				ef.humo(global_position + Vector3.UP * randf_range(0.8, 1.7), 2, 0.3, Color(0.35, 0.6, 0.1))
		"sangrando":
			if _gotas <= 0.0:
				_gotas = 0.9
				ef.sangrar(global_position + Vector3.UP * 0.9, andar, 2)
		"furioso":
			cubrir(Color(0.8, 0.08, 0.05, 0.4))
