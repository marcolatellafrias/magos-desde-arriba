class_name Muertes
extends RefCounted
## Cómo se muere: el elemento dice de qué, y la fuerza del golpe que mató, cuánto queda.
## Los que pasan por acá no deciden nada del juego: sólo muestran.

enum { ENTERO = 1, DESMEMBRADO = 2, DESINTEGRADO = 3 }
const PARTE := 4.0  # fuerza (en eslabones) desde la que arranca miembros
const DESHACE := 7.0  # y desde la que no queda nada
const PESADO := 3.0  # a los pesados les hace falta esto de más
const SECAS := [Poderes.FUEGO, Poderes.RAYO, Poderes.HIELO, Poderes.TIEMPO, Poderes.LUZ, Poderes.NECROMANCIA]  # sin sangre
const CARBON := Color(0.025, 0.022, 0.025, 0.97)
const ESCARCHA := Color(0.62, 0.86, 1.0, 0.82)
const HUESO := Color(0.82, 0.77, 0.62, 0.95)


static func nivel(fuerza: float, peso: float) -> int:
	if peso >= 3.0:
		fuerza -= PESADO
	return DESINTEGRADO if fuerza >= DESHACE else DESMEMBRADO if fuerza >= PARTE else ENTERO


## De qué color queda el cuerpo; transparente si queda como estaba.
static func color(con: int) -> Color:
	match con:
		Poderes.FUEGO: return CARBON
		Poderes.RAYO: return Color(0.04, 0.045, 0.07, 0.95)
		Poderes.HIELO: return ESCARCHA
		Poderes.TIEMPO, Poderes.NECROMANCIA: return HUESO
		Poderes.LUZ: return Color(0.66, 0.64, 0.6, 0.97)  # ceniza que todavía tiene forma
		Poderes.PLANTA: return Color(0.2, 0.26, 0.1, 0.93)
	return Color(0, 0, 0, 0)


## Una capa de color por encima de todo el modelo, sin tocarle los materiales.
static func manto() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.9
	m.emission_enabled = true
	m.emission = Color.BLACK
	return m


## No quedó cuerpo. Qué queda en su lugar depende de con qué.
static func desintegrar(donde: Vector3, con: int, impulso: Vector3, talla: float) -> void:
	var e := Juego.actual.efectos
	var medio := donde + Vector3.UP * talla
	var piso := donde * Vector3(1, 0, 1)
	e.sacudir(0.35)
	match con:
		Poderes.RAYO:  # una pila de cenizas, y las últimas que bajan
			e.fogon(medio, Color(0.8, 0.95, 1), 4.0 * talla, 0.2)
			e.chispas(medio, Poderes.COLORES[Poderes.RAYO], 40, 13.0, 0.8)
			_montoncito(piso, Color(0.3, 0.3, 0.32), talla)
			_polvo(medio, Color(0.42, 0.42, 0.45), talla)
			Juego.actual.sonidos.tocar("rayo", 0.6, 0.0)
		Poderes.TIEMPO:  # se hace arena
			e.brote(Poderes.TIEMPO, medio, 60, 3.0, 0.9, 1.2)
			_montoncito(piso, Color(0.72, 0.6, 0.36), talla)
			_polvo(medio, Color(0.75, 0.63, 0.4), talla)
			Juego.actual.sonidos.tocar("tiempo", 0.5, 0.0)
		Poderes.LUZ:  # un fogonazo y ceniza clara
			e.fogon(medio, Color.WHITE, 5.0 * talla, 0.3)
			_montoncito(piso, Color(0.75, 0.73, 0.68), talla)
			_polvo(medio, Color(0.9, 0.88, 0.8), talla)
			Juego.actual.sonidos.tocar("luz", 0.7, 0.0)
		Poderes.PLANTA:  # se lo traga la tierra
			e.brote(Poderes.PLANTA, medio, 70, 6.0, 0.8, 1.1)
			_montoncito(piso, Color(0.24, 0.3, 0.12), talla)
			for i in 7:
				Raices.espina(piso + Vector3(randf() - 0.5, 0, randf() - 0.5) * talla, randf_range(0.8, 1.6) * talla, 9.0)
			e.manchar(piso, 1.8 * talla)
			Juego.actual.sonidos.tocar("planta", 0.6, 0.0)
		Poderes.NECROMANCIA:  # se desarma en huesos
			_polvo(medio, Color(0.5, 0.46, 0.4), talla)
			for i in 7:
				trozo(medio + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * talla, randf_range(0.1, 0.2) * talla, Vector3(randf_range(-2, 2), randf_range(1, 4), randf_range(-2, 2)), false, HUESO)
			Juego.actual.sonidos.tocar("necro", 1.5, -8.0)
		Poderes.ESPIRITU:  # se deshace en el aire
			e.brote(Poderes.ESPIRITU, medio, 40, 3.0, 0.5 * talla, 1.1)
			Juego.actual.sonidos.tocar("espiritu", 1.6, -9.0)
		Poderes.HIELO:
			e.brote(Poderes.HIELO, medio, 70, 9.0, 0.9, 0.9)
			e.humo(medio, 10, 0.9, Color(0.7, 0.85, 0.95))
			Juego.actual.sonidos.tocar("hielo", 0.6, 0.0)
		Poderes.TELEQUINESIS:  # se comprime hasta ser una bolita
			e.brote(Poderes.TELEQUINESIS, medio, 40, 4.0, 0.8, 0.6)
			_niebla(medio, talla * 0.6)
			trozo(medio, 0.42 * talla, Vector3.UP * 3.0 + impulso * 0.2, false)
			Juego.actual.sonidos.tocar("chof", 0.5, 0.0)
		_:  # niebla roja y pedacitos
			_niebla(medio, talla)
			for i in 10:
				var a := randf() * TAU
				var sale := Vector3(cos(a) * randf_range(2, 7), randf_range(4, 11), sin(a) * randf_range(2, 7)) + impulso.limit_length(14.0) * 0.5
				trozo(medio + Vector3(cos(a), randf() - 0.5, sin(a)) * 0.3 * talla, randf_range(0.1, 0.22) * talla, sale, con == Poderes.FUEGO and i % 2 == 0)
			for i in 5:
				e.manchar(piso + Vector3(randf() - 0.5, 0, randf() - 0.5) * 3.0 * talla, randf_range(0.8, 2.4) * talla)
			Juego.actual.sonidos.tocar("chof", 0.6, 2.0)


static func _niebla(donde: Vector3, talla: float) -> void:
	var c := Efectos.SANGRE
	var n := Efectos._emisor("bocanada", false, 4, 26, 1.7, 1.1 * talla, 2.6, [Color(c.lightened(0.12), 0.85), Color(c, 0.6), Color(c, 0)])
	n.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	n.emission_sphere_radius = 0.5 * talla
	n.anim_speed_min = 1.0
	n.anim_speed_max = 1.0
	n.gravity = Vector3.DOWN * 0.7
	Juego.actual.efectos._disparar(n, donde, 5.0, Vector3.ZERO, 180.0)
	var gotas := Efectos._emisor("gota", false, 1, 70, 1.1, 0.12, 0.6, [c.lightened(0.15), c, c])
	gotas.gravity = Vector3.DOWN * 15.0
	Juego.actual.efectos._disparar(gotas, donde, 11.0, Vector3.UP, 80.0)


static func _polvo(donde: Vector3, color_: Color, talla: float) -> void:
	var p := Efectos._emisor("gota", false, 1, 90, 1.9, 0.09, 0.8, [Color(color_, 0.95), Color(color_, 0.8), Color(color_, 0)])
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.3, 0.85, 0.2) * talla
	p.gravity = Vector3.DOWN * 2.2
	Juego.actual.efectos._disparar(p, donde, 0.9, Vector3.ZERO, 180.0)
	p.explosiveness = 0.5
	Juego.actual.efectos.humo(donde, 5, 0.7 * talla, color_.darkened(0.3))


static func _montoncito(piso: Vector3, color_: Color, talla: float) -> void:
	var raiz := Node3D.new()
	Juego.actual.add_child(raiz)
	raiz.global_position = piso
	for i in 3:
		var m := MeshInstance3D.new()
		m.mesh = Efectos.cono(0.46 - 0.12 * i, 0.05, 0.26 - 0.05 * i)
		m.material_override = Efectos.mate(color_.darkened(0.12 * i), "piedra")
		m.position = Vector3([0.0, 0.28, -0.22][i], 0.1 - 0.02 * i, [0.0, 0.12, 0.16][i])
		m.rotation.y = i * 1.3
		raiz.add_child(m)
	raiz.scale = Vector3(0.3, 0.05, 0.3)
	var t := raiz.create_tween()
	t.tween_property(raiz, "scale", Vector3.ONE * talla, 1.1).set_ease(Tween.EASE_OUT)
	t.tween_interval(14.0)
	t.tween_property(raiz, "scale", Vector3(1.4, 0.01, 1.4) * talla, 2.0)
	t.tween_callback(raiz.queue_free)


## Un pedacito de carne (o de carbón). De cada máquina, y no lo agarra nadie.
static func trozo(donde: Vector3, lado: float, v: Vector3, quemado: bool, color_ := Color(0, 0, 0, 0)) -> void:
	var o := Objeto.roca(lado, Color(color_, 1.0) if color_.a > 0.0 else Color(0.07, 0.05, 0.05) if quemado else Efectos.SANGRE.lightened(randf() * 0.18), 0.3, 6.0 + randf() * 2.0)
	o.remove_from_group("movible")
	o.collision_layer = Objeto.RESTOS
	o.sangra = 0.0 if quemado or color_.a > 0.0 else 1.5
	Juego.actual.add_child(o)
	o.global_position = donde
	o.linear_velocity = v
	o.angular_velocity = Vector3(randf(), randf(), randf()) * 12.0
	if quemado:
		var ll := Efectos.estela(Poderes.FUEGO, lado, 6)
		o.add_child(ll)


## Astillas de hielo de algo que se partió.
static func astillar(donde: Vector3, talla: float, v: Vector3) -> void:
	Juego.actual.efectos.brote(Poderes.HIELO, donde + Vector3.UP * talla, 40, 8.0, 0.7, 0.7)
	Juego.actual.sonidos.tocar("hielo", 0.8, 0.0)
	for i in 9:
		var o := Objeto.roca(randf_range(0.18, 0.42) * talla, Color(0.65, 0.86, 1.0), 0.4, 5.0 + randf() * 3.0)
		o.remove_from_group("movible")
		o.collision_layer = Objeto.RESTOS
		Juego.actual.add_child(o)
		o.global_position = donde + Vector3(randf() - 0.5, 0.2 + i * 0.18, randf() - 0.5) * talla
		o.linear_velocity = v * 0.4 + Vector3(randf_range(-4, 4), randf_range(2, 6), randf_range(-4, 4))
