class_name Aprendiz
extends Mago
## Un compañero para jugar solo: carga fuego y lo tira, y a vos te toca cuidarlo. Toca el ritmo
## como cualquiera, así que se equivoca: cuanto más larga la cadena, más. Con el pulso lento casi
## no erra, y entonces se anima a cadenas más largas.

const NUMERO := 99

var _piensa := 1.5
var _meta := 4  # cuántas cadenas piensa hacer
var _acierta := true
## Lo que lleva: no da nada, pero se lo pueden sacar cuando cae.
var bolsa := [{"t": "baston1", "n": 1}, {"t": "alero", "n": 1}, {"t": "lana", "n": 1}, {"t": "liebre", "n": 1}, {"t": "cobre", "n": 1}, {"t": "curar", "n": 2, "q": 2}, {"t": "fuerza", "n": 1, "q": 1}, {"t": "hierro", "n": 2}]


func _init() -> void:
	quien = NUMERO
	nombre = "Aprendiz"
	aspecto = 1
	bot = true


func _equipar() -> void:
	super()
	_vestir_bolsa()


## Se le ve lo que tiene puesto.
func _vestir_bolsa() -> void:
	var de := {Items.TUNICA: "tunica0", Items.BOTAS: "botas0", Items.CABEZA: ""}
	var palo := -1
	for c: Dictionary in bolsa:
		if Items.de(c).clase == Items.BASTON:
			palo = Items.de(c).cual
		elif de.has(Items.de(c).clase):
			de[Items.de(c).clase] = c.t
	equipar(palo)
	vestir_ropa(de.values())


func _dejar_cosas() -> void:
	Juego.actual.atender(quien, "mi_cuerpo", [bolsa])
	bolsa = []
	_vestir_bolsa()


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
	if Experimentos.con_companero() and not conjuro.activo() and _acompanar(otro, delta):
		return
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


# --- De compañero, en las ramas de a dos ---------------------------------------

var _vistos := 0  # cuántos eslabones le vi al otro
var _espera := 0.0
var _regala := 0.0

## Anda cerca y sigue al otro. Devuelve si está ocupado con eso.
func _acompanar(otro: Mago, delta: float) -> bool:
	_espera -= delta
	_regala -= delta
	if otro.muerto:
		return false
	var pelea := Juego.actual.dummies.any(func(d: Dummy) -> bool: return d is Enemigo and not d.muerto and d.bando == 0)
	for ruina in Juego.actual.ruinas:
		if pelea and ruina.estado != Ruina.SUENA:
			continue
		if ruina.adentro(otro) or ruina.estado == Ruina.SUENA:
			destino = ruina.centro() + Vector3(1.6, 0, 1.0)
			if ruina.estado == Ruina.SUENA and Experimentos.puesto == Experimentos.RUINAS:
				# Pone sólo lo que a vos te falta, y de dos iguales a la vez, la segunda. Las de cualquiera son tuyas.
				for i in range(ruina._primera(), ruina.notas.size()):
					var n: Dictionary = ruina.notas[i]
					if n.t > ruina.tiempo:
						break
					if ruina._completa(i) or n.p == Ruina.CUALQUIERA or (n.p in Mago.gemas and (ruina._gemela(i) == -1 or ruina._gemela(i) > i)):
						continue
					var erra := Experimentos.valor(Experimentos.RUINAS, Experimentos.AYUDANTE) == 1 and randf() < 0.08
					ruina.tocar(self, (int(n.p) + 1) % 2 if erra else int(n.p))
					break
			return true
	var lejos := global_position.distance_to(otro.global_position)
	if lejos > 2.8 or lejos < 1.3:
		destino = otro.global_position * Vector3(1, 0, 1) + Vector3(1.9, 0, 0.2)
	var c := otro.conjuro
	if not c.activo() or Experimentos.puesto != Experimentos.DUO:
		_vistos = 0
		return not (Juego.actual.oleadas.activa or pelea)
	if c.cadena.size() < _vistos:
		_vistos = 0
	if _entre_dos() == Experimentos.SOLO_AYUDAS:
		if c.cadena.size() >= 2 and _regala <= 0.0:
			_regala = 12.0
			pose = 1.3
			Juego.actual.efectos.trazo(mano(), otro.mano(), Poderes.COLORES[Poderes.TIEMPO], 0.2)
			Juego.actual.efectos.brote(Poderes.TIEMPO, otro.global_position + Vector3.UP, 24, 3.0, 0.5, 0.6)
			sonar("tiempo", 1.0, 4.0)
			otro.dar_tiempo(6.0)
		return true
	if a_quien_ayudo() != otro or c.cadena.is_empty() or c.figura != -1 or c.rayo > 0.0:
		return true
	var ultimo: int = c.cadena[-1]
	var pone: int = Poderes.VIENTO if ultimo == Poderes.FUEGO else Poderes.FUEGO
	var calidad := Conjuro.PERFECTO
	if Experimentos.valor(Experimentos.DUO, Experimentos.APRENDIZ) == 1 and randf() < 0.125:
		calidad = Conjuro.MAL
	if _entre_dos() == Experimentos.POR_TURNOS:
		if otro.le_toca_al_que_ayuda() and c.tiempo >= c.periodo():
			ofrecer(otro, pone, calidad)
	elif c.cadena.size() > _vistos and _descanso <= 0.0:  # toca apenas tocaste vos, en el mismo pulso
		if _espera < -0.2:
			_espera = 0.07
		elif _espera <= 0.0:
			_espera = -1.0
			ofrecer(otro, ultimo if _entre_dos() == Experimentos.JUNTOS else pone, calidad)
			_vistos = c.cadena.size()
	return true
