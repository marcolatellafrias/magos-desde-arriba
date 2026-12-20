class_name Mago
extends MagoCuerpo
## Un jugador. El mío camina adonde hago clic derecho y encadena poderes con las teclas; el de un
## amigo repite lo que cuenta su máquina (`suceso` y `recibir_estado`).

## Cómo se ve lo que va cargando. Se cambia con la M y queda en Opciones.
enum { GIRAN, ABANICO, EN_BASTON, UNA_SOLA, MANOS, COLA, BRASAS, SIN_NADA }
const CARGAS := [["Giran", "dan vuelta alrededor"], ["Abanico", "quietas, en arco detrás de la cabeza"], ["Bastón", "se juntan en la punta"],
	["Una sola", "una bola adelante, que crece"], ["Manos", "se reparten entre las dos manos"], ["Cola", "lo siguen en fila por el piso"],
	["Brasas", "sin bolas: le sale la materia del cuerpo"], ["Nada", "sólo los recuadros de abajo"]]
const RAPIDEZ := 6.0
const VIDA_MAX := 100.0
const CALMA := 4.0  # segundos sin que le peguen para empezar a curarse
const CURA := 15.0  # por segundo
const JUNTA := 45.0  # lo que hay que juntarle a un caído con la curación alrededor
const LENTO := 1.6  # cuánto se estira el pulso cuando le dan tiempo
const MIEMBROS := ["brazo_i", "brazo_d", "pierna_i", "pierna_d"]

const ELEMENTOS := 4  # cuántos puede llevar, uno por tecla
const ZAMARREO := 13.0  # un empujón así de fuerte te saca el bastón

static var gemas: Array[int] = [Poderes.FUEGO, Poderes.HIELO, Poderes.TIEMPO, Poderes.ESPIRITU]  # mis elementos, en el orden de las teclas; -1, lugar vacío
static var baston := 1  # cuál llevo (ver Baston.LISTA); -1, ninguno

var es_mio := true  # lo maneja esta máquina
var bot := false  # …pero no yo
var aspecto := 0
var espera_vida := false  # cayó en una ronda: lo tienen que revivir
var tiempo_extra := 0.0  # segundos que le quedan de pulso lento
var _alma: Node3D
var _reloj: CPUParticles3D
var quien := 1  # qué jugador es
var nombre := ""
var mira := Vector3.ZERO  # dónde apunta en el piso
var agarra := false  # tiene apretado el clic
var sosteniendo := PackedInt32Array()  # lo que lleva con la mente
var vida := VIDA_MAX
var vida_max := VIDA_MAX
## Lo que es mío y no de un ítem, en puntos por encima o por debajo de como se nace.
var puntos := {"vida": 0, "mana": 0, "paso": 0}
const VALE := {"vida": 10.0, "mana": 1.0, "paso": 0.06}  # cada punto: de vida, de maná, de rapidez
const NACE := {"vida": 10.0, "mana": 3.0, "paso": 16.0}  # con cuántos se nace
const GANADO := {"vida": 4, "mana": 2, "paso": 4}  # los que trae puestos, para probar
const DEBIL := {"vida": -6, "mana": -2, "paso": -5}  # volviendo lo peor posible
var _calma := 0.0
var junta := 0.0  # vida que le fue juntando la curación alrededor
var _alumbra := 0.0  # le está saliendo un haz: mira para donde va
var _rumbo := Vector3.FORWARD
var _anillo: Anillo
var _chorro: Chorro
static var variantes := {}  # elemento -> la variante que elegí tocando su recuadro
var _aura: Aura
var portador := 0  # quién lleva lo que quedó de mí al altar
var prisa := 0.0  # segundos que le quedan de cada poción
var furia := 0.0
var _perdon := 0.0  # cuánto falta para que el collar vuelva a perdonar
var males := {}  # cuál de Males -> segundos que le quedan (INF, hasta que se lo saquen)
var _inmune := {}  # recién curado: no se lo contagian otra vez
var _al_lado := 0.0
var _tose := 4.0
var bebe := 0.0  # segundos que le quedan de bebé
var _corrido := Vector3.INF  # lo empujaron estando quieto: se queda donde lo dejen
var _a_salvo := 0.0  # recién vuelto: no le pegan
var _de := 0  # el último que le pegó
var _revoleado := 0.0  # lo tiraron: si se estrella, duele
var _lo_lleva := 0  # quién lo tiene agarrado con la mente
var _carga := {}  # hechizo que le dejaron encima al tirarlo
var _mira_meta := Vector3.ZERO
var _copia := Copia.new()
var _tirados := 0
var conjuro := Conjuro.new()
var destino := Vector3.ZERO
var bloqueo := 0.0  # aturdido después de una pifia
var _orbes := Node3D.new()
var _vuelta := 0.0
var _descanso := 0.0  # para tocar otra vez en la cadena de un compañero
var _mio := []  # [poder, cuándo]: lo último que toqué, y lo último que tocó el otro
var _del_otro := []
var bolas := Bolas.new()  # con las bolas, en vez de los orbes
var circulo := Circulo.new()
var _luz := OmniLight3D.new()
var _zumbido: AudioStreamPlayer
var _faltaba := INF  # para la nota que viene, en pulsos
var _tramo := 1.0  # entre la anterior y ésa


func _ready() -> void:
	armar_mago()
	roce = 22.0
	add_child(_orbes)
	add_child(bolas)
	_luz.position.y = 1.4
	_luz.omni_range = 7.0
	_luz.light_energy = 0.0
	add_child(_luz)
	add_child(circulo)
	_reloj = Efectos.estela(Poderes.TIEMPO, 0.75, 26)
	_reloj.position.y = 1.0
	_reloj.emitting = false
	add_child(_reloj)
	destino = global_position
	circulo.opaco = 1.0 if _soy_yo() else 0.45
	_equipar()
	Red.cambio.connect(_equipar)
	if not es_mio:
		return
	conjuro.nota.connect(_al_tocar)
	conjuro.cerrada.connect(_al_sumar)
	conjuro.lanzado.connect(_al_lanzar)
	conjuro.pifia.connect(_al_pifiar)
	conjuro.flojo.connect(func() -> void:
		sonar("puf", 1.2, -5.0)
		if is_instance_valid(_chorro):
			_chorro.pulso = -1.0
		circulo.romper())
	conjuro.apagado.connect(func(_sin_mana: bool) -> void:
		_vaciar_orbes()
		sonar("puf", 0.9, -9.0)
		Red.contar("apaga", [conjuro.foto()]))
	if bot:
		return
	poner_variantes()
	conjuro.no_va.connect(func(_poder: int) -> void:
		sonar("chof", 0.7, -4.0)
	)
	conjuro.pulso.connect(func(fuerte: bool) -> void:
		if Opciones.oido == Sonidos.LATIDO:
			Juego.actual.sonidos.tocar("latido", 1.0 if fuerte else 1.4, -3.0 if fuerte else -13.0))
	conjuro.seco.connect(func() -> void:
		sonar("puf", 1.5, -10.0)
		Juego.actual.hud.sin_mana())
	conjuro.apagado.connect(func(sin_mana: bool) -> void:
		if sin_mana:
			Juego.actual.hud.sin_mana())


func _equipar() -> void:
	if bot:
		equipar(0)
	elif Red.jugadores.has(quien):
		equipar(Red.jugadores[quien].baston)
		vestir_ropa(Red.jugadores[quien].ropa)
	ajustar()


## En una rama, cada elemento hace una sola cosa.
func poner_variantes() -> void:
	conjuro.elegidas = variantes if Experimentos.puesto == Experimentos.COMPLETO else {}


func poner_puntos(p: Dictionary) -> void:
	puntos = p.duplicate()
	var lleno := vida >= vida_max
	vida_max = (VIDA_MAX + VALE.vida * puntos.vida) * Males.factor(males, "vida")
	vida = vida_max if lleno else minf(vida, vida_max)
	ajustar()


## Con qué puntos vuelve alguien que fue rehecho hasta ahí (de 0 a 1).
func puntos_al_volver(cuanto: float) -> Dictionary:
	var res := puntos.duplicate()
	for p: String in res:
		match Experimentos.valor(Experimentos.REVIVIR, Experimentos.VUELVE):
			Experimentos.DEBIL:
				res[p] = roundi(DEBIL[p] * (1.0 - cuanto))
			Experimentos.GANADO:
				res[p] = roundi(maxi(0, puntos[p]) * cuanto)
	return res


## Lo trajeron en un altar. Vuelve entero, pero según cuánto lo rehicieron.
func resucitar(cuanto: float, lugar: Vector3) -> void:
	if not es_mio or not espera_vida:
		return
	var nuevos := puntos_al_volver(cuanto)
	var con: float = VIDA_MAX + VALE.vida * nuevos.vida
	Red.contar("vuelve", [conjuro.foto(), lugar, con, nuevos])
	volver(lugar, con, nuevos)


## Cuánto maná tiene y a qué ritmo van los aros, según lo que lleva y si le dieron tiempo.
func ajustar() -> void:
	if _soy_yo():
		conjuro.limite = maxi(1, Mochila.mana() + puntos.mana)
		conjuro.sin_fin = Mochila.sin_tope
		conjuro.al_toque = Mochila.al_toque
		conjuro.no_falla = Opciones.no_falla
		conjuro.vuelve = Mochila.factor("mana_rapido")
	if es_mio:
		conjuro.demorar((LENTO if tiempo_extra > 0.0 else 1.0) * Males.factor(males, "ritmo") * (Mochila.ritmo() if _soy_yo() else 1.0) * Compas.velocidad())


## Tiene el pulso más lento porque le dieron tiempo.
func con_tiempo() -> bool:
	return tiempo_extra > 0.0 if es_mio else conjuro.lento > 1.2


## El golpe le voló el bastón: queda tirado para el lado del empujón. Sin él, los aros van más rápido.
func _perder_baston(impulso: Vector3) -> void:
	var item: Dictionary = Mochila.puesto.baston
	Mochila.puesto.baston = {}
	Mochila.avisar()
	ajustar()
	var para := (impulso * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7))
	Juego.actual.pedir("tira", [item, global_position + Vector3.UP * 1.3, global_position + para * randf_range(4.0, 6.0)])
	sonar("golpe", 1.5, -4.0)


func _soy_yo() -> bool:
	return es_mio and not bot


## Lo de un amigo se oye más bajo, para no taparte el ritmo.
func sonar(cual: String, tono: float, volumen: float) -> void:
	Juego.actual.sonidos.tocar(cual, tono, volumen if _soy_yo() else volumen - 9.0)


func sacudir(cuanto: float) -> void:
	Juego.actual.efectos.sacudir(cuanto if _soy_yo() else cuanto * 0.3)


## Quiso hacer algo que no se puede. Sin carteles: lo que pasa se ve y se oye.
func negar() -> void:
	if _soy_yo():
		Juego.actual.sonidos.tocar("puf", 1.3, -8.0)


## Lo que le hace una poción, tomada o de un frasco que se rompió cerca.
func pocima(tipo: String, cuanto: float) -> void:
	match tipo:
		"curar":
			curar(cuanto)
		"prisa":
			prisa = maxf(prisa, cuanto)
		"fuerza":
			furia = maxf(furia, cuanto)
		"calma":
			dar_tiempo(cuanto)
		"mana":
			conjuro.cargar(cuanto)


## Le saca el corcho y la revolea: cae donde apunta el cursor, hasta donde le da el brazo.
func tirar_frasco(g: Dictionary, donde: Vector3) -> void:
	if muerto or g.is_empty():
		return
	var item: Dictionary = g.item
	Mochila.gastar_uno(g)
	pose = 1.3
	Juego.actual.pedir("frasco", [item.t, item.q, mano_alta(), hasta_donde(donde)])


func mano_alta() -> Vector3:
	return global_position + Vector3.UP * (1.9 + altura)


func hasta_donde(donde: Vector3) -> Vector3:
	var aca := global_position * Vector3(1, 0, 1)
	return aca + ((donde - aca) * Vector3(1, 0, 1)).limit_length(Frasco.ALCANCE)


## Se toma una poción; la bomba, siempre se tira. `g` es su lugar en la mochila.
func tomar(g: Dictionary) -> void:
	if muerto or g.is_empty():
		return
	var item: Dictionary = g.item
	var cuanto: int = Items.de(item).valores[item.q - 1]
	match item.t:
		"curar", "prisa", "fuerza", "calma", "mana":
			pocima(item.t, cuanto)
		"bomba":
			tirar_frasco(g, Juego.actual.cursor())
			return
		"revivir":
			var caido: Mago = null
			for m: Mago in Juego.actual.magos.values():
				if m.espera_vida and m.global_position.distance_to(global_position) < 3.5:
					caido = m
			if caido == null:
				negar()
				return
			if caido.nivel == Muertes.DESINTEGRADO or Experimentos.puesto == Experimentos.REVIVIR:
				negar()
				return
			Juego.actual.pedir("revive", [caido.quien, cuanto])
	var tipo: String = item.t
	Mochila.gastar_uno(g)
	Red.contar("toma_pocion", [conjuro.foto(), tipo])
	_se_tomo(tipo)


func _se_tomo(tipo: String) -> void:
	sonar("portal", 1.8, -6.0)
	Juego.actual.efectos.chispas(global_position + Vector3.UP * 1.2, Items.TIPOS[tipo].color, 18, 4.0, 0.1, Vector3.UP)


func empujar(impulso: Vector3) -> void:
	if _soy_yo():
		impulso *= Mochila.factor("empuje")
	if es_mio:
		if Vector2(destino.x - global_position.x, destino.z - global_position.z).length() < 0.3:
			_corrido = destino
		super(impulso)


# --- Que le peguen -----------------------------------------------------------

## Llega en todas las máquinas; lo aplica la del golpeado.
func recibir(dano: float, impulso: Vector3, de: int, quema: float, con: int, fuerza: float, descarga: float, ciega := 0.0, clava := 0.0) -> void:
	if muerto or _a_salvo > 0.0:
		return
	tirador = de
	if dano >= 3.0:
		Juego.actual.hud.numero(global_position + Vector3.UP * (2.0 + altura), roundi(dano))
		Juego.actual.efectos.sangrar(global_position + Vector3.UP * (1.0 + altura), impulso, 2 + int(dano / 15.0))
	if not es_mio:
		return
	_de = de
	dano *= Males.factor(males, "dano")
	if _soy_yo():
		dano *= Mochila.factor("defensa")
		if Mochila.tiene("ignifuga"):
			quema = 0.0
	fuego = maxf(fuego, quema)
	electrocutar(descarga)
	ciego = maxf(ciego, ciega)
	if impulso.length() > 4.0:
		_revoleado = 2.0
	empujar(impulso)
	if _soy_yo() and not Mochila.puesto.baston.is_empty() and impulso.length() * Mochila.factor("empuje") >= ZAMARREO:
		_perder_baston(impulso)
	raiz = maxf(raiz, clava)
	if dano > 0.0:
		_calma = 0.0
		if _soy_yo():
			Juego.actual.hud.fogonazo(Color(0.8, 0.05, 0.05), 0.1 + dano * 0.006)
		sacudir(0.15 + dano * 0.008)
		sonar("golpe", 0.8, -4.0)
	# Un golpe que voltea, o uno fuerte, corta lo que estabas cargando.
	if conjuro.activo() and (caido > 0.0 or dano >= 18.0 or electrico > 0.0):
		conjuro.cortar()
		_al_cortar()
	_perder_vida(dano, impulso, con, fuerza)


func _perder_vida(dano: float, impulso: Vector3, con: int, fuerza: float) -> void:
	vida -= dano
	if vida <= 0.0 and males.has(Males.VELA):  # se apaga la vela, y no él
		sacar_mal(Males.VELA)
		vida = vida_max * 0.35
		_a_salvo = 1.5
		Juego.actual.efectos.humo(global_position + Vector3.UP * 2.4, 14, 0.7, Color(0.8, 0.8, 0.8))
		sonar("perfecto", 0.5, 0.0)
		return
	if vida <= 0.0:
		_morir(impulso * 0.6, Poderes.HIELO if congelado > 0.0 else con, fuerza)
	elif fuerza >= Muertes.PARTE and dano >= 12.0:  # uno fuerte de verdad se lleva un miembro
		var quedan := MIEMBROS.filter(tiene)
		if not quedan.is_empty():
			var cual: String = quedan.pick_random()
			var v := impulso * 0.7 + Vector3.UP * 4.0
			Red.contar("pierde", [conjuro.foto(), cual, v])
			arrancar(cual, v)


func _al_cortar() -> void:
	if es_mio:
		Red.contar("corta", [conjuro.foto()])
	_vaciar_orbes()
	circulo.romper()
	sonar("puf", 0.9, -4.0)


func _morir(impulso: Vector3, con := -1, fuerza := 1.0) -> void:
	conjuro.cortar()
	var cuanto := Muertes.nivel(fuerza, peso)
	Red.contar("muere", [conjuro.foto(), impulso, con, cuanto, _de])
	_caer(impulso, con, cuanto, _de)
	if espera_vida:
		_dejar_cosas()
		return
	await get_tree().create_timer(3.0).timeout
	if muerto and not espera_vida:
		var lugar := Juego.actual.lugar_libre(self)
		Red.contar("vuelve", [conjuro.foto(), lugar, vida_max])
		volver(lugar, vida_max)


## Lo que llevaba queda con el cuerpo, para el que lo quiera.
func _dejar_cosas() -> void:
	Juego.actual.pedir("mi_cuerpo", [Mochila.entregar()])


## Vuelve donde cayó, con lo que le dieron.
func revivir(con: float, en: Variant = null) -> void:
	if not es_mio or not espera_vida:
		return
	var lugar: Vector3 = en if en != null else global_position * Vector3(1, 0, 1) + Vector3.UP * 0.1
	con = clampf(con, 10.0, vida_max)
	Red.contar("vuelve", [conjuro.foto(), lugar, con])
	volver(lugar, con)


## Le llega una cura. Con cada cuarto le vuelve a crecer algo.
func curar(cuanto: float) -> void:
	if not es_mio or muerto:
		return
	fuego = 0.0
	vida = minf(vida_max, vida + cuanto)
	var faltan := MIEMBROS.filter(func(p: String) -> bool: return not tiene(p))
	while faltan.size() > 4 - ceili(vida / 25.0):
		var cual: String = faltan.pop_back()
		Red.contar("crece", [conjuro.foto(), cual])
		crecer(cual)


## Un aliado le da tiempo: cada pulso dura más.
func dar_tiempo(segundos: float) -> void:
	if es_mio and not muerto:
		tiempo_extra = maxf(tiempo_extra, segundos)
		ajustar()


func _caer(impulso: Vector3, con: int, cuanto: int, de: int) -> void:
	_vaciar_orbes()
	for k: int in males.keys():  # las maldiciones siguen ahí cuando vuelve
		if Males.LISTA[k].clase != Males.MALDICION:
			males.erase(k)
	_mostrar_males()
	bebe = 0.0
	talla = 1.0
	portador = 0
	junta = 0.0
	morir_como(impulso, con, cuanto)
	tiempo_extra = 0.0
	ajustar()
	espera_vida = Juego.actual.oleadas.activa
	if Experimentos.puesto == Experimentos.REVIVIR:  # solo, a mí no hay quién me traiga
		espera_vida = Red.activa or bot
	if espera_vida:
		_alma = Efectos.alma()
		Juego.actual.add_child(_alma)
		_alma.global_position = global_position * Vector3(1, 0, 1)
	_lo_lleva = 0
	sosteniendo = PackedInt32Array()
	sacudir(0.5)
	Juego.actual.sonidos.tocar("golpe", 0.5, -2.0)
	Juego.actual.anotar_baja(de, quien)


func volver(lugar: Vector3, con := VIDA_MAX, nuevos := puntos) -> void:
	var caido_ := espera_vida
	espera_vida = false
	portador = 0
	if _alma != null:
		_alma.queue_free()
		_alma = null
	global_position = lugar
	_copia = Copia.new()
	rearmar()
	poner_puntos(nuevos)
	if caido_:
		Juego.actual.devolver_cuerpo(self, 1.0)
	conjuro.cargar(conjuro.limite)
	vida = con
	destino = lugar
	bloqueo = 0.0
	Juego.actual.efectos.brote(Poderes.TELEQUINESIS, lugar + Vector3.UP, 24, 5.0, 0.6, 0.6)


func rearmar() -> void:
	super()
	vida = vida_max
	fuego = 0.0
	_carga = {}
	_revoleado = 0.0
	_a_salvo = 1.5


## Lo agarraron o lo soltaron con telequinesis.
func llevado_por(otro: int) -> void:
	_lo_lleva = otro
	sostenido = otro != 0


func soltado(v: Vector3, de: int, carga: Dictionary) -> void:
	llevado_por(0)
	if not es_mio or muerto:
		return
	empuje = v
	_de = de
	_revoleado = 3.0
	_carga = carga


func _sufrir(delta: float) -> void:
	if tiempo_extra > 0.0:
		tiempo_extra -= delta
		if tiempo_extra <= 0.0:
			ajustar()
	prisa = maxf(0.0, prisa - delta)
	furia = maxf(0.0, furia - delta)
	_perdon -= delta
	_revoleado -= delta
	_calma += delta
	_penar(delta)
	var musgo := Mochila.factor("regenera") if _soy_yo() else 1.0
	_templar(delta)
	if fuego > 0.0:
		fuego -= delta
		_calma = 0.0
		_perder_vida(4.0 * delta, Vector3.UP * 2.0, Poderes.FUEGO, 1.0)
	elif _calma > CALMA and vida < vida_max and (musgo > 1.0 or not Juego.actual.oleadas.activa or Juego.actual.oleadas.calma > 0.0):
		# Se cura, y con cada cuarto le vuelve a crecer algo.
		var antes := vida
		vida = minf(vida_max, vida + CURA * musgo * (0.3 if Juego.actual.oleadas.activa and Juego.actual.oleadas.calma <= 0.0 else 1.0) * delta)
		if ceilf(vida / 25.0) > ceilf(antes / 25.0) or vida == vida_max:
			for cual: String in MIEMBROS:
				if not tiene(cual):
					Red.contar("crece", [conjuro.foto(), cual])
					crecer(cual)
					if vida < vida_max:
						break


# --- Enfermedades, maldiciones y bendiciones ----------------------------------

func poner_mal(cual: int, segundos := INF) -> void:
	if not es_mio or muerto:
		return
	var nuevo := not males.has(cual)
	males[cual] = maxf(males.get(cual, 0.0), segundos)
	if nuevo:
		Juego.actual.efectos.onda(global_position + Vector3.UP * 0.1, Males.COLORES[Males.LISTA[cual].clase], 1.6, 0.4, 0.3)
		sonar("perfecto" if Males.LISTA[cual].clase == Males.BENDICION else "puf", 0.7, -5.0)
		_cambiaron_males()


func sacar_mal(cual: int) -> void:
	if es_mio and males.erase(cual):
		_inmune[cual] = 20.0
		_cambiaron_males()


func alternar_mal(cual: int) -> void:
	if males.has(cual):
		sacar_mal(cual)
	else:
		poner_mal(cual)


## Todo lo malo; con `tambien_lo_bueno`, todo.
func limpiar_males(tambien_lo_bueno := false) -> void:
	for k: int in males.keys():
		if tambien_lo_bueno or Males.LISTA[k].clase != Males.BENDICION:
			sacar_mal(k)


func _cambiaron_males() -> void:
	Red.contar("males", [conjuro.foto(), males.keys()])
	_mostrar_males()
	poner_puntos(puntos)


func _mostrar_males() -> void:
	Males.marcar(self, males.keys())


func _penar(delta: float) -> void:
	for k: int in _inmune.keys():
		_inmune[k] -= delta
		if _inmune[k] <= 0.0:
			_inmune.erase(k)
	for k: int in males.keys():
		males[k] -= delta
		if males[k] <= 0.0:
			sacar_mal(k)
	if males.has(Males.PESTE) and vida > vida_max * 0.5:
		vida -= 2.0 * delta
		_calma = 0.0
	_tose -= delta
	if males.has(Males.TOS) and _tose <= 0.0:
		_tose = randf_range(3.5, 6.0)
		Males.toser(self)
		destino = global_position
		bloqueo = maxf(bloqueo, 0.35)
	# Al lado de un enfermo, al rato lo tengo yo.
	var pega := -1
	for m: Mago in Juego.actual.magos.values():
		if m != self and not m.muerto and m.global_position.distance_to(global_position) < Males.CERCA:
			for k: int in m.males:
				if Males.LISTA[k].clase == Males.ENFERMEDAD and not males.has(k) and not _inmune.has(k):
					pega = k
	_al_lado = _al_lado + delta if pega != -1 else 0.0
	if _al_lado > Males.TARDA:
		_al_lado = 0.0
		poner_mal(pega, Males.DURA)


func crecer(cual: String) -> void:
	reponer(cual)
	Juego.actual.efectos.brote(Poderes.TELEQUINESIS, partes[cual].global_position, 10, 2.0, 0.4, 0.4)


## Chocó contra algo después de que lo tiraran.
func _estrellarse(perdida: float) -> void:
	_revoleado = 0.0
	sonar("golpe", 0.8, -5.0)
	if not _carga.is_empty():
		var c := _carga
		_carga = {}
		Red.contar("estalla", [conjuro.foto(), global_position + Vector3.UP * 0.4, c])
		Juego.actual.hechizos.estallar(global_position + Vector3.UP * 0.4, c)
	_calma = 0.0
	Juego.actual.hud.numero(global_position + Vector3.UP * 2.0, roundi(perdida))
	_perder_vida(perdida, -empuje * 0.2, Poderes.VIENTO, perdida / 8.0)


# --- Para las otras máquinas -------------------------------------------------

func estado() -> Array:
	var como := int(caido > 0.0) + 2 * int(volando) + 4 * int(agarra) + 8 * int(sostenido) + 32 * int(congelado > 0.0) + 64 * int(electrico > 0.0) + 128 * int(cargado > 0.0) + 256 * int(_tambaleo > 0.3) + 512 * int(ciego > 0.0) + 1024 * int(raiz > 0.0)
	return [global_position, rotation.y, andar, mira, como, conjuro.foto(), vida, fuego, frio]


func recibir_estado(d: Array) -> void:
	_copia.poner(d[0], Quaternion(Vector3.UP, d[1]))
	andar = d[2]
	_mira_meta = d[3]
	caido = 0.3 if d[4] & 1 else 0.0
	volando = d[4] & 2 != 0
	agarra = d[4] & 4 != 0
	sostenido = d[4] & 8 != 0
	if muerto:  # el estado viejo llega después de la noticia; el cuerpo queda donde dice su dueño
		if portador == 0:
			global_position = global_position.lerp(d[0], 0.12)
		return
	congelado = 1.0 if d[4] & 32 else 0.0
	electrico = 1.0 if d[4] & 64 else 0.0
	cargado = 1.0 if d[4] & 128 else 0.0
	ciego = 1.0 if d[4] & 512 else 0.0
	raiz = 1.0 if d[4] & 1024 else 0.0
	if d[4] & 256:
		_tambaleo = maxf(_tambaleo, 0.7)
	vida = d[6]
	fuego = d[7]
	frio = d[8]
	conjuro.copiar(d[5])


## Lo que le pasó al mago de un amigo, con cómo tenía el conjuro en ese momento.
func suceso(que: String, d: Array) -> void:
	conjuro.copiar(d[0])
	match que:
		"nota":
			_al_tocar(d[1], d[2], d[3])
		"aporta":  # tocó en la cadena de otro: lo suma el dueño
			var suya: Mago = Juego.actual.magos.get(d[1])
			if suya != null and suya != self:
				Juego.actual.efectos.trazo(mano(), suya.mano(), Poderes.COLORES[d[2]], 0.12)
				if suya.es_mio:
					suya.aportar(d[2], d[3])
		"cerrada":
			_al_sumar(d[1], d[2])
		"pifia":
			_al_pifiar(Array(d[1]), "")
		"apaga":
			_vaciar_orbes()
		"corta":
			_al_cortar()
		"pierde":
			arrancar(d[1], d[2])
		"crece":
			crecer(d[1])
		"males":
			males.clear()
			for k: int in d[1]:
				males[k] = INF
			_mostrar_males()
		"muere":
			_caer(d[1], d[2], d[3], d[4])
		"vuelve":
			volver(d[1], d[2], d[3] if d.size() > 3 else puntos)
		"pide":  # sólo lo atiende el que manda
			if Red.manda():
				Juego.actual.atender(quien, d[1], d[2])
		"toma_pocion":
			_se_tomo(d[1])
		"rondas":  # el que manda las empieza o las corta
			if Red.manda():
				Juego.actual.oleadas.alternar()
		"estalla":  # sólo hace algo en la máquina que manda
			Juego.actual.hechizos.estallar(d[1], d[2])
		"lanza":
			agarra = true
			mira = d[5]
			_mira_meta = mira
			_tirar(Array(d[1]), d[2], d[3], d[4], d[5], d[6], d[7])


func _seguir_copia(delta: float) -> void:
	_mostrar_frio()
	marcha = -1.0 if andar.dot(-global_basis.z) < -0.1 else 1.0
	mira = mira.lerp(_mira_meta, minf(1.0, 25.0 * delta))
	if not _copia.vacia():
		var antes := global_position
		global_transform = _copia.leer()
		velocity = velocity.lerp((global_position - antes) / delta, 0.3)
	_animar(delta)
	_gotear(delta)


# --- Conjurar ----------------------------------------------------------------

func mano() -> Vector3:
	return global_position + Vector3.UP * (1.25 + altura) - global_basis.z * 0.7


func apretar_poder(poder: int) -> void:
	if muerto or bloqueo > 0.0 or congelado > 0.0 or electrico > 0.0:
		return
	if _soy_yo() and Juego.actual.pergaminos.has(quien):  # las manos están ocupadas
		negar()
		return
	if _soy_yo() and Juego.actual.olla != null and Juego.actual.olla.tecla(poder):
		return
	if _soy_yo() and males.has(Males.SILENCIO) and poder == Mago.gemas[0]:
		negar()
		return
	if _soy_yo():
		for ruina in Juego.actual.ruinas:
			if ruina.tocar(self, poder):
				return
		var otro := a_quien_ayudo()
		if otro != null and not Poderes.es_ayuda(poder):
			ofrecer(otro, poder)
			return
	if not es_mi_turno():
		negar()
		return
	conjuro.presionar(poder)


# --- Entre dos (la rama Dúo) ---------------------------------------------------
# La cadena es del que la empezó: suyo el pulso y suyo el tiro. El otro, cerca, le suma eslabones.
# Cada toque lo juzga la máquina del que tocó, con lo que ve; la del dueño lo suma.

const CERCA := 5.0

func _entre_dos() -> int:
	return Experimentos.valor(Experimentos.DUO, Experimentos.ENTRE_DOS) if Experimentos.puesto == Experimentos.DUO else Experimentos.SOLO_AYUDAS


## El que está casteando al lado mío, si puedo meterme.
func a_quien_ayudo() -> Mago:
	if _entre_dos() == Experimentos.SOLO_AYUDAS or conjuro.activo() or muerto:
		return null
	for m: Mago in Juego.actual.magos.values():
		if m != self and not m.muerto and m.conjuro.activo() and m.global_position.distance_to(global_position) < CERCA:
			if m.conjuro.cadena.is_empty() or not Poderes.es_ayuda(m.conjuro.cadena[0]):
				return m
	return null


func _hay_quien_ayude() -> bool:
	return Juego.actual.magos.values().any(func(m: Mago) -> bool: return m.a_quien_ayudo() == self)


## Por turnos: el que empieza va en los impares. Si no hay nadie cerca, son todos míos.
func es_mi_turno() -> bool:
	return _entre_dos() != Experimentos.POR_TURNOS or conjuro.cadena.size() % 2 == 0 or not _hay_quien_ayude()


func le_toca_al_que_ayuda() -> bool:
	return _entre_dos() != Experimentos.POR_TURNOS or conjuro.cadena.size() % 2 == 1


## Toco en la cadena del otro. `siempre`: -1, se juzga; si no, la calidad ya está decidida.
func ofrecer(otro: Mago, poder: int, siempre := -1) -> void:
	var c := otro.conjuro
	if c.figura != -1 or not otro.le_toca_al_que_ayuda() or _descanso > 0.0:
		return
	if conjuro.completo():
		conjuro.seco.emit()
		return
	var va := c.tiempo / c.periodo()
	var calidad := c._calificar(va - roundf(va), Conjuro.MARGEN_BIEN)
	if _entre_dos() == Experimentos.POR_TURNOS and va < 0.5:
		calidad = Conjuro.MAL
	if _soy_yo() and Opciones.no_falla:
		calidad = maxi(calidad, Conjuro.BIEN)
	if siempre != -1:
		calidad = siempre
	_descanso = c.periodo() * 0.5  # uno por pulso
	if calidad != Conjuro.MAL:
		conjuro._gastar()
		if calidad == Conjuro.PERFECTO:
			conjuro.cargar(0.5)
		pose = 1.1
		Juego.actual.efectos.trazo(mano(), otro.mano(), Poderes.COLORES[poder], 0.12)
	if otro.es_mio:
		otro.aportar(poder, calidad)
	else:
		Red.contar("aporta", [conjuro.foto(), otro.quien, poder, calidad])


## Me llega lo que tocó el otro.
func aportar(poder: int, calidad: int) -> void:
	if not conjuro.activo() or conjuro.figura != -1 or conjuro.rayo > 0.0:
		return
	if calidad == Conjuro.MAL:
		if Experimentos.valor(Experimentos.DUO, Experimentos.SI_ERRA) == 1 and not Opciones.no_falla:
			conjuro._fallar("Erró tu compañero")
		else:
			sonar("puf", 1.2, -5.0)
			circulo.romper()
		return
	if _entre_dos() == Experimentos.JUNTOS:
		_del_otro = [poder, Time.get_ticks_msec()]
		_emparejar()
		return
	var n := mini(conjuro.cadena.size(), 8)
	conjuro.sumar_ajeno(poder, calidad)
	sonar("nota", [1.0, 1.2, 1.335, 1.5, 1.8, 2.0, 2.4, 2.67, 3.0][n], -4.0)
	circulo.golpear(Poderes.COLORES[poder], true)
	tenir(Poderes.COLORES[poder])


## Juntos: si los dos tocaron lo mismo casi a la vez, ese eslabón vale más.
func _emparejar() -> void:
	if _mio.is_empty() or _del_otro.is_empty() or _mio[0] != _del_otro[0] or conjuro.cadena.is_empty():
		return
	if absf(_mio[1] - _del_otro[1]) > 1000.0 * conjuro.periodo() * 0.4:
		return
	_mio = []
	_del_otro = []
	conjuro.reforzar()
	sonar("perfecto", 0.8, -2.0)
	circulo.golpear(Color.WHITE, true)
	Juego.actual.efectos.onda(global_position * Vector3(1, 0, 1) + Vector3.UP * 0.05, Color(1, 0.95, 0.7), 2.4, 0.35, 0.4)


func soltar_poder(poder: int) -> void:
	if _soy_yo():
		for ruina in Juego.actual.ruinas:
			if ruina.soltar(self, poder):
				return
	if not muerto:
		conjuro.soltar(poder)


func apretar_lanzar() -> void:
	if not muerto and bloqueo <= 0.0 and congelado <= 0.0 and electrico <= 0.0:
		conjuro.lanzar()


func _apuntar() -> void:
	mira = Juego.actual.cursor()
	agarra = Juego.actual.agarre_apretado()


func _process(delta: float) -> void:
	_reloj.emitting = con_tiempo() and not muerto
	if _alma != null:
		_alma.global_position = global_position * Vector3(1, 0, 1)
	bloqueo -= delta
	if es_mio:
		conjuro.avanzar(delta)
		_apuntar()
	else:
		conjuro.seguir(delta)
	_descanso -= delta
	if _soy_yo() and Experimentos.puesto == Experimentos.DUO:  # se ve fuerte el aro que te toca seguir
		circulo.opaco = 1.0 if es_mi_turno() else 0.3
		var ayudo := a_quien_ayudo()
		for m: Mago in Juego.actual.magos.values():
			if m != self:
				m.circulo.opaco = 0.45 if m != ayudo else 1.0 if m.le_toca_al_que_ayuda() else 0.3
	circulo.actualizar(conjuro, global_position, delta)
	circulo.visible = circulo.visible and not (_soy_yo() and Compas.tapa())
	_marcar(delta)
	_sostener(delta)
	# Los poderes cargados giran alrededor, cada vez más rápido y más inestables.
	var n := conjuro.cadena.size()
	var espera := conjuro.tiempo / conjuro.periodo() if conjuro.figura == -1 and conjuro.rayo <= 0.0 else 0.0
	if _soy_yo():
		Juego.actual.sonidos.cargar(n + (0.5 if conjuro.figura != -1 else 0.0), delta)
	# Lo que se mantiene zumba y junta luz.
	var mantiene := conjuro.mantenido()
	if mantiene < 0.0 and _zumbido != null:
		_zumbido.stop()
		_zumbido = null
	elif mantiene >= 0.0 and _zumbido == null and _soy_yo():
		_zumbido = Juego.actual.sonidos.tocar("zumbido", 0.85 if conjuro.figura == Poderes.TELEQUINESIS else 1.1, -7.0)
	_llevar_orbes(n, espera, delta)
	_luz.position.y = 1.4 + altura
	_luz.light_energy = move_toward(_luz.light_energy, n * 0.7 + maxf(0.0, mantiene) * 4.0, delta * 12.0)
	pose = move_toward(pose, 1.5 if mantiene >= 0.0 else (0.75 * (1.0 - clampf(altura * 3.0, 0.0, 1.0)) if conjuro.activo() else 0.0), delta * 5.0)


## Lo cargado, un núcleo por eslabón. Con `espera` de más, tiemblan.
func _llevar_orbes(n: int, espera: float, delta: float) -> void:
	_orbes.visible = not Experimentos.de_bolas()
	_vuelta += delta * (2.0 + mini(n, 8) * 1.3)
	_orbes.rotation.y = _vuelta if Opciones.carga == GIRAN else 0.0
	var i := 0
	var anterior := global_position + Vector3.UP * 0.5 + global_basis.z * 0.45
	for o: Node3D in _orbes.get_children():
		if o.is_queued_for_deletion():
			continue
		var a := TAU * i / maxi(1, n)
		var tiembla := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 0.12 * maxf(0.0, espera - 1.0)
		var lugar := Vector3(cos(a) * 0.95, 1.15 + altura + sin(_vuelta * 2.0 + i) * 0.12, sin(a) * 0.95)
		var talla_ := 1.0
		# Los que se juntan en un punto se revuelven entre ellos.
		var junto := Vector3(cos(a + _vuelta), sin(a * 2.0 + _vuelta * 1.3), sin(a + _vuelta)) * 0.09 * sqrt(maxf(0.0, n - 1.0))
		match Opciones.carga:
			ABANICO:
				var abre := (i - (n - 1) / 2.0) * minf(0.42, 2.8 / n)
				lugar = Vector3(sin(abre) * 0.95, 1.5 + altura + cos(abre) * 0.75, 0.4)
			EN_BASTON:
				lugar = _orbes.to_local(_baston.global_position + _baston.global_basis.y * 0.85 if _baston.get_child_count() > 0 else mano()) + junto
				talla_ = 0.7 + 0.06 * n
			UNA_SOLA:
				lugar = Vector3(0, 1.1 + altura, -0.8) + junto
				talla_ = 0.8 + 0.14 * n
			MANOS:
				lugar = _orbes.to_local(_codos[i % 2].to_global(Vector3(0, -0.38, -0.03))) + junto * 0.7
				talla_ = 0.7 + 0.08 * n
			COLA:  # cada una sigue a la de adelante, por donde fue pasando
				var tira := o.global_position - anterior
				tira.y *= 0.3
				o.global_position = anterior + (tira.normalized() if tira.length() > 0.05 else global_basis.z) * 0.42 + tiembla * 0.5
				o.global_position.y = lerpf(o.global_position.y, 0.5 + sin(_vuelta + i) * 0.06, minf(1.0, 8.0 * delta))
				anterior = o.global_position
			BRASAS:  # sólo la materia, que le sale del cuerpo
				lugar = Vector3(cos(a + _vuelta * 0.3) * 0.45, 0.6 + altura + 0.35 * (i % 3), sin(a + _vuelta * 0.3) * 0.45)
				talla_ = 1.5
		o.visible = Opciones.carga != SIN_NADA
		# Juntas, un solo brillo: sumados queman a blanco y no se ve qué hay.
		(o.get_child(0) as Node3D).visible = Opciones.carga != BRASAS and (i == n - 1 or Opciones.carga not in [EN_BASTON, UNA_SOLA])
		o.scale = o.scale.lerp(Vector3.ONE * talla_, minf(1.0, 8.0 * delta))
		if Opciones.carga != COLA:
			o.position = o.position.lerp(lugar + tiembla, minf(1.0, (24.0 if Opciones.carga in [EN_BASTON, MANOS] else 14.0) * delta))
		i += 1


## Cuánto se acercó la nota que viene desde la anterior: lo siguen los gestos y el oído.
func _marcar(delta: float) -> void:
	var viene := conjuro.la_que_viene()
	var falta: float = viene[0]
	if falta == INF:
		_tramo = 1.0
	elif falta > _faltaba + 0.05 or _faltaba == INF:  # empezó otra
		_tramo = clampf(falta, 0.25, 1.0)
		lado = -lado
	if Opciones.gesto == BASTON and _faltaba > 0.0 and _faltaba < 0.5 and falta <= 0.0 and altura < 0.3:
		var pie := _baston.global_position * Vector3(1, 0, 1) + Vector3.UP * 0.1
		Juego.actual.efectos.chispas(pie, Color(1, 0.9, 0.7), 8, 3.0, 0.12, Vector3.UP)
		Juego.actual.efectos.humo(pie, 4, 0.25, Color(0.5, 0.46, 0.42))
	_faltaba = falta
	gesto_va = 0.0 if falta == INF else clampf(1.0 - falta / _tramo, 0.0, 1.0)
	gesto_vale = move_toward(gesto_vale, 1.0 if conjuro.activo() and falta < INF and bloqueo <= 0.0 else 0.0, delta * 7.0)
	if _soy_yo():
		Juego.actual.sonidos.avisar(viene, gesto_va)


## Lo que se prende manteniendo vive mientras viva la cadena.
func _sostener(delta: float) -> void:
	if es_mio and conjuro.rayo > 0.0:
		conjuro.aumento = (1.5 if furia > 0.0 else 1.0) * (Mochila.potencia(conjuro.cadena[0]) if _soy_yo() else 1.0) * (0.5 if bebe > 0.0 else 1.0)
		if caido > 0.0 or electrico > 0.0 or congelado > 0.0:
			conjuro.cortar()
			conjuro.apagado.emit(false)
	var prendido := conjuro.rayo > 0.0 and not conjuro.cadena.is_empty() and not muerto
	var zona := prendido and Poderes.es_zona(conjuro.modo)
	if prendido and not zona:
		if not is_instance_valid(_chorro) or _chorro.is_queued_for_deletion() or not _chorro.es_de(conjuro.cadena):
			var antes: Variant = null
			var f := 1.0
			if is_instance_valid(_chorro):
				antes = _chorro.dir
				f = _chorro.fuerza
				_chorro.queue_free()
			_chorro = Chorro.new()
			Juego.actual.add_child(_chorro)
			_chorro.fuerza = f
			_chorro.prender(self, conjuro.cadena, antes)
	elif is_instance_valid(_chorro):
		_chorro.queue_free()
		_chorro = null
	var cual: int = conjuro.cadena[0] if conjuro.modo == Poderes.MANTENIDO and not conjuro.cadena.is_empty() and not muerto else -1
	if zona:
		if _anillo == null:
			_anillo = Anillo.new()
			_anillo.mago = self
			add_child(_anillo)
		_anillo.seguir(conjuro.cadena, conjuro.rayo)
	elif _anillo != null:
		_anillo.queue_free()
		_anillo = null
	if cual == Poderes.VIDA:
		if _aura == null:
			_aura = Aura.new()
			add_child(_aura)
		_aura.seguir(global_position, delta)
	elif _aura != null:
		_aura.queue_free()
		_aura = null


## Le sale un haz: gira con él, no con el mouse.
func alumbrar(dir: Vector3) -> void:
	_alumbra = 0.1
	_rumbo = dir
	pose = maxf(pose, 1.3)


func _physics_process(delta: float) -> void:
	_a_salvo -= delta
	_mostrar_estados(delta)
	if bebe > 0.0:
		bebe -= delta
		if bebe <= 0.0:
			_de_tamano(1.0)
	if muerto and magos_portador() != null:  # lo que quedó va encima del que lo lleva
		global_position = magos_portador().global_position
	if not muerto:
		# Sostener algo con la mente también lo despega un poco.
		cadenas = maxi(conjuro.cadena.size(), 0 if sosteniendo.is_empty() else 2)
		if Opciones.etapas != Ascenso.COMPLETO:  # las formas calladas no lo suben más
			cadenas = mini(cadenas, 3)
		if es_mio:
			_sufrir(delta)
			if not muerto:
				_moverse(delta)
		else:
			_seguir_copia(delta)
	flamear(delta)
	ascenso.actualizar(self, _color, delta)


func magos_portador() -> Mago:
	return Juego.actual.magos.get(portador) if portador != 0 else null


## La pifia del tiempo: un rato de bebé, rápido y con la magia a la mitad.
func volverse_bebe(segundos: float) -> void:
	bebe = segundos
	_de_tamano(0.5)


func _de_tamano(cuanto: float) -> void:
	talla = cuanto
	partes["cabeza"].scale = Vector3.ONE * (1.0 if cuanto == 1.0 else 1.6)
	create_tween().tween_property(modelo, "scale", Vector3.ONE * cuanto, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Juego.actual.efectos.brote(Poderes.TIEMPO, global_position + Vector3.UP, 40, 5.0, 0.7, 0.8)


func _moverse(delta: float) -> void:
	if _corrido != Vector3.INF:
		if destino == _corrido and Vector2(empuje.x, empuje.z).length() > 0.5:
			destino = global_position
			_corrido = destino
		else:
			_corrido = Vector3.INF
	var falta := destino - global_position
	falta.y = 0.0
	andar = Vector3.ZERO
	_alumbra -= delta
	if falta.length() > 0.15 and bloqueo <= 0.0:
		# Una cadena grande pesa.
		var rapidez: float = RAPIDEZ * (1.0 + VALE.paso * puntos.paso) * maxf(0.5, 1.0 - 0.09 * conjuro.cadena.size())
		if bebe > 0.0:
			rapidez *= 1.35
		if prisa > 0.0:
			rapidez *= 1.5
		if _soy_yo():
			rapidez *= Mochila.factor("rapidez")
		if _alumbra > 0.0:
			rapidez *= 0.5
		rapidez *= Males.factor(males, "paso")
		rapidez *= [0.4, 0.7, 1.0][int(tiene("pierna_i")) + int(tiene("pierna_d"))]
		andar = falta.normalized() * minf(rapidez, falta.length() / delta)
	if caido <= 0.0 and electrico <= 0.0 and congelado <= 0.0:  # siempre de frente al mouse
		mirar(_rumbo if _alumbra > 0.0 else mira - global_position, minf(1.0, 16.0 * delta))
	marcha = -1.0 if andar.dot(-global_basis.z) < -0.1 else 1.0
	var otro: Mago = Juego.actual.magos.get(_lo_lleva)
	if sostenido and otro != null:
		# Lo lleva el cursor del otro.
		var giro := Time.get_ticks_msec() * 0.0015
		var meta := otro.mira + Vector3(cos(giro) * 0.3, 1.0, sin(giro) * 0.3)
		empuje = ((meta - global_position) * 10.0).limit_length(32.0)
		destino = global_position
	var perdida := mover(delta)
	if perdida > 9.0 and _revoleado > 0.0 and not sostenido:
		_estrellarse(perdida)
		if muerto:
			return
	if volando:
		destino = global_position
	# Lejos del borde, para que el muro no tape el círculo.
	var l := Juego.LADO / 2.0 - 2.6
	global_position = Vector3(clampf(global_position.x, -l, l), global_position.y, clampf(global_position.z, -l, l))
	if caido > 0.0 or electrico > 0.0:
		destino = global_position


## Cada tecla acertada: nota, golpe de luz y un soplo de ese poder.
func _al_tocar(poder: int, calidad: int, indice: int) -> void:
	if es_mio:
		Red.contar("nota", [conjuro.foto(), poder, calidad, indice])
	var j := Juego.actual
	var color: Color = Poderes.COLORES[poder]
	var n := mini(maxi(conjuro.cadena.size(), int(conjuro.rayo)), 8)
	if is_instance_valid(_chorro):
		_chorro.pulso = 1.0 if calidad == Conjuro.PERFECTO else 0.7
	var perfecto := calidad == Conjuro.PERFECTO
	# Sube con cada eslabón por una escala menor, y adentro de una figura, de a pasitos.
	var tono: float = [1.0, 1.2, 1.335, 1.5, 1.8, 2.0, 2.4, 2.67, 3.0][n] * [1.0, 1.122, 1.2, 1.335][indice]
	sonar("nota", tono, -5.0 + n * 0.5)
	sonar(["fuego", "viento", "tele", "rayo", "golpe", "eco", "portal", "hielo", "tiempo", "vida", "luz", "planta", "necro", "espiritu"][poder], 0.9 + n * 0.06 + indice * 0.1, -8.0 + n * 0.6)
	if perfecto:
		sonar("perfecto", tono, -7.0)
	circulo.golpear(color, perfecto)
	if _soy_yo():
		Compas.toco(poder, calidad)
	tenir(color)
	# Cada tecla es un golpe de aire desde el piso.
	soplar(Vector3.UP * 0.9 + global_basis.z * (1.5 + mini(n, 5) * 0.4) + Vector3(randf() - 0.5, 0, randf() - 0.5) * (1.5 + n * 0.5))
	_luz.light_color = color
	_luz.light_energy = 2.5 + n + (2.0 if perfecto else 0.0)
	j.efectos.brote(poder, mano(), 4 + n * 2 + (3 if perfecto else 0), 2.0 + n * 0.5, 0.35 + n * 0.05, 0.35)
	sacudir(0.04 + n * 0.03 + (0.05 if perfecto else 0.0))
	pose = 1.1


## Cadena cerrada: el poder queda girando alrededor.
func _al_sumar(poder: int, calidad: int) -> void:
	if es_mio:
		Red.contar("cerrada", [conjuro.foto(), poder, calidad])
	var n := conjuro.cadena.size()
	var perfecto := calidad == Conjuro.PERFECTO
	if es_mio and _entre_dos() == Experimentos.JUNTOS:
		_mio = [poder, Time.get_ticks_msec()]
		_emparejar.call_deferred()
	if conjuro.modo == Poderes.MANTENIDO and conjuro.cadena[0] == Poderes.VIDA:
		if _aura != null:
			_aura.latir()
		Juego.actual.efectos.onda(global_position * Vector3(1, 0, 1) + Vector3.UP * 0.05, Poderes.COLORES[Poderes.VIDA], Aura.RADIO, 0.45, 0.3)
		if Red.manda():
			Juego.actual.hechizos.latido(self, n, 1.3 if perfecto else 1.0)
	if _orbes.get_children().filter(func(x: Node) -> bool: return not x.is_queued_for_deletion()).size() < n:  # llena y sostenida, no suma
		var o := Efectos.nucleo(poder, 0.17 if perfecto else 0.12)
		_orbes.add_child(o)
		o.global_position = mano()
	Juego.actual.efectos.onda(global_position * Vector3(1, 0, 1) + Vector3.UP * 0.05, Poderes.COLORES[poder], 1.0 + n * 0.4, 0.3, 0.12 + n * 0.05)


## Dónde termina el rayo que le está saliendo.
func punta_del_rayo() -> Vector3:
	return _chorro.punta() if is_instance_valid(_chorro) else mano()


func _al_lanzar(cadena: Array, potencia: float, calidad: int, abierta: bool, modo: int) -> void:
	_apuntar()
	if bebe > 0.0 and modo != Poderes.RAYO_SEGUIDO:
		potencia *= 0.5
	if _soy_yo() and modo != Poderes.RAYO_SEGUIDO:  # el rayo ya lo trae
		potencia *= Mochila.potencia(cadena[0]) * (1.5 if furia > 0.0 else 1.0)
	if males.has(Males.DEUDA) and modo != Poderes.RAYO_SEGUIDO:
		vida = maxf(1.0, vida - 6.0)
		_calma = 0.0
		Juego.actual.efectos.sangrar(global_position + Vector3.UP * 1.2, Vector3.UP * 3.0, 6)
	_tirados += 1
	var hechizo := quien * 100000 + _tirados
	Red.contar("lanza", [conjuro.foto(), PackedInt32Array(cadena), potencia, calidad, abierta, mira, hechizo, modo])
	_tirar(cadena, potencia, calidad, abierta, mira, hechizo, modo)


func _tirar(cadena: Array, potencia: float, calidad: int, abierta: bool, adonde: Vector3, hechizo: int, modo: int) -> void:
	_vaciar_orbes()
	mirar(adonde - global_position)
	pose = 1.4
	patear(potencia)
	if abierta:
		sonar("puf", 0.8, -4.0)
		Juego.actual.efectos.humo(mano(), 8, 0.6)
	if calidad == Conjuro.PERFECTO:
		sonar("perfecto", 0.75, -3.0)
		circulo.golpear(Poderes.COLORES[cadena[0]], true)
	Juego.actual.hechizos.lanzar(self, cadena, potencia, adonde, hechizo, modo)


## La pifia crece con lo que tenías cargado: de un puf a tirarte al piso con el elemento encima,
## a matarte, y de siete para arriba, a no dejar nada.
func _al_pifiar(cadena: Array, motivo: String) -> void:
	if _soy_yo() and conjuro.figura != -1:
		Compas.erro(conjuro.figura)
	elif _soy_yo() and not cadena.is_empty():
		Compas.erro(cadena[-1])
	# Agudo si se apuró, grave si llegó tarde.
	var corre := 1.35 if motivo in ["Muy pronto", "Soltaste antes"] else 0.75 if motivo in ["Se te pasó", "No soltaste a tiempo", "Se te fue de las manos"] else 1.0
	if _soy_yo() and not Opciones.castiga:  # para probar tranquilo: se pierde el hechizo, y nada más
		_vaciar_orbes()
		Red.contar("apaga", [conjuro.foto()])
		sonar("puf", 1.2 * corre, -6.0)
		circulo.romper()
		return
	if _soy_yo() and cadena.size() > 1 and _perdon <= 0.0 and Mochila.tiene("perdona"):
		_perdon = Mochila.factor("perdona")
		cadena = cadena.slice(0, 1)
	if es_mio:
		Red.contar("pifia", [conjuro.foto(), PackedInt32Array(cadena)])
	var j := Juego.actual
	var n := mini(cadena.size(), 10)
	var aqui := global_position + Vector3.UP
	_vaciar_orbes()
	bloqueo = 0.35 + 0.2 * mini(n, 5)
	destino = global_position
	sonar("puf", (1.1 - mini(n, 6) * 0.08) * corre, -2.0)
	circulo.romper()
	j.efectos.humo(mano(), 5 + n * 4, 0.5 + n * 0.25)
	if n == 1:
		j.efectos.apagon(mano(), cadena[0])
		return
	var atras := global_basis.z
	var con: int = cadena[0]
	j.hechizos.pifia(aqui if n >= 4 else mano(), cadena, n * (1.5 if n >= 4 else 0.7), quien)
	if con == Poderes.TIEMPO and n < 7:
		volverse_bebe(4.0 + 2.0 * n)
		return
	if not es_mio:
		return
	_de = 0
	if n >= 4:
		_perder_vida(16.0 * n if n < 7 else 9999.0, atras * 8.0 + Vector3.UP * 5.0, con, 2.0 if n < 7 else 9.0)
		if muerto:
			return
	empujar(atras * (5.0 + n * 2.5) + Vector3.UP * 2.0 * n)
	caido = minf(2.0, 0.5 * n)
	match con:
		Poderes.FUEGO:
			fuego = maxf(fuego, 1.5 + 0.7 * n)
		Poderes.RAYO:
			electrocutar(0.35 * n)
		Poderes.HIELO:
			congelado = minf(3.0, 0.5 * n)
		Poderes.LUZ:
			ciego = 0.8 + 0.5 * n
		Poderes.PLANTA:
			raiz = 0.8 + 0.5 * n


func _vaciar_orbes() -> void:
	for o in _orbes.get_children():
		o.queue_free()
