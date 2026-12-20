class_name Cadaver
extends Node3D
## El cuerpo entero de un muerto: cae, se acomoda según de qué murió, y queda un rato.
## El de un bicho es una copia (él vuelve a salir en otro lado); el de un mago es su propio
## cuerpo, y dura hasta que lo revivan. Cada máquina mueve los suyos.

const MAXIMO := 18

var con := -1
var v := Vector3.ZERO
var mago: Mago  # null si es de un bicho
var talla := 1.0
var guarda := false  # lleva algo encima: no se va
var _raiz: Node3D  # lo que se mueve
var _modelo: Node3D
var _partes := {}
var _metas := {}  # parte -> cómo termina
var _t := 0.0
var _parado := 0.0  # segundos que aguanta de pie antes de caer
var _tumba := 1.45  # de espaldas; negativo, de boca
var _manto: StandardMaterial3D
var _chispea := 0.0
var _llama: CPUParticles3D
var _copa: Node3D  # el arbolito que le crece


static func de(c: Cuerpo, con_: int, impulso: Vector3) -> Cadaver:
	var yo := Cadaver.new()
	yo.con = con_
	yo.talla = c.talla
	yo.v = impulso.limit_length(26.0)
	Juego.actual.add_child(yo)
	yo.add_to_group("cadaver")
	if c is Mago:
		yo.mago = c
		yo._raiz = c
		yo._modelo = c.modelo
		yo._partes = c.partes
	else:
		yo._raiz = yo
		yo.global_transform = c.global_transform
		yo._modelo = c.modelo.duplicate()
		yo.add_child(yo._modelo)
		for nombre: String in Cuerpo.PARTES:
			yo._partes[nombre] = yo._modelo.get_child(c.partes[nombre].get_index())
		c.modelo.visible = false
	yo._empezar()
	var todos := Juego.actual.get_tree().get_nodes_in_group("cadaver").filter(func(n: Cadaver) -> bool: return n.mago == null and not n.is_queued_for_deletion())
	if todos.size() > MAXIMO:
		todos[0].queue_free()
	return yo


func _empezar() -> void:
	var j := Juego.actual
	var medio := _raiz.global_position + Vector3.UP * talla
	_manto = Muertes.manto()
	_manto.albedo_color = Color(Muertes.color(con), 0.0)
	for m: MeshInstance3D in _modelo.find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = _manto
	if v.length() < 7.0 and randf() < 0.5:
		_tumba = -1.45
	# Por defecto, desparramado.
	for p: String in ["brazo_i", "brazo_d", "pierna_i", "pierna_d"]:
		var s := -1.0 if p.ends_with("_i") else 1.0
		_metas[p] = Vector3(randf_range(-0.5, 0.5), 0, s * randf_range(0.3, 1.6 if p.begins_with("brazo") else 0.6))
	_metas["cabeza"] = Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.7, 0.7))
	match con:
		Poderes.FUEGO:  # encogido, como quedan los quemados
			_parado = 0.45
			_metas = {"brazo_i": Vector3(1.6, 0, 0.5), "brazo_d": Vector3(1.4, 0, -0.4), "pierna_i": Vector3(1.0, 0, 0), "pierna_d": Vector3(0.5, 0, 0.1), "cabeza": Vector3(-0.5, 0, 0)}
			_llama = Efectos.estela(Poderes.FUEGO, 0.36 * talla, 14)
			_llama.gravity = Vector3.UP * 4.0
			_modelo.add_child(_llama)
			_llama.position.y = 0.9
			j.sonidos.tocar("fuego", 0.6, -2.0)
		Poderes.RAYO:  # tieso
			_parado = 0.7
			_metas = {"brazo_i": Vector3(0.2, 0, -0.5), "brazo_d": Vector3(0.2, 0, 0.5), "pierna_i": Vector3(0.05, 0, -0.1), "pierna_d": Vector3(-0.05, 0, 0.1), "cabeza": Vector3(0.4, 0, 0)}
			j.sonidos.tocar("rayo", 0.8, -3.0)
		Poderes.HIELO:  # una estatua, parada hasta que alguien la rompa
			_parado = 99999.0
			v *= 0.35
			_manto.emission = Color(0.1, 0.22, 0.34)
			j.sonidos.tocar("hielo", 0.7, -2.0)
		Poderes.PIEDRA:
			v *= 0.3
			j.efectos.sangrar(medio, Vector3.UP, 12)
			j.sonidos.tocar("golpe", 0.5, 0.0)
		Poderes.VIENTO:
			v = v * 1.5 + Vector3.UP * 5.0
		Poderes.TELEQUINESIS:  # lo retuerce en el aire y lo suelta
			_parado = 0.9
			v *= 0.2
			_metas = {"brazo_i": Vector3(-2.6, 0, -0.8), "brazo_d": Vector3(2.9, 0, 1.2), "pierna_i": Vector3(1.9, 0, -0.9), "pierna_d": Vector3(-1.2, 0, 0.9), "cabeza": Vector3(0.2, 2.6, 0.6)}
			j.sonidos.tocar("tele", 0.7, -2.0)
		Poderes.TIEMPO:  # se le pasa la vida entera de golpe
			_parado = 1.2
			v *= 0.1
			j.sonidos.tocar("tiempo", 0.6, -2.0)
		Poderes.LUZ:  # queda blanco, de pie, y después se cae
			_parado = 1.0
			v *= 0.3
			_manto.emission = Color(1.0, 0.95, 0.75)
			_manto.albedo_color.a = 0.9
			j.sonidos.tocar("luz", 0.8, -3.0)
		Poderes.PLANTA:  # se vuelve un arbolito
			_parado = 99999.0
			v = Vector3.ZERO
			_metas = {"brazo_i": Vector3(2.7, 0, -0.7), "brazo_d": Vector3(2.5, 0, 0.8), "pierna_i": Vector3.ZERO, "pierna_d": Vector3.ZERO, "cabeza": Vector3(0.5, 0, 0)}
			_echar_ramas()
			j.sonidos.tocar("planta", 0.8, 0.0)
	if not con in Muertes.SECAS:
		j.efectos.sangrar(medio, v, 6)
	j.efectos.sacudir(0.12)


## Copa, raíces y, si era un bicho, un tronco que tapa tiros.
func _echar_ramas() -> void:
	_copa = Node3D.new()
	add_child(_copa)
	_copa.global_position = _raiz.global_position
	for i in 6:
		var h := MeshInstance3D.new()
		h.mesh = Efectos.piedra(i)
		h.material_override = Efectos.mate(Color(0.2, 0.42, 0.12).lightened(0.08 * (i % 3)))
		h.position = Vector3(cos(i * 1.9) * 0.5, 1.9 + 0.35 * (i % 3), sin(i * 1.9) * 0.5) * talla
		h.scale = Vector3.ONE * 0.05
		_copa.add_child(h)
		h.create_tween().tween_property(h, "scale", Vector3.ONE * randf_range(0.8, 1.15) * talla, 0.5 + 0.1 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 6:
		Raices.espina(Vector3(cos(i * 1.05), 0, sin(i * 1.05)) * 0.35 * talla, 0.7 * talla, 0.0, _copa)
	if mago == null:
		var tronco := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = 0.4 * talla
		c.height = 2.4 * talla
		forma.shape = c
		forma.position.y = 1.2 * talla
		tronco.add_child(forma)
		_copa.add_child(tronco)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_raiz):
		queue_free()
		return
	_t += delta
	var j := Juego.actual
	_manto.albedo_color.a = move_toward(_manto.albedo_color.a, Muertes.color(con).a, delta * (0.8 if con == Poderes.TIEMPO else 2.4))
	if mago != null:
		mago.tiznar(_manto.albedo_color)
	_volar(delta)
	var de_pie := _t < _parado
	var f := minf(1.0, 7.0 * delta)
	match con:
		Poderes.RAYO:
			if de_pie:
				_modelo.rotation = Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.16, 0.16))
			_chispea -= delta
			if _chispea <= 0.0 and _t < 6.0:
				_chispea = 0.07 if de_pie else randf_range(0.3, 1.2)
				j.efectos.chispas(_raiz.global_position + Vector3(randf() - 0.5, 0.3 + (1.0 if de_pie else 0.0), randf() - 0.5), Poderes.COLORES[Poderes.RAYO], 7, 5.0, 0.4)
				_manto.emission = Color(0.4, 0.65, 1.0)
			_manto.emission = _manto.emission.lerp(Color.BLACK, minf(1.0, 18.0 * delta))
		Poderes.FUEGO:  # brasas que se apagan
			_manto.emission = Color(0.5, 0.09, 0.01) * maxf(0.0, 0.3 - _t * 0.05) * (0.7 + 0.3 * sin(_t * 9.0))
			_llama.emitting = _t < 3.0
			_chispea -= delta
			if _chispea <= 0.0 and _t < 10.0:
				_chispea = 0.45
				j.efectos.humo(_raiz.global_position + Vector3.UP * 0.4, 2, 0.35)
		Poderes.TELEQUINESIS:
			if de_pie:
				_modelo.position.y = lerpf(_modelo.position.y, 1.1, f)
				_modelo.rotation.y += delta * 5.0
		Poderes.TIEMPO:
			var k := clampf(_t / 1.2, 0.0, 1.0)
			for p: String in _partes:
				_partes[p].scale = Vector3.ONE.lerp({"cabeza": Vector3(0.8, 0.9, 0.8), "torso": Vector3(0.7, 1, 0.5)}.get(p, Vector3(0.45, 1, 0.45)), k)
	if con == Poderes.LUZ:
		_manto.emission = _manto.emission.lerp(Color.BLACK, minf(1.0, 1.6 * delta))
	if con == Poderes.PLANTA:
		_copa.global_position = _raiz.global_position
		for p: String in _metas:
			_partes[p].rotation = _partes[p].rotation.lerp(_metas[p], f)
		if mago == null and _t > 14.0 and not guarda:
			_talar()
		return
	if con == Poderes.HIELO:
		if mago == null and _t > 12.0 and not guarda:
			romper(Vector3.ZERO)
		return
	if not de_pie or con == Poderes.TELEQUINESIS:
		for p: String in _metas:
			var n: Node3D = _partes[p]
			n.rotation = n.rotation.lerp(_metas[p], f)
	if not de_pie:
		if _raiz.global_position.y > 0.4 and con == Poderes.VIENTO:
			_modelo.rotation.x += delta * 9.0  # da vueltas en el aire
		else:
			_modelo.rotation.x = lerp_angle(_modelo.rotation.x, _tumba, f)
		_modelo.rotation.z = lerp_angle(_modelo.rotation.z, 0.0, f)
		var aplastado := con == Poderes.PIEDRA
		_modelo.position.y = lerpf(_modelo.position.y, (0.05 if aplastado else 0.18) * talla, f)
		if aplastado:
			_modelo.scale = _modelo.scale.lerp(Vector3(1.35, 1.15, 0.2) * talla, minf(1.0, 12.0 * delta))
	if mago == null and _t > 14.0 and not guarda:
		_modelo.position.y -= (_t - 14.0) * 0.02
		if _t > 16.5:
			queue_free()


func _volar(delta: float) -> void:
	var p := _raiz.global_position
	v.y -= Cuerpo.GRAVEDAD * delta
	p += v * delta
	if p.y <= 0.0:
		p.y = 0.0
		if v.y < -7.0:
			Juego.actual.sonidos.tocar("golpe", 0.9, -8.0)
			if not con in Muertes.SECAS:
				Juego.actual.efectos.manchar(p, 1.6 * talla)
		v.y = -v.y * 0.25 if v.y < -4.0 else 0.0
		var plano := Vector2(v.x, v.z).move_toward(Vector2.ZERO, 20.0 * delta)
		v = Vector3(plano.x, v.y, plano.y)
	var l := Juego.LADO / 2.0 - 1.2
	if absf(p.x) > l:
		v.x *= -0.3
	if absf(p.z) > l:
		v.z *= -0.3
	_raiz.global_position = Vector3(clampf(p.x, -l, l), p.y, clampf(p.z, -l, l))


func _exit_tree() -> void:
	if is_instance_valid(_llama) and mago != null:  # cuelga del mago, que sigue
		_llama.queue_free()


func donde() -> Vector3:
	return _raiz.global_position if is_instance_valid(_raiz) else Vector3.INF


## Le pegó un hechizo: la estatua se parte, los demás se mueven, y uno muy fuerte lo deshace.
func golpear(donde: Vector3, radio: float, fuerza: float, dir := Vector3.ZERO) -> void:
	if _t < 0.25 or is_queued_for_deletion() or not is_instance_valid(_raiz):
		return
	var fuera := (_raiz.global_position - donde) * Vector3(1, 0, 1)
	if fuera.length() > radio:
		return
	var sale := (fuera.normalized() if dir == Vector3.ZERO else dir) * (3.0 + fuerza) + Vector3.UP * minf(8.0, 2.0 + fuerza * 0.6)
	if con == Poderes.HIELO:
		romper(sale)
	elif con == Poderes.PLANTA:
		if fuerza >= 3.0 and mago == null:
			_talar()
	elif fuerza >= Muertes.DESHACE and mago == null:
		Muertes.desintegrar(_raiz.global_position, con, sale, talla)
		queue_free()
	else:
		v += sale


func _talar() -> void:
	Juego.actual.efectos.brote(Poderes.PLANTA, _copa.global_position + Vector3.UP * 1.6 * talla, 45, 5.0, 0.7, 0.9)
	Juego.actual.sonidos.tocar("planta", 1.3, -6.0)
	queue_free()


func romper(sale: Vector3) -> void:
	Muertes.astillar(_raiz.global_position, talla, sale)
	if mago != null:
		mago.nivel = Muertes.DESMEMBRADO
		mago.desarmar(sale * 0.4, 4.0)
	queue_free()
