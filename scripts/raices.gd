class_name Raices
extends Puesto
## Planta: raíces que corren por abajo del piso y brotan donde pasan. Al que tocan lo dejan clavado.
## Como van por abajo, no las para una pared.

var golpe: Golpe
var dir := Vector3.FORWARD
var _falta := 8.0
var _radio := 0.9
var _rapidez := 13.0
var _brota := 0.0
var _ya := {}  # los que ya agarró
var _salto := false


func armar() -> void:
	add_to_group("raices")
	vida = 4.0
	_falta = minf(26.0, 7.0 + 1.1 * golpe.potencia)
	_radio = minf(2.4, 0.8 + 0.11 * golpe.potencia)
	_rapidez = 13.0 * (1.0 + 0.5 * golpe.mod(Poderes.VIENTO))
	Juego.actual.sonidos.tocar("planta", clampf(1.2 - 0.05 * golpe.potencia, 0.6, 1.2), -2.0)


func _physics_process(delta: float) -> void:
	super(delta)
	var paso := _rapidez * delta
	_falta -= paso
	var l := Juego.LADO / 2.0 - 1.0
	if _falta <= 0.0 or absf(global_position.x) > l or absf(global_position.z) > l:
		queue_free()
		return
	var m: Mago = Juego.actual.magos.get(quien)
	if m != null and golpe.mod(Poderes.TELEQUINESIS) > 0:
		var hacia := (m.mira - global_position) * Vector3(1, 0, 1)
		if hacia.length() > 0.5:
			var giro := 2.6 * golpe.mod(Poderes.TELEQUINESIS) * delta
			dir = dir.rotated(Vector3.UP, clampf(dir.signed_angle_to(hacia.normalized(), Vector3.UP), -giro, giro))
	global_position += dir * paso
	_brota -= paso
	if _brota <= 0.0:
		_brota = 0.5
		_brotar()
	if Red.manda():
		_agarrar()


func _agarrar() -> void:
	var h := Juego.actual.hechizos
	for n in h.moviles(quien):
		if _ya.has(n.get_instance_id()) or ((n.global_position - global_position) * Vector3(1, 0, 1)).length() > _radio + 0.35:
			continue
		_ya[n.get_instance_id()] = true
		h.tocar(n, golpe, golpe.dano() * 0.6, Vector3.UP * 2.0, quien, dir * 0.6)
		if not _salto and n is Cuerpo:
			_salto = true
			h._saltar(n.global_position + Vector3.UP, n, golpe, quien)


func _brotar() -> void:
	var lado := dir.cross(Vector3.UP)
	for i in 2 + int(_radio * 1.5):
		espina(global_position + lado * randf_range(-_radio, _radio) * 0.8 + dir * randf_range(-0.3, 0.3), randf_range(0.5, 1.0) * (0.7 + _radio * 0.4), 0.9)
	Juego.actual.efectos.humo(global_position + Vector3.UP * 0.1, 2, 0.4, Color(0.3, 0.22, 0.14))
	for p: int in Poderes.ATAQUES:
		if golpe.mod(p) > 0 or p == Poderes.PLANTA:
			Juego.actual.efectos.brote(p, global_position + Vector3.UP * 0.3, 3 + mini(8, golpe.mod(p) * 2), 2.5, 0.4, 0.5)


## Una raíz con punta que asoma del piso. Con `dura` se esconde sola; si no, queda. Colgada de algo
## (`en`), el lugar es relativo a eso.
static func espina(donde: Vector3, alto: float, dura: float, en: Node3D = null) -> MeshInstance3D:
	var e := MeshInstance3D.new()
	e.mesh = Efectos.cono(0.13, 0.01, 1.0)
	e.material_override = Efectos.mate(Color(0.22, 0.36, 0.12).lerp(Color(0.34, 0.22, 0.12), randf()))
	if en == null:
		Juego.actual.add_child(e)
		e.global_position = donde * Vector3(1, 0, 1) + Vector3.UP * alto * 0.4
	else:
		en.add_child(e)
		e.position = donde + Vector3.UP * alto * 0.4
	e.rotation = Vector3(randf_range(-0.7, 0.7), randf() * TAU, randf_range(-0.7, 0.7))
	e.scale = Vector3(1, 0.05, 1)
	var t := e.create_tween()
	t.tween_property(e, "scale:y", alto, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if dura > 0.0:
		t.tween_interval(dura * randf_range(0.7, 1.3))
		t.tween_property(e, "scale", Vector3(0.2, 0.02, 0.2), 0.3)
		t.tween_callback(e.queue_free)
	return e
