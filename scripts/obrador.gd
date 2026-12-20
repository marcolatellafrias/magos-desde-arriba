class_name Obrador
extends Estacion
## El caldero y el yunque sin ventana (ramas Pociones y Herrería): todo pasa en el mundo, y lo hace uno
## solo. Alrededor hay muestras sobre tocones; con un clic se usan. El ritmo es un aro en el piso.
##   Caldero  cada muestra es un ingrediente. El que tirás trae su ritmo, y mientras tanto se achican los
##            que no van con lo que ya hay adentro. Cuando la mezcla es una receta, sale.
##   Yunque   cada muestra es algo para hacer. Lo elegís y se forja de corrido, un ingrediente atrás de otro.
## Los materiales son gratis, para probar.

const ZONA := 1.55  # el aro que hay que esperar
const PASO := 0.62  # cuánto se achica por pulso
const LEJOS := 3.1  # las muestras
const SE_VA := 5.5
const COLORES := [Color(1, 0.3, 0.25), Color(0.6, 0.85, 1.0), Color(1, 0.9, 0.45)]  # mal, bien, perfecto

var faena: Faena
var olla: Array[String] = []
var muestras: Array[Muestra] = []
var _hechas: Array[Dictionary] = []  # las notas de los ingredientes anteriores
var _receta := {}
var _aros := ImmediateMesh.new()
var _golpe := 0.0
var _ultima := 0
var _volando := false
var _pieza_en := Node3D.new()  # lo que está arriba del yunque
var _puesta := ""


## Algo que se elige, sobre su tocón.
class Muestra extends Usable:
	var tipo := ""
	var receta := {}  # en el yunque
	var obrador: Obrador
	var sirve := true
	var _cosa: Node3D
	var _tinte := StandardMaterial3D.new()

	func _ready() -> void:
		alcance = 5.0
		blanco = 0.75
		_pieza(Efectos.cono(0.34, 0.3, 0.45), Color(0.33, 0.22, 0.14), Vector3(0, 0.22, 0))
		_pieza(Efectos.cono(0.3, 0.3, 0.02), Color(0.5, 0.37, 0.24), Vector3(0, 0.46, 0))
		_tinte.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_tinte.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tinte.albedo_color = Color(0, 0, 0, 0)
		_cosa = Obrador.figura(tipo, 1.5 if Items.TIPOS[tipo].clase == Items.BASTON else 0.75, _tinte)
		_cosa.position.y = 0.5
		add_child(_cosa)

	func usar() -> void:
		obrador.elegir(self)

	func _process(delta: float) -> void:
		var tam := (1.2 if marcado > 0.0 else 1.0) if sirve else 0.55
		_cosa.scale = _cosa.scale.lerp(Vector3.ONE * tam, minf(1.0, 10.0 * delta))
		_tinte.albedo_color = _tinte.albedo_color.lerp(Color(1, 0.95, 0.8, 0.25 * marcado) if sirve else Color(0, 0, 0, 0.65), minf(1.0, 10.0 * delta))


## El modelo de un ítem, apoyado en el piso y de ese largo.
static func figura(tipo: String, largo: float, encima: Material = null) -> Node3D:
	var m := Items.modelo(tipo)
	var afuera := Node3D.new()
	var res := Node3D.new()
	res.add_child(m)
	var caja := Iconos.medir(res)
	var talla := largo / maxf(caja.size.x, maxf(caja.size.y, caja.size.z))
	res.scale = Vector3.ONE * talla
	m.position = -caja.get_center() + Vector3.UP * caja.size.y / 2.0
	if encima != null:
		for malla: MeshInstance3D in res.find_children("*", "MeshInstance3D", true, false):
			malla.material_overlay = encima
	afuera.add_child(res)
	return afuera


func _ready() -> void:
	super()
	titulo = ""
	_pieza(Efectos.cono(2.3, 2.3, 0.06), Color(0.2, 0.2, 0.215), Vector3(0, 0.02, 0))
	var aro := MeshInstance3D.new()
	aro.mesh = _aros
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	aro.material_override = mat
	aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aro.position.y = 0.09
	add_child(aro)
	_pieza_en.position = Vector3(0.05, 0.97, 0)
	add_child(_pieza_en)
	var cuales := []  # [tipo, receta]
	if cual == "caldero":
		var vistos := {}
		for r: Dictionary in Items.RECETAS.caldero:
			for t: String in r.lleva:
				vistos[t] = true
		for t: String in vistos:
			cuales.append([t, {}])
	else:
		for r: Dictionary in Items.RECETAS.yunque:
			cuales.append([Mochila.puesto.baston.get("t", "baston0") if r.sale == "mejora" else r.sale, r])
	for k in cuales.size():
		var a := lerpf(-PI * 1.04, PI * 0.04, k / (cuales.size() - 1.0))
		var m := Muestra.new()
		m.tipo = cuales[k][0]
		m.receta = cuales[k][1]
		m.obrador = self
		m.position = Vector3(cos(a), 0, sin(a)) * LEJOS
		add_child(m)
		muestras.append(m)


func _exit_tree() -> void:
	if Juego.actual.obrador == self:
		Juego.actual.obrador = null


func se_puede() -> bool:
	return false  # se usa por las muestras


## Lo que dice el cuadrito de una muestra.
func cuenta(m: Muestra) -> String:
	if m.receta.is_empty():
		return Items.TIPOS[m.tipo].dice
	var lleva := ", ".join(m.receta.lleva.keys().map(func(t: String) -> String: return "%s x%d" % [Items.TIPOS[t].nombre, m.receta.lleva[t]]))
	return ("Uno a tres puntos más." if m.receta.sale == "mejora" else Items.TIPOS[m.tipo].dice) + "\n" + lleva


## Las recetas en las que entra todo eso.
func _recetas_con(cosas: Array) -> Array:
	return Items.RECETAS[cual].filter(func(r: Dictionary) -> bool:
		return cosas.all(func(t: String) -> bool: return cosas.count(t) <= r.lleva.get(t, 0)))


func _al_tope(r: Dictionary) -> bool:
	return r.sale == "mejora" and (Mochila.puesto.baston.is_empty() or Mochila.puesto.baston.get("m", 0) >= Items.MEJORA_MAXIMA)


func elegir(m: Muestra) -> void:
	var j := Juego.actual
	if faena != null or _volando:
		return
	if not m.sirve:
		j.mago.negar()
		return
	j.mago.destino = j.mago.global_position
	if cual == "yunque":
		_receta = m.receta
		_empezar(_receta.lleva)
		return
	olla.append(m.tipo)
	_volando = true
	var f := Obrador.figura(m.tipo, 0.6)
	add_child(f)
	f.position = m.position + Vector3.UP * 0.6
	var medio := (m.position + Vector3.UP) / 2.0 + Vector3.UP * 1.8
	var t := create_tween()
	t.tween_method(func(u: float) -> void:
		f.position = (m.position + Vector3.UP * 0.6).lerp(medio, u).lerp(medio.lerp(Vector3.UP, u), u)
		f.rotation.x = u * 7.0, 0.0, 1.0, 0.45)
	t.tween_callback(func() -> void:
		f.queue_free()
		_volando = false
		j.efectos.chispas(global_position + Vector3.UP * 1.5, Items.TIPOS[m.tipo].color, 12, 4.0, 0.1, Vector3.UP)
		j.sonidos.tocar("chof", 1.3, -8.0)
		_empezar({m.tipo: 1}))


func _empezar(lleva: Dictionary) -> void:
	faena = Faena.new(cual, lleva)
	faena.nota.connect(_al_tocar)
	faena.termino.connect(_al_terminar)
	faena.pulso.connect(func(fuerte: bool) -> void: Juego.actual.sonidos.tocar("latido", 1.0 if fuerte else 1.4, -3.0 if fuerte else -13.0))


func _al_tocar(calidad: int, i: int) -> void:
	_golpe = 1.0
	_ultima = calidad
	var lugar: int = faena.notas[i].cual
	latir(calidad, Items.TIPOS[faena.ingredientes[lugar]].color)
	sonar(calidad, lugar + maxi(0, olla.size() - 1))


func _al_terminar(_calidad: int) -> void:
	_hechas.append_array(faena.notas)
	faena = null
	if cual == "caldero":
		var listas := _recetas_con(olla).filter(func(r: Dictionary) -> bool: return r.lleva.values().reduce(func(a: int, b: int) -> int: return a + b) == olla.size())
		if listas.is_empty():
			return  # falta algo
		_receta = listas[0]
	var salio := Faena.calidad_de(_hechas)
	_vaciar()
	if salio > 0:
		var que: String = Mochila.puesto.baston.t if _receta.sale == "mejora" else _receta.sale
		_mostrar_salida(que)
	var dice := entregar(_receta, salio)
	if dice != "":
		Juego.actual.hud.decir(dice, [Color.WHITE, COLORES[1], COLORES[2]][salio - 1])


func _vaciar() -> void:
	olla.clear()
	_hechas.clear()
	faena = null


func _process(delta: float) -> void:
	super(delta)
	var j := Juego.actual
	_golpe = maxf(0.0, _golpe - delta * 4.0)
	if (faena != null or not olla.is_empty()) and not _volando:
		if j.mago.muerto or j.mago.caido > 0.0 or ((j.mago.global_position - global_position) * Vector3(1, 0, 1)).length() > SE_VA:
			_vaciar()  # lo dejaste
			j.efectos.humo(global_position + Vector3.UP * 1.5, 10, 0.7)
			j.sonidos.tocar("puf", 0.8, -6.0)
	if faena != null:
		faena.no_falla = Opciones.no_falla
		faena.avanzar(delta)
	for m in muestras:
		m.sirve = not _al_tope(m.receta) if cual == "yunque" else not _recetas_con(olla + [m.tipo]).is_empty()
		if cual == "yunque" and faena != null:
			m.sirve = m.receta == _receta
	if cual == "yunque":
		_mostrar_pieza()
	_dibujar_aros()


## El ingrediente de turno, al rojo: cuanto más cerca del golpe, más caliente.
func _mostrar_pieza() -> void:
	var tipo := ""
	var calor := 0.0
	if faena != null:
		var n: Dictionary = faena.notas[mini(faena.va, faena.notas.size() - 1)]
		tipo = faena.ingredientes[n.cual]
		calor = clampf(1.0 - absf(n.t - faena.ahora()) * 0.8, 0.0, 1.0)
	if tipo != _puesta:
		_puesta = tipo
		for c in _pieza_en.get_children():
			c.queue_free()
		if tipo != "":
			var tinte := StandardMaterial3D.new()
			tinte.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tinte.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_pieza_en.add_child(Obrador.figura(tipo, 0.7, tinte))
			_pieza_en.set_meta("tinte", tinte)
	if tipo != "":
		(_pieza_en.get_meta("tinte") as StandardMaterial3D).albedo_color = Color(1.0, 0.25 + 0.45 * calor, 0.05 + 0.2 * calor, 0.2 + 0.6 * calor)


func _aro(r0: float, r1: float, color: Color) -> void:
	color = color.srgb_to_linear()
	for k in 64:
		var a := Vector3(cos(TAU * k / 64.0), 0, sin(TAU * k / 64.0))
		var b := Vector3(cos(TAU * (k + 1) / 64.0), 0, sin(TAU * (k + 1) / 64.0))
		for p: Vector3 in [a * r0, a * r1, b * r1, a * r0, b * r1, b * r0]:
			_aros.surface_set_color(color)
			_aros.surface_add_vertex(p)


## El aro quieto es cuándo; los que se cierran son las notas. Lo que se mantiene es una franja gruesa.
func _dibujar_aros() -> void:
	_aros.clear_surfaces()
	if faena == null:
		return
	_aros.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var ahora := faena.ahora()
	var i := mini(faena.va, faena.notas.size() - 1)
	var cerca: bool = faena.va < faena.notas.size() and absf(faena.notas[i].t - ahora) <= Conjuro.MARGEN_BIEN
	var ancho := Conjuro.MARGEN_BIEN * PASO
	_aro(ZONA - ancho, ZONA + ancho, Color(0.95, 0.85, 0.6, 0.5 if cerca else 0.22))
	if _golpe > 0.0:
		var r := ZONA + (1.0 - _golpe) * 0.5
		_aro(r, r + 0.12 * _golpe, Color(COLORES[_ultima], _golpe))
	for k in range(i, mini(i + 3, faena.notas.size())):
		var n: Dictionary = faena.notas[k]
		var f: float = n.t - ahora
		if n.fue != -1 or f > 2.6:
			continue
		var r := ZONA + maxf(f, -Conjuro.MARGEN_BIEN) * PASO
		var ve := clampf((2.6 - f) * 1.5, 0.0, 1.0) * (1.0 if k == i else 0.6)
		if n.que == Conjuro.SOLTAR:
			var desde := ZONA + maxf(0.0, faena.notas[k - 1].t - ahora) * PASO
			if r > desde:
				_aro(desde, r, Color(0.6, 1.0, 0.75, 0.3 * ve))
		_aro(r - 0.035, r + 0.035, Color(1, 1, 1, ve) if n.que == Conjuro.TOCAR else Color(0.6, 1.0, 0.75, ve))
	_aros.surface_end()
