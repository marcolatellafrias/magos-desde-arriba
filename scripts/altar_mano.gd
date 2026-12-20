class_name AltarMano
extends RuinaVida
## El sello lo dibujás vos: con el clic apretado, la llama va con el mouse y deja sangre. La línea sale
## cada vez más fina, porque la sangre se acaba. Son tres sellos seguidos con la misma sangre; salirse
## del dibujo gasta más. Al completar uno, tus líneas se acomodan y queda perfecto.
## Con cuencos, hay menos sangre, y pasar por ellos repone: son las paradas del dibujo.
##   MANO     el dibujo está a la vista
##   MEMORIA  la llama lo dibuja una vez, se borra, y hay que repetirlo
##   ESPEJO   se ve una mitad, y hay que hacer la otra
##   GIRA     el piso da vueltas mientras dibujás

const BASTA := 0.95
const PAUSA := 1.2
const SE_VE := 2.6  # de memoria: lo que tarda en dibujarse
const CUESTA := 0.3  # segundos por metro afuera
const CUENCOS := [0.38, 0.8]  # por dónde del sello están

var _s: Sello
var _pausa := 0.0
var _viendo := 0.0  # de memoria: lo que falta para que se borre
var _dibujo := false  # tengo el clic apretado
var _trazo := 0
var _pluma := Vector2.ZERO
var _junto := PackedVector2Array()  # lo que todavía no mandé
var _desde_envio := 0.0
var _giro := 0.0
var _cuencos := {}  # muestra -> su material


## El de esa vuelta.
func _hacer(cual: int) -> Sello:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var figura := Sello.figura(Ruina._mezclar(range(Sello.FIGURAS), azar)[mini(cual, RONDAS - 1)])
	if forma != ESPEJO:
		return Sello.de(figura, GRANDE)
	var mitades := Sello.espejo(figura, 1.0 if cual % 2 == 0 else -1.0)
	var s := Sello.de(mitades[1], GRANDE)
	s.ver(false)  # ésta no se ve: es la que hay que hacer
	s.toca = 0.7
	s.afuera = 1.4
	for l: PackedVector2Array in mitades[0]:
		var mia := PackedVector2Array()
		for p in l:
			mia.append(p * GRANDE)
		s.raya(mia, 0.3, 0.058, TIZA)
	return s


func _con_cuencos() -> bool:
	return Experimentos.valor(Experimentos.REVIVIR, Experimentos.SANGRE) == 1


func _componer() -> void:
	_plazo = 0.0
	for k in RONDAS:
		var s := _hacer(k)
		_plazo += s.segundos() * (1.15 if forma != MANO else 1.0)
		s.free()
	_plazo *= (1.0 + 0.2 * ofrendas)
	_arranca = 0.5 if _con_cuencos() else 1.0
	if estado != SUENA:
		_queda = _plazo * _arranca


func _vestir() -> void:
	super()
	_s = _hacer(ronda)
	_vestido.add_child(_s)
	_cuencos.clear()
	if _con_cuencos():
		for c: float in CUENCOS:
			var k := int(_s.muestras.size() * c)
			var p := _s.muestras[k]
			_punto(p, 0.5)
			var lleno := _pieza(_redondo(0.36, 0.03, 12), SANGRE, Vector3(p.x, 0.11, p.y), _vestido)
			lleno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_cuencos[k] = lleno
	_viendo = SE_VE + 0.6 if forma == MEMORIA else 0.0
	_pausa = 0.0


func avance() -> float:
	return minf(1.0, (ronda + (_s.va() if _pausa <= 0.0 and ronda < RONDAS else 0.0)) / RONDAS)


func como_cortar() -> String:
	return "Salí: traerlo así"


# --- La pluma --------------------------------------------------------------------

## De un lugar del mundo a uno del dibujo, que puede estar girado.
func _local(p: Vector3) -> Vector2:
	return Vector2(p.x - global_position.x, p.z - global_position.z).rotated(_giro)


func _ancho() -> float:
	return lerpf(0.1, 0.42, _sangre())


## Un clic en el piso. Devuelve si era para dibujar acá.
func apretar(m: Mago, donde: Vector3) -> bool:
	if not adentro(m) or _local(donde).length() > radio + 1.5 or m.conjuro.activo() or not estado in [ESPERA, SUENA]:
		return false
	if estado == ESPERA:
		if not puede():
			return false
		_pedir(m, ["empieza"])
		if forma == MEMORIA:
			return true
	if _viendo > 0.0 or _pausa > 0.0:
		return true
	_dibujo = true
	_trazo += 1
	_pluma = _local(donde)
	_junto = PackedVector2Array([_pluma])
	_s.rayar("%d:%d" % [m.quien, _trazo], _junto, _ancho())
	m.destino = m.global_position
	return true


func tocar(m: Mago, _poder: int) -> bool:  # acá no se usan los elementos
	return estado == SUENA and adentro(m) and not m.bot


func _soltar_pluma() -> void:
	if _dibujo:
		_dibujo = false
		_mandar()


func _mandar() -> void:
	_desde_envio = 0.0
	if not _junto.is_empty():
		_pedir(Juego.actual.mago, ["pinta", _trazo, _junto, ronda])
		_junto = PackedVector2Array([_junto[-1]]) if _dibujo else PackedVector2Array()


func _sonar(delta: float) -> void:
	tiempo += delta
	var j := Juego.actual
	if forma == GIRA:
		_giro += (0.42 + 0.1 * ronda) * (1.0 if ronda % 2 == 0 else -1.0) * delta
	if Red.manda() and not j.magos.values().any(func(m: Mago) -> bool: return not m.muerto and not m.bot and adentro(m)):
		_vencio()  # se fueron: queda como está
		return
	if _pausa > 0.0:
		_pausa -= delta
		if _pausa <= 0.0:
			_vestir()
		return
	if _viendo > 0.0:
		_viendo -= delta
		return
	if _dibujo:
		if not j.agarre_apretado() or not adentro(j.mago) or j.mago.muerto:
			_soltar_pluma()
		else:
			# La mano pesa un poco: así las curvas salen redondas.
			_pluma = _pluma.lerp(_local(j.cursor()).limit_length(radio), 1.0 - exp(-24.0 * delta))
			if _junto.is_empty() or _pluma.distance_to(_junto[-1]) > 0.1:
				_junto.append(_pluma)
				_s.rayar("%d:%d" % [j.mago.quien, _trazo], PackedVector2Array([_pluma]), _ancho())
			_desde_envio += delta
			if _desde_envio > 0.08 and _junto.size() > 1:
				_mandar()
	_gastar(delta)


func decidir(quien: int, d: Array) -> void:
	if d[0] != "pinta":
		super(quien, d)
	elif estado == SUENA and d[3] == ronda and _pausa <= 0.0 and _viendo <= 0.0:
		contar(["pinta", quien, d[1], d[2]])
		if _s.va() >= BASTA:
			var ultima := ronda + 1 >= RONDAS
			contar(["ronda"])
			if ultima:
				_abrir()


func suceder(d: Array) -> void:
	var j := Juego.actual
	match d[0]:
		"pinta":
			if d[1] != j.mago.quien:
				_s.rayar("%d:%d" % [d[1], d[2]], d[3], _ancho())
			var salio := _s.contar(d[3])
			if not _no_falla():
				_queda -= salio * CUESTA
			for k: int in _cuencos.keys():
				if _s.pasada(k):
					(_cuencos[k] as Node3D).queue_free()
					_cuencos.erase(k)
					_queda = minf(_plazo, _queda + _plazo * 0.6 / (RONDAS * CUENCOS.size()))
					j.sonidos.tocar("chof", 1.2, -2.0)
					j.efectos.sangrar(to_global(_llama.position), Vector3.UP * 2.5, 5)
			return
		"ronda":  # el sello queda perfecto
			_dibujo = false
			_junto.clear()
			_s.perfecto()
			for l in _s.lineas:
				for p in Sello.repartir(l, 2.0):
					j.efectos.chispas(_s.to_global(Vector3(p.x, 0.2, p.y)), Color(1, 0.4, 0.15), 2, 2.0, 0.08, Vector3.UP)
			ronda += 1
			_pausa = PAUSA
			j.sonidos.tocar("nota", [1.0, 1.335, 2.0][mini(ronda - 1, 2)], -2.0)
			j.sonidos.tocar("perfecto", 0.6, -4.0)
			j.efectos.sacudir(0.2)
			return
		"nueva":
			_giro = 0.0
		"sella", "abre":
			_dibujo = false
	super(d)
	if d[0] == "empieza":
		_vestir()


# --- Cómo se ve ------------------------------------------------------------------

func _mostrar(delta: float) -> void:
	super(delta)
	_vestido.rotation.y = _giro
	if forma == MEMORIA and estado in [ESPERA, SUENA] and _pausa <= 0.0:  # la llama lo dibuja y se borra
		_s.ver(estado == SUENA and _viendo > 0.0)
		if _viendo > 0.0 and estado == SUENA:
			_s.solo(clampf(1.0 - (_viendo - 0.6) / SE_VE, 0.0, 1.0))
		elif _s.trazos.is_empty():
			_s.fuego_en = _s.lineas[0][0]
	if estado == SELLADA:
		_s.vaciar()
	var en := (_pluma if _dibujo else _s.fuego_en).rotated(-_giro)
	_llama.position = Vector3(en.x, 0.14, en.y)
	_llama.prender(estado in [ESPERA, SUENA] and puede())
