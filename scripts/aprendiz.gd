class_name Aprendiz
extends Mago
## Un compañero para jugar solo: carga fuego y lo tira, y a vos te toca cuidarlo. Toca el ritmo
## como cualquiera, así que se equivoca: cuanto más larga la cadena, más. Con el pulso lento casi
## no erra, y entonces se anima a cadenas más largas.

const NUMERO := 99

var _piensa := 1.5
var _meta := 4  # cuántas cadenas piensa hacer
var _acierta := true


func _init() -> void:
	quien = NUMERO
	nombre = "Aprendiz"
	aspecto = 1
	bot = true


func _apuntar() -> void:
	agarra = false
	var mejor: Dummy = null
	var menos := 99999.0
	for d in Juego.actual.dummies:
		if d is Enemigo and not d.muerto and d.bando == 0 and d.global_position.distance_to(global_position) < menos:
			menos = d.global_position.distance_to(global_position)
			mejor = d
	if mejor != null:
		mira = mira.lerp(mejor.global_position * Vector3(1, 0, 1), 0.2)


func _process(delta: float) -> void:
	super(delta)
	if muerto or bloqueo > 0.0 or congelado > 0.0:
		return
	# Si de vos no quedó nada, va, te junta y te lleva al altar.
	var otro := Juego.actual.mago
	if otro.espera_vida and otro.nivel == Muertes.DESINTEGRADO:
		destino = Juego.ALTAR if otro.portador == quien else otro.global_position
	var hay := Juego.actual.dummies.any(func(d: Dummy) -> bool: return d is Enemigo and not d.muerto and d.bando == 0)
	if not conjuro.activo():
		_piensa -= delta
		if hay and _piensa <= 0.0:
			_meta = randi_range(3, 5)
			_piensa = randf_range(1.0, 2.0)
			conjuro.presionar(Poderes.FUEGO)
			conjuro.soltar(Poderes.FUEGO)
			_tirar_dados()
		return
	var lento := conjuro.lento > 1.0
	if lento:
		_meta = maxi(_meta, 8)
	# Si erra, toca tarde: justo afuera de la franja.
	if conjuro.tiempo / conjuro.periodo() < (1.0 if _acierta else 1.0 + Conjuro.MARGEN_BIEN + 0.03):
		return
	if conjuro.cadena.size() >= _meta or not hay:
		apretar_lanzar()
	else:
		apretar_poder(Poderes.FUEGO)
		_tirar_dados()


func _tirar_dados() -> void:
	_acierta = randf() > (0.004 if conjuro.lento > 1.0 else 0.03) * conjuro.cadena.size()
