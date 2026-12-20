class_name Olla
extends Estacion
## El caldero de arrastrar: las cosas salen de tu inventario y las soltás adentro. La receta dice qué va y
## cuántos hervores esperar entre una y otra; el primer ingrediente pone todo en marcha, no hay que empezar nada.
##   A tiempo    el desafío es ése: soltar cada cosa en su hervor
##   Revolver    el caldo pesa: tarda en arrancar y en frenar. Cada cosa da vueltas para su lado, y se
##               deshace cuando el caldo va con ella; la que sigue va al revés, así que hay que frenarlo
##   Elementos   el caldo pide un elemento por hervor, en una burbuja: tocalo cuando revienta
## Los hervores se ven en el caldo: una burbuja se hincha y revienta. Nada de aros: el tiempo está en las cosas.
## Si sale mal, explota o te enferma, según lo que estabas haciendo.

enum { VACIA, ESPERA, JUEGO, SALE }
enum { A_TIEMPO, REVOLVER, ELEMENTOS }
const TAM := Vector3(2.0, 1.2, 2.0)  # ancho, pero a la altura del pecho: entra en la escala del mago
const ALTO := 1.3  # dónde está el caldo
const BOCA := 1.28
const HERVOR := 1.1
const PERFECTO := 0.14
const BIEN := 0.38
const SE_VA := 6.0
const GIROS := [3.3, -3.3, 4.2, -3.8]  # para qué lado y a cuánto da vueltas cada cosa, en radianes por segundo
const ARRASTRA := 1.9  # cuánto lleva la cuchara al caldo; más bajo, más pesado
const FRENA := 0.3  # lo que pierde solo
const DESHACE := 1.7  # segundos yendo con ella
const DERRAMA := 8.0  # a esta velocidad se vuelca
const SOPA := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ruido : repeat_enable, filter_nearest;
uniform vec3 color : source_color = vec3(0.1, 0.5, 0.2);
uniform float fase = 0.0;
uniform float fuerza = 0.0;
void fragment() {
	vec2 p = (floor(UV * 96.0) + 0.5) / 96.0 * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float giro = abs(fuerza);
	float a = atan(p.y, p.x) - fase + sign(fuerza) * (1.0 - r) * 2.6 * giro;
	vec2 q = vec2(cos(a), sin(a)) * r;
	float n = texture(ruido, q * 0.45 + 0.5).r * 0.6 + texture(ruido, q * 1.1 + TIME * 0.01).r * 0.4;
	float brazo = smoothstep(0.55, 0.95, sin(a * 3.0 + n * 5.0) * 0.5 + 0.5) * smoothstep(0.12, 0.4, r);
	vec3 c = color * mix(0.75, 1.2, smoothstep(0.35, 0.65, n));
	c = mix(c, color * 1.7 + 0.12, brazo * (0.12 + 0.55 * giro));
	c *= 1.0 - 0.75 * giro * (1.0 - smoothstep(0.05, 0.5, r));
	c = mix(c, color * 2.0 + 0.2, smoothstep(0.9, 0.97, r) * (0.25 + 0.6 * giro));
	ALBEDO = c;
	EMISSION = c * 0.25;
	ROUGHNESS = 0.4;
}"""
const PAPEL := Color(0.78, 0.7, 0.54)
const TINTA := Color(0.2, 0.13, 0.08)
## Cada paso: qué, y cuántos hervores después del anterior. `mal`: lo que te agarrás si sale mal (-1, explota).
const RECETAS := [
	{"sale": "curar", "pasos": [["menta", 0], ["hongo", 2], ["menta", 3]], "mal": Males.FLAQUEZA},
	{"sale": "prisa", "pasos": [["ala", 0], ["menta", 1], ["ala", 1]], "mal": Males.PLOMO},
	{"sale": "fuerza", "pasos": [["colmillo", 0], ["colmillo", 2], ["hongo", 4]], "mal": Males.VIDRIO},
	{"sale": "calma", "pasos": [["luna", 0], ["ojo", 4], ["luna", 2]], "mal": Males.FIEBRE},
	{"sale": "mana", "pasos": [["luna", 0], ["menta", 3], ["luna", 1]], "mal": Males.SILENCIO},
	{"sale": "bomba", "pasos": [["ceniza", 0], ["ceniza", 1], ["colmillo", 1]], "mal": -1},
	{"sale": "revivir", "pasos": [["mandragora", 0], ["luna", 3], ["hueso", 2], ["mandragora", 4]], "mal": Males.PESTE}]

var fase := VACIA
var adentro: Array[String] = []
var _notas: Array[float] = []  # -1 no va, 0 mal, 0.7 bien, 1 perfecto
var _t := 0.0  # desde el último ingrediente, o desde que empezó el juego
var _hervor := 0
var _brinca := 0.0
var _receta := {}
var _sale_en := 0.0
var _flotan := Node3D.new()
var _cuerpo := Node3D.new()  # todo lo que se ve, estirado; lo que choca no
var _sopa := ShaderMaterial.new()
var _burbujas: Array[MeshInstance3D] = []
var _cuchara := Node3D.new()
var _borde := StandardMaterial3D.new()
var _color: StandardMaterial3D  # de qué color está el caldo
var _pintado: Array[MeshInstance3D] = []
var _cerca := false
var _arriba := false
# revolver
var _revuelve := false
var _ang := 0.0  # la cuchara
var _giro := 0.0  # el caldo
var _fase := 0.0
var _cosa := 0  # cuál se está deshaciendo
var _queda := 1.0
var _nada := 0.0  # por dónde va esa cosa
var _total := 0.0
var _volcado := 0
# elementos
var _pide: Array[int] = []
var _va := 0


func _ready() -> void:
	cual = "caldero"
	super()
	titulo = ""
	blanco = 1.9
	for c in get_children():
		if c is StaticBody3D:
			c.queue_free()
	_chocar(1.5, 1.2)
	add_child(_cuerpo)
	for m: Node in get_children():
		if m is MeshInstance3D or m is CPUParticles3D:
			m.reparent(_cuerpo, false)
			if m != _caldo and m is MeshInstance3D:
				_pintado.append(m)
	_cuerpo.scale = TAM
	var labio := TorusMesh.new()
	labio.inner_radius = 0.64
	labio.outer_radius = 0.8
	labio.rings = 14
	labio.ring_segments = 5
	_pintado.append(_pieza(labio, Color(0.25, 0.25, 0.3), Vector3(0, 1.07, 0), "", _cuerpo))
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * 1.34
	_caldo.mesh = plano
	_color = _caldo.material_override
	_sopa.shader = Shader.new()
	_sopa.shader.code = SOPA
	_sopa.set_shader_parameter("ruido", Texturas.dar("ruido"))
	_caldo.material_override = _sopa
	_borde.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_borde.cull_mode = BaseMaterial3D.CULL_FRONT
	_borde.grow = true
	_borde.grow_amount = 0.025
	add_child(_flotan)
	_flotan.position.y = ALTO
	var bola := SphereMesh.new()
	bola.radius = 1.0
	bola.height = 1.5
	bola.radial_segments = 9
	bola.rings = 4
	for k in 3:
		var b := _pieza(bola, Color.WHITE, Vector3.ZERO)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.hide()
		_burbujas.append(b)
	add_child(_cuchara)
	_pieza(Efectos.cono(0.05, 0.06, 1.3), Color(0.5, 0.34, 0.2), Vector3(0, 0.6, 0), "", _cuchara)
	_pieza(Efectos.piedra(2), Color(0.45, 0.3, 0.17), Vector3(0, -0.05, 0), "", _cuchara).scale = Vector3.ONE * 0.36
	_reponer()


func _exit_tree() -> void:
	if _cerca:
		Juego.actual.mochila.hide()


## Para probar no faltan ingredientes.
func _reponer() -> void:
	for r: Dictionary in RECETAS:
		for p: Array in r.pasos:
			var faltan := 10 - Mochila.cuantos(p[0])
			if faltan > 0:
				Mochila.agregar(Items.nuevo(p[0], faltan))


func se_puede() -> bool:
	return fase == VACIA or fase == ESPERA


func usar() -> void:
	Juego.actual.mochila.show()


func _modo() -> int:
	return Experimentos.valor(Experimentos.POCIONES, Experimentos.DESAFIO)


func boca() -> Vector3:
	return global_position + Vector3.UP * ALTO


## Si el mago está ahí, trabajando: la cámara se pone arriba.
func cerca() -> bool:
	return _arriba


## El mouse está arriba del caldero.
func encima() -> bool:
	var j := Juego.actual
	if j.cursor_forzado != null:
		return ((j.cursor_forzado as Vector3) - global_position).length() < 1.7
	var m := get_viewport().get_mouse_position()
	var c := j.camara.unproject_position(boca())
	var r := absf(j.camara.unproject_position(boca() + Vector3.RIGHT * BOCA).x - c.x)
	return m.distance_to(c) < r * 1.3


func _candidatas(cosas: Array) -> Array:
	return RECETAS.filter(func(r: Dictionary) -> bool:
		for i in cosas.size():
			if i >= r.pasos.size() or r.pasos[i][0] != cosas[i]:
				return false
		return true)


# --- Echar -------------------------------------------------------------------

## Soltaron algo adentro. Devuelve si lo tomó.
func echar(tipo: String) -> bool:
	var j := Juego.actual
	if not se_puede() or Items.TIPOS[tipo].clase != Items.INGREDIENTE or j.mago.muerto:
		j.mago.negar()
		return false
	var era := _candidatas(adentro)
	var van := _candidatas(adentro + [tipo])
	var nota := 1.0
	if van.is_empty():
		nota = -1.0
	elif not adentro.is_empty() and _modo() == A_TIEMPO:
		var d: float = _t - van[0].pasos[adentro.size()][1] * HERVOR
		nota = 1.0 if absf(d) <= PERFECTO else 0.7 if absf(d) <= BIEN or Opciones.no_falla else 0.0
		_t = d if absf(d) <= BIEN else 0.0  # el hervor sigue su cuenta
	else:
		_t = 0.0
	adentro.append(tipo)
	_notas.append(nota)
	_hervor = 0
	fase = ESPERA
	_caer(tipo, nota)
	if nota <= 0.0:
		_receta = van[0] if not van.is_empty() else era[0] if era.size() == 1 else {"mal": -1}
		_terminar()
	elif adentro.size() == van[0].pasos.size():
		_receta = van[0]
		if _modo() == A_TIEMPO:
			_terminar(HERVOR)
		else:
			_empezar_juego()
	return true


func _caer(tipo: String, nota: float) -> void:
	var j := Juego.actual
	var f := Obrador.figura(tipo, 0.42)
	_flotan.add_child(f)
	var a := adentro.size() * 2.1
	var t := f.create_tween()
	f.position = Vector3(0, 1.6, 0)
	t.tween_property(f, "position", Vector3(cos(a) * 0.62, 0.0, sin(a) * 0.62), 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func() -> void:
		_brinca = 1.0
		_tenir(Items.TIPOS[tipo].color)
		j.efectos.chispas(boca(), Items.TIPOS[tipo].color, 24 if nota >= 1.0 else 10, 5.0, 0.12, Vector3.UP)
		if nota <= 0.0:
			j.efectos.humo(boca(), 16, 1.0, Color(0.12, 0.1, 0.1)))
	j.sonidos.tocar("chof", 1.2, -4.0)
	if nota > 0.0:
		sonar(Conjuro.PERFECTO if nota >= 1.0 else Conjuro.BIEN, adentro.size() - 1)


func _tenir(color: Color, cuanto := 0.55) -> void:
	_color.albedo_color = _color.albedo_color.lerp(color.darkened(0.3), cuanto)


func _vaciar() -> void:
	fase = VACIA
	adentro.clear()
	_notas.clear()
	_revuelve = false
	for b in _burbujas:
		b.hide()
	for c in _flotan.get_children():
		c.queue_free()
	_color.albedo_color = Color(0.12, 0.5, 0.22)


# --- Los otros dos desafíos --------------------------------------------------

func _empezar_juego() -> void:
	fase = JUEGO
	_t = 0.0
	_hervor = 0
	_total = 0.0
	_ang = PI / 2.0
	_cosa = 0
	_queda = 1.0
	_nada = 2.1
	_volcado = 0
	_va = 0
	_pide.clear()
	for k in _receta.pasos.size() + 2:
		_pide.append(Mago.gemas[randi() % Mago.gemas.size()])


## El clic, cuando hay que revolver. Devuelve si era para acá.
func apretar() -> bool:
	if fase != JUEGO or _modo() != REVOLVER:
		return false
	_revuelve = true
	_ang = _angulo_mouse()
	return true


func _angulo_mouse() -> float:
	var j := Juego.actual
	var donde: Variant = j.cursor_forzado
	if donde == null:
		var m := get_viewport().get_mouse_position()
		donde = Plane(Vector3.UP, ALTO).intersects_ray(j.camara.project_ray_origin(m), j.camara.project_ray_normal(m))
	if donde == null:
		return _ang
	return atan2(donde.z - global_position.z, donde.x - global_position.x)


func _revolver(delta: float) -> void:
	if _revuelve and not Juego.actual.agarre_apretado():
		_revuelve = false
	var va := 0.0  # a cuánto va la cuchara
	if _revuelve:
		var a := _angulo_mouse()
		va = clampf(angle_difference(_ang, a) / maxf(delta, 0.001), -14.0, 14.0)
		_ang = a
		_giro += (va - _giro) * (1.0 - exp(-ARRASTRA * delta))
		_total = maxf(_total, 0.001)
	_cuchara.visible = true
	_cuchara.position = Vector3(cos(_ang) * 0.85, ALTO - 0.05, sin(_ang) * 0.85)
	_cuchara.rotation = Vector3(sin(_ang) * 0.4, 0, -cos(_ang) * 0.4)
	var quiere: float = GIROS[_cosa]
	_nada = wrapf(_nada + quiere * delta, -PI, PI)
	var f := _flotan.get_child(_cosa) as Node3D if _cosa < _flotan.get_child_count() else null
	var r := 0.68 * sqrt(clampf(_queda, 0.15, 1.0))  # se la va tragando el medio
	if f != null:
		f.position = f.position.lerp(Vector3(cos(_nada) * r, 0.06, sin(_nada) * r), 1.0 - exp(-12.0 * delta))
		f.scale = Vector3.ONE * (0.45 + 0.9 * _queda)
	if _total == 0.0:  # espera a que agarres la cuchara
		return
	_total += delta
	var va_con := _giro / quiere  # 1, justo con ella
	if va_con > 0.55 and va_con < 1.6:
		_queda -= delta / DESHACE
		_tenir(Items.TIPOS[adentro[_cosa]].color, 1.5 * delta)
		if randf() < delta * 14.0 and f != null:
			Juego.actual.efectos.chispas(f.global_position, Items.TIPOS[adentro[_cosa]].color.lightened(0.3), 2, 2.0, 0.07, Vector3.UP)
	if absf(_giro) > DERRAMA:
		_volcar()
	if _queda <= 0.0:
		if f != null:
			f.hide()
		_brinca = 1.0
		Juego.actual.efectos.chispas(boca(), _color.albedo_color.lightened(0.4), 20, 4.0, 0.12, Vector3.UP)
		sonar(Conjuro.PERFECTO, _cosa)
		_cosa += 1
		_queda = 1.0
		if _cosa < adentro.size():
			var que := _flotan.get_child(_cosa) as Node3D
			_nada = atan2(que.position.z, que.position.x)
		else:
			_notas.assign([maxf(_nota_revuelto(), 0.7 if Opciones.no_falla else 0.0)])
			_terminar()
	elif _total > adentro.size() * 8.0 and not Opciones.no_falla:  # se quemó
		_notas.assign([0.0])
		_terminar()


## De 0 a 1: cuánto tardaste de más, y cuánto volcaste.
func _nota_revuelto() -> float:
	return clampf(1.0 - maxf(0.0, _total - adentro.size() * (DESHACE + 1.1)) / (adentro.size() * 4.0) - 0.15 * _volcado, 0.0, 1.0)


func _volcar() -> void:
	var j := Juego.actual
	_volcado += 1
	_giro *= 0.45
	_brinca = 1.0
	for k in 5:
		var a := _ang + TAU * k / 5.0
		j.efectos.chispas(boca() + Vector3(cos(a), 0, sin(a)) * BOCA, _color.albedo_color.lightened(0.2), 9, 5.0, 0.16, Vector3(cos(a), 0.6, sin(a)))
	j.sonidos.tocar("chof", 0.7, 0.0)
	j.efectos.sacudir(0.12)


func _cuando(i: int) -> float:
	return (i + 2) * HERVOR


## Una de mis teclas, cuando el caldo pide elementos. Devuelve si era para acá.
func tecla(poder: int) -> bool:
	if fase != JUEGO or _modo() != ELEMENTOS or _va >= _pide.size():
		return false
	var d := absf(_t - _cuando(_va))
	if Opciones.no_falla and (poder != _pide[_va] or _t < _cuando(_va) - HERVOR * 0.6):
		Juego.actual.mago.negar()
		return true
	_tocar(0.0 if poder != _pide[_va] else 1.0 if d <= PERFECTO else 0.7 if d <= BIEN or Opciones.no_falla else 0.0)
	return true


func _tocar(nota: float) -> void:
	_notas.append(nota)
	var j := Juego.actual
	_brinca = 1.0
	if nota > 0.0:
		_tenir(Poderes.COLORES[_pide[_va]])
		j.efectos.brote(_pide[_va], boca() + _sitio(_va), 16, 4.0, 0.5, 0.5, Vector3.UP)
		sonar(Conjuro.PERFECTO if nota >= 1.0 else Conjuro.BIEN, _va)
	else:
		j.efectos.humo(boca(), 10, 0.8)
		sonar(Conjuro.MAL, _va)
	_va += 1
	if _va >= _pide.size():
		_terminar()


func _terminar(en := 0.5) -> void:
	fase = SALE
	_sale_en = en


# --- Lo que sale -------------------------------------------------------------

func _salir() -> void:
	var j := Juego.actual
	var media := 0.0
	var peor := 1.0
	for n in _notas:
		media += n / _notas.size()
		peor = minf(peor, n)
	var receta := _receta
	var mal: bool = peor < 0.0 or media < 0.45 or (_modo() == A_TIEMPO and peor <= 0.0)
	_vaciar()
	if mal:
		_arruinar(receta)
		return
	var calidad := 3 if media >= 0.92 else 2 if media >= 0.72 else 1
	_mostrar_salida(receta.sale, ALTO)
	var dice := entregar(receta, calidad)
	if dice != "":
		j.hud.decir(dice, [Color.WHITE, Obrador.COLORES[1], Obrador.COLORES[2]][calidad - 1])


func _arruinar(receta: Dictionary) -> void:
	var j := Juego.actual
	var m := j.mago
	j.efectos.sacudir(0.35)
	if receta.mal == -1:
		j.efectos.explosion(boca(), [Poderes.FUEGO, Poderes.FUEGO, Poderes.FUEGO], 2.5, 3.2)
		j.sonidos.tocar("golpe", 0.5, 2.0)
		if Opciones.castiga:
			m.recibir(25.0, (m.global_position - global_position).normalized() * 11.0 + Vector3.UP * 5.0, 0, 1.5, Poderes.FUEGO, 1.0, 0.0)
		return
	var color: Color = Males.COLORES[Males.LISTA[receta.mal].clase]
	j.efectos.humo(boca(), 30, 1.8, color.darkened(0.45))
	j.efectos.onda(boca(), color, 3.0, 0.5, 0.4)
	j.sonidos.tocar("puf", 0.6, 2.0)
	if Opciones.castiga:
		m.poner_mal(receta.mal, Males.DURA)


# --- Cada cuadro -------------------------------------------------------------

func _process(delta: float) -> void:
	super(delta)
	var j := Juego.actual
	var lejos := ((j.mago.global_position - global_position) * Vector3(1, 0, 1)).length()
	var cerca := lejos < SE_VA - 1.0 and not j.mago.muerto
	if cerca != _cerca:  # al llegar se abre lo que llevás
		_cerca = cerca
		j.mochila.visible = cerca
	_arriba = cerca and lejos < (4.4 if _arriba else 3.7)
	if fase != VACIA and (lejos > SE_VA or j.mago.muerto):
		_vaciar()
		j.efectos.humo(boca(), 10, 0.7)
	_contorno()
	_brinca = maxf(0.0, _brinca - delta * 4.0)
	_caldo.position.y = 1.075 + sin(Time.get_ticks_msec() * 0.004) * 0.006 + _brinca * 0.03
	_caldo.rotation.y = 0.0
	_giro *= exp(-FRENA * delta * (1.0 if fase == JUEGO else 5.0))
	_fase = wrapf(_fase + _giro * delta, -PI, PI)
	_sopa.set_shader_parameter("color", _color.albedo_color)
	_sopa.set_shader_parameter("fase", _fase)
	_sopa.set_shader_parameter("fuerza", clampf(_giro / 6.0, -1.0, 1.0))
	for k in _flotan.get_child_count():
		var f := _flotan.get_child(k) as Node3D
		f.rotation.z = sin(Time.get_ticks_msec() * 0.003 + k) * 0.25
		if fase == JUEGO and _modo() == REVOLVER and k != _cosa:  # lo demás lo lleva el caldo
			f.position = f.position.rotated(Vector3.UP, -_giro * delta)
	_cuchara.visible = false
	for b in _burbujas:
		b.visible = false
	match fase:
		ESPERA:
			_t += delta
			if _modo() == A_TIEMPO:
				_hervir()
				var tarde := 0
				for r: Dictionary in _candidatas(adentro):
					tarde = maxi(tarde, r.pasos[adentro.size()][1])
				if _t > (tarde + 1.6) * HERVOR and not Opciones.no_falla:  # se pasó
					_receta = _candidatas(adentro)[0]
					_notas.append(0.0)
					_terminar()
		JUEGO:
			if _modo() == REVOLVER:
				_revolver(delta)
			else:
				_t += delta
				if _t > _cuando(_va):
					if Opciones.no_falla:
						_t = _cuando(_va)
					elif _t > _cuando(_va) + BIEN:
						_tocar(0.0)
				if fase == JUEGO:
					_hervir()
		SALE:
			_sale_en -= delta
			if _sale_en <= 0.0:
				_salir()


## El hervor: una burbuja que se hincha y revienta justo en el momento. Si el caldo pide elementos, hay
## una por cada uno, con su signo, y se van hinchando de a una.
func _hervir() -> void:
	var n := int(_t / HERVOR)
	if fase == JUEGO:
		for k in _burbujas.size():
			if _va + k < _pide.size():
				_hinchar(k, 1.0 - (_cuando(_va + k) - _t) / (HERVOR * 2.2), _sitio(_va + k), Poderes.COLORES[_pide[_va + k]])
	else:
		_hinchar(0, fposmod(_t, HERVOR) / HERVOR, Vector3.ZERO, _color.albedo_color.lightened(0.45))
	if n > _hervor:
		_hervor = n
		_brinca = maxf(_brinca, 0.7)
		Juego.actual.sonidos.tocar("latido", 1.1, -2.0)
		if fase == ESPERA:
			Juego.actual.efectos.chispas(boca(), _color.albedo_color.lightened(0.4), 14, 3.5, 0.12, Vector3.UP)


func _sitio(i: int) -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, i * 2.2) * 0.62


func _hinchar(k: int, va: float, donde: Vector3, color: Color) -> void:
	va = clampf(va, 0.0, 1.0)
	var b := _burbujas[k]
	var tam := 0.1 + 0.34 * va * va + 0.05 * _brinca
	b.visible = true
	b.position = donde + Vector3.UP * ALTO
	b.scale = Vector3(tam, tam * 0.8, tam)
	(b.material_override as StandardMaterial3D).albedo_color = color.darkened(0.45).lerp(color.lightened(0.35), smoothstep(0.8, 1.0, va))


## Se marca cuando llevás algo que va ahí, y más cuando lo tenés encima.
func _contorno() -> void:
	var llevo := Juego.actual.mochila._llevo
	var va: bool = not llevo.is_empty() and Items.de(llevo).clase == Items.INGREDIENTE
	var arriba := encima()
	var hay := se_puede() and (va or arriba)
	if hay:
		_borde.albedo_color = Color(1.0, 0.93, 0.72) if arriba else Color(0.62, 0.56, 0.42)
	for m in _pintado:
		m.material_overlay = _borde if hay else null


# --- La receta ---------------------------------------------------------------

func dibujar(h: Hud) -> void:
	if not _cerca:
		return
	var j := Juego.actual
	var hoja := Rect2(76, 190, 330, 20 + RECETAS.size() * 46)
	h.draw_rect(hoja, PAPEL)
	h.draw_rect(hoja, Color(0.45, 0.36, 0.24), false, 3.0)
	var siguen := _candidatas(adentro)
	for i in RECETAS.size():
		var r: Dictionary = RECETAS[i]
		var va: bool = r in siguen
		var alfa := 1.0 if va else 0.22
		var y := hoja.position.y + 33.0 + i * 46.0
		if i > 0:
			h.draw_line(Vector2(hoja.position.x + 10, y - 23), Vector2(hoja.end.x - 10, y - 23), Color(TINTA, 0.18), 1.0)
		var x := hoja.position.x + 26.0
		for k in r.pasos.size():
			if _modo() == A_TIEMPO:
				for n: int in r.pasos[k][1]:
					h.draw_circle(Vector2(x, y), 4.6, Color(TINTA, alfa))
					if not (va and (k < adentro.size() or (k == adentro.size() and fase == ESPERA and n < _hervor))):
						h.draw_circle(Vector2(x, y), 3.0, Color(PAPEL, alfa))
					x += 13.0
				x += 8.0 if k > 0 else 0.0
			if va and k < adentro.size():
				h.draw_circle(Vector2(x + 2, y), 18.0, Color(0.36, 0.5, 0.22, 0.55))
			j.mochila.iconos.dibujar(h, r.pasos[k][0], Rect2(x - 15, y - 17, 34, 34), false, alfa)
			x += 31.0
		j.mochila.iconos.dibujar(h, r.sale, Rect2(hoja.end.x - 46, y - 19, 38, 38), false, alfa)
	if fase == JUEGO and _modo() == ELEMENTOS:
		for k in range(_burbujas.size() - 1, -1, -1):
			if _burbujas[k].visible:
				var b := _burbujas[k]
				Barra.signo(h, j.camara.unproject_position(b.global_position + Vector3.UP * b.scale.y), 12.0 + 46.0 * b.scale.x, _pide[_va + k], Color.WHITE if k == 0 else Color(1, 1, 1, 0.75), 2.0 + 5.0 * b.scale.x, true)
