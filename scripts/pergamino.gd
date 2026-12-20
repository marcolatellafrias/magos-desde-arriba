class_name Pergamino
extends Node3D
## Un pergamino abierto: el sello aparece alrededor del mago, en el piso, y lo sigue mientras camina; la
## cámara sube, como en el altar, para que no se deforme. Se
## dibuja con el clic y se va quemando por el borde: si no llegás, se pierde. Completo, se achica y
## queda esperando: el próximo clic lo suelta adonde apuntás (los que son para todo alrededor salen
## solos). Lo que hace cada uno está en Prodigio. Es donde van las magias raras, que no se combinan.

const RADIO := 3.6
const BASTA := 0.94

var mago: Mago
var cual := 0
var listo := false
var fuerza := 1.0  # cuanto antes lo terminás, más fuerte: hasta la mitad más
var _s: Sello
var _plazo := 1.0
var _queda := 1.0
var _borde: ShaderMaterial
var _aro: MeshInstance3D
var _llama: Hoguera
var _dibujo := false
var _trazo := 0
var _pluma := Vector2.ZERO
var _junto := PackedVector2Array()
var _desde_envio := 0.0
var _edad := 0.0
var _se_va := -1.0


static func abrir(m: Mago, cual_: int) -> Pergamino:
	var p := Pergamino.new()
	p.mago = m
	p.cual = cual_
	return p


func _ready() -> void:
	var d: Dictionary = Prodigio.LISTA[cual]
	_s = Sello.de(Sello.figura(d.sello), RADIO * 0.94, d.color, (d.color as Color).darkened(0.62), 0.2)
	_s.toca = 0.42
	add_child(_s)
	_plazo = _s.segundos() * 1.25
	_queda = _plazo
	_aro = _s.raya(Sello._arco(Vector2.ZERO, RADIO + 0.3, -90, 270, 60), 0.13, 0.05, Color(0.06, 0.055, 0.05))
	_borde = _aro.material_override
	_llama = Hoguera.de(Poderes.FUEGO, 0.36)
	add_child(_llama)
	_llama.prender(true)
	process_priority = 10  # después de que se movió el mago
	_acomodar()


func _acomodar() -> void:
	var aca := mago.global_position
	global_transform = Transform3D(Basis(), Vector3(aca.x, 0.12, aca.z))


## Dónde toca el mouse en el plano del dibujo.
func _punta() -> Vector2:
	var j := Juego.actual
	var donde: Variant = j.cursor_forzado
	if donde == null:
		var m := get_viewport().get_mouse_position()
		donde = Plane(global_basis.y.normalized(), global_position).intersects_ray(j.camara.project_ray_origin(m), j.camara.project_ray_normal(m))
	if donde == null:
		return _pluma
	var l := to_local(donde)
	return Vector2(l.x, l.z).limit_length(RADIO + 0.2)


func _mandar(que: Array) -> void:
	Juego.actual.pedir("pergamino", que)


func _ancho() -> float:
	return lerpf(0.09, 0.3, _queda / _plazo)


## El clic izquierdo, mientras está abierto, es suyo.
func apretar() -> void:
	if _se_va >= 0.0:
		return
	if listo:
		_mandar(["sale", cual, Juego.actual.cursor(), fuerza])
		return
	_dibujo = true
	_trazo += 1
	_pluma = _punta()
	_junto = PackedVector2Array([_pluma])
	_pintar(_junto)


func _pintar(p: PackedVector2Array) -> void:
	_s.rayar(str(_trazo), p, _ancho())
	_s.contar(p)
	if _s.va() >= BASTA and not listo:
		_dibujo = false
		fuerza = 1.0 + 0.5 * clampf(_queda / _plazo, 0.0, 1.0)
		_mandar(["listo"])
		if Prodigio.LISTA[cual].solo:
			_mandar(["sale", cual, mago.global_position * Vector3(1, 0, 1), fuerza])


## Lo que les llega a los demás.
func pintado(trazo: int, p: PackedVector2Array) -> void:
	if not mago.es_mio:
		_s.rayar(str(trazo), p, _ancho())


func completo() -> void:
	listo = true
	_s.perfecto()
	_aro.hide()
	Juego.actual.sonidos.tocar("perfecto", 0.8, -4.0)
	Juego.actual.efectos.chispas(global_position + Vector3.UP * 0.5, Prodigio.LISTA[cual].color, 26, 6.0, 0.12, Vector3.UP)


## Se termina: se usó, o se quemó.
func irse(usado: bool) -> void:
	if _se_va >= 0.0:
		return
	_se_va = 0.3
	_dibujo = false
	_llama.prender(false)
	if not usado:
		Juego.actual.sonidos.tocar("puf", 0.8, -2.0)
		Juego.actual.efectos.humo(global_position + Vector3.UP * 0.4, 14, 1.0)


func _process(delta: float) -> void:
	if not is_instance_valid(mago):
		queue_free()
		return
	_edad += delta
	_acomodar()
	if _se_va >= 0.0:
		_se_va -= delta
		_s.scale = Vector3.ONE * maxf(0.01, _s.scale.x - delta * 4.0)
		if _se_va <= 0.0:
			queue_free()
		return
	if listo:  # chico, a los pies, esperando
		_s.scale = _s.scale.lerp(Vector3.ONE * 0.5, 1.0 - exp(-9.0 * delta))
		_s.rotation.y += delta * 0.9
	else:
		_s.scale = Vector3.ONE * smoothstep(0.0, 0.18, _edad)
		if Experimentos.valor(Experimentos.PERGAMINOS, Experimentos.TIEMPO) == 0 and (Juego.actual.de_arriba() or not mago.es_mio):
			_queda -= delta
		_borde.set_shader_parameter("va", clampf(_queda / _plazo, 0.0, 1.0))
	var en := (_pluma if _dibujo else _s.fuego_en) if not listo else Vector2.ZERO
	_llama.position = Vector3(en.x, 0.1, en.y) if not listo else Vector3(0, 0.1, 0)
	_llama.visible = not listo
	if not mago.es_mio:
		return
	if mago.muerto or (_queda <= 0.0 and not listo):
		_mandar(["cierra"])
		return
	if _dibujo:
		if not Juego.actual.agarre_apretado():
			_dibujo = false
			_avisar()
			return
		_pluma = _pluma.lerp(_punta(), 1.0 - exp(-26.0 * delta))
		if _pluma.distance_to(_junto[-1]) > 0.07:
			_junto.append(_pluma)
			_pintar(PackedVector2Array([_junto[-2], _pluma]))
		_desde_envio += delta
		if _desde_envio > 0.1:
			_avisar()


func _avisar() -> void:
	_desde_envio = 0.0
	if Red.activa and _junto.size() > 1:
		_mandar(["pinta", _trazo, _junto])
	_junto = PackedVector2Array([_junto[-1]])
