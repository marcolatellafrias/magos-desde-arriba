class_name RuinaVida
extends Ruina
## Lo que comparten los altares para revivir: el caído que se rehace de a pedazos, la sangre y cómo
## termina. Son de una sola magia: sirve cualquier elemento, solo o entre varios. Hay un solo altar en la
## arena; qué diagrama tiene se cambia con una perilla:
##   AltarMano       el sello lo dibujás vos con el mouse: a la vista, de memoria, en espejo o girando
##   AltarPoligonos  triángulo, cuadrado, pentágono: cada vuelta dura lo mismo
##   AltarCamino     elegís por dónde va la llama: cada línea, una sola vez
## **El tiempo es la sangre**, en todos: está en el canal del borde, se escurre desde que empezás, y
## cuando se acaba el caído vuelve como haya quedado (ver Mago.resucitar). La carne agrega sangre.

enum { MANO, MEMORIA, ESPEJO, GIRA, POLIGONOS, CAMINO }
const LUGAR := Vector3(0, 0, 13.5)
const MINIMO := 0.15  # antes de esto no hay a quién traer
const CARNES := 3
const RONDAS := 3  # figuras seguidas, las que las tienen
const VELAS := 6
const CERA := Color(0.86, 0.82, 0.7)
const TIZA := Sello.TIZA
const SANGRE := Sello.SANGRE
const GRANDE := 5.2  # el radio del dibujo

var ofrendas := 0
var ronda := 0
var _queda := 0.0  # segundos, los que van contra el tiempo
var _plazo := 1.0
var _arranca := 1.0  # con qué parte de la sangre se empieza
var _pulso := 0.0
var _canal: ShaderMaterial
var _llama: Hoguera
var _velitas: Array[Hoguera] = []
var _pedazos: Array[Node3D] = []  # en el orden en que aparecen
var _cuerpo: Node3D
var _tunica: MeshInstance3D
var _gorro: MeshInstance3D
var _carnes: Array[Node3D] = []


static func crear(cual: int) -> RuinaVida:
	var r: RuinaVida = AltarPoligonos.new() if cual == POLIGONOS else AltarCamino.new() if cual == CAMINO else AltarMano.new()
	r.forma = cual
	r.radio = 6.9
	r.position = LUGAR
	return r


func nombre() -> String:
	return Experimentos.LISTA[Experimentos.REVIVIR].perillas[Experimentos.ALTAR][1][forma][0]


func radios() -> Array:
	return [radio]


func sin_apuro() -> bool:
	return false


func _componer() -> void:
	pass


# --- A quién, y cómo termina -----------------------------------------------------

func caido() -> Mago:
	for m: Mago in Juego.actual.magos.values():
		if m.espera_vida:
			return m
	return null


func puede() -> bool:
	return caido() != null


func avance() -> float:
	return 0.0


## Cuánta sangre queda, de 0 a 1.
func _sangre() -> float:
	return clampf(_queda / _plazo, 0.0, 1.0) if estado == SUENA else _arranca


func se_puede_cortar() -> bool:
	return estado == SUENA and avance() >= MINIMO


## Qué hay que hacer para cortarlo ahí.
func como_cortar() -> String:
	return "Clic: traerlo así"


## Si la cámara se pone arriba, para verlo de frente.
func de_frente() -> bool:
	return estado in [ESPERA, SUENA] and puede() and Experimentos.valor(Experimentos.REVIVIR, Experimentos.CAMARA) == 0 and adentro(Juego.actual.mago)


## Adónde va lo que dice la pantalla: al costado, para no tapar el dibujo.
func donde_texto() -> Vector3:
	return global_position + Vector3(-9.4, 0, -5.0) if de_frente() else donde_cuerpo() + Vector3(-4.0, 1.2, 1.6)


func donde_cuerpo() -> Vector3:
	return global_position + Vector3(0, 0, -7.7)


func decidir(quien: int, d: Array) -> void:
	match d[0]:
		"corta":
			if se_puede_cortar():
				_abrir()
		"empieza":
			if estado == ESPERA and puede():
				contar(["empieza", quien, Opciones.no_falla])


func _abrir() -> void:
	_traer(avance())


## Se acabó la sangre: vuelve como haya quedado, si alcanza.
func _vencio() -> void:
	if avance() >= MINIMO:
		_abrir()
	else:
		contar(["sella"])


func _traer(cuanto: float) -> void:
	var m := caido()
	if m == null:
		contar(["sella"])
		return
	contar(["abre"])
	contar(["trae", m.quien, clampf(cuanto, 0.0, 1.0)])


func suceder(d: Array) -> void:
	var j := Juego.actual
	match d[0]:
		"empieza":
			ronda = 0
			_queda = _plazo * _arranca
		"nueva":
			ofrendas = 0 if estado == ABIERTA else ofrendas
			ronda = 0
		"ofrenda":
			ofrendas = d[1]
			_componer()
			_vestir()
			j.sonidos.tocar("necro", 1.3, -5.0)
			j.efectos.sangrar(donde_cuerpo() + Vector3.UP * 0.4, Vector3.UP * 3.0, 8)
			j.efectos.brote(Poderes.FUEGO, donde_cuerpo() + Vector3.UP * 0.6, 16, 3.0, 0.5, 0.6)
			return
		"trae":
			j.efectos.brote(Poderes.VIDA, donde_cuerpo() + Vector3.UP, 70, 8.0, 1.0, 1.2)
			if j.magos.has(d[1]):
				j.magos[d[1]].resucitar(d[2], donde_cuerpo() + Vector3(0, 0.1, 1.2))
			return
		"sella":
			j.efectos.sangrar(donde_cuerpo() + Vector3.UP * 1.4, Vector3.UP * 5.0, 20)
	super(d)


func _process(delta: float) -> void:
	super(delta)
	if Red.manda() and estado == ESPERA and ofrendas < CARNES:
		for t: Tirado in Juego.actual.tirados.values():
			if t.item.t == "carne" and t._t > 0.7 and ((t.global_position - global_position) * Vector3(1, 0, 1)).length() < radio:
				Red.mundo("tomado", [t.numero, 0])
				contar(["ofrenda", ofrendas + 1])
				break


func _al_abrir(_medio: Vector3) -> void:
	Juego.actual.sonidos.tocar("vida", 0.8, 0.0)


func _terminada() -> bool:
	return true


## Se escurre, y se oye el corazón: cuando queda poca, más rápido. Acá siempre corre, aunque no se pueda
## fallar: sin eso no hay apuro.
func _gastar(delta: float) -> void:
	_queda = maxf(0.0, _queda - delta)
	_pulso -= delta
	if _pulso <= 0.0:
		_pulso = lerpf(0.42, 1.1, _sangre())
		Juego.actual.sonidos.tocar("latido", lerpf(0.95, 0.7, _sangre()), lerpf(-4.0, -13.0, _sangre()))
	if _queda <= 0.0 and Red.manda():
		_vencio()


# --- Cómo se ve ------------------------------------------------------------------

## Una línea del dibujo: tiza, que se llena de sangre con "va".
func _tinta(linea: PackedVector2Array, ancho: float, alto := 0.06) -> ShaderMaterial:
	var m := _pieza(Sello.tira(linea, ancho), Color.WHITE, Vector3.UP * alto, _vestido)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := Pesebre.tallado(CUALQUIERA)
	mat.set_shader_parameter("tono", SANGRE)
	mat.set_shader_parameter("hueco", TIZA)
	m.material_override = mat
	return mat


## Una marca redonda, donde se encuentran las líneas.
func _punto(donde: Vector2, r := 0.26) -> StandardMaterial3D:
	var m := _pieza(_redondo(r, 0.03, 12), CERA.darkened(0.25), Vector3(donde.x, 0.075, donde.y), _vestido)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat: StandardMaterial3D = m.material_override
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


static func esquina(k: float, de: int, r: float) -> Vector2:
	return Vector2.from_angle(-PI / 2.0 + TAU * k / de) * r


func _armar() -> void:
	_pieza(_redondo(radio, 0.05, 40), Color(0.15, 0.15, 0.165), Vector3(0, 0.02, 0))
	var borde := _pieza(Sello.tira(Sello._arco(Vector2.ZERO, radio - 0.42, -90, 270, 72), 0.5), Color.WHITE, Vector3.UP * 0.055)
	borde.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_canal = Pesebre.tallado(CUALQUIERA)
	_canal.set_shader_parameter("tono", SANGRE)
	_canal.set_shader_parameter("hueco", Color(0.05, 0.045, 0.045))
	borde.material_override = _canal
	for k in VELAS:
		var a := -PI / 2.0 + TAU * (k + 0.5) / VELAS
		var donde := Vector3(cos(a), 0, sin(a)) * (radio + 0.35)
		var alto := 0.3 + 0.12 * ((k * 5) % 3)
		_pieza(Efectos.cono(0.2, 0.17, 0.05), CERA.darkened(0.25), donde + Vector3.UP * 0.05)
		_pieza(Efectos.cono(0.12, 0.11, alto), CERA, donde + Vector3.UP * alto / 2.0)
		var llama := Hoguera.de(Poderes.FUEGO, 0.36)
		llama.position = donde + Vector3.UP * (alto + 0.06)
		add_child(llama)
		_velitas.append(llama)
	_llama = Hoguera.de(Poderes.FUEGO, 0.5)
	add_child(_llama)
	_armar_cuerpo()
	for k in CARNES:
		var c := Items.modelo("carne")
		c.position = Vector3(-0.9 + 0.9 * k, 0.2, 7.5 + 0.15 * (k % 2))
		c.scale = Vector3.ONE * 0.8
		add_child(c)
		_carnes.append(c)


func _vestir() -> void:
	if _vestido != null:
		_vestido.queue_free()
	_vestido = Node3D.new()
	add_child(_vestido)


func _mostrar(_delta: float) -> void:
	for v in _velitas:
		v.prender(estado != SELLADA and puede())
	_canal.set_shader_parameter("va", _sangre() if puede() and estado in [ESPERA, SUENA] else 0.0)
	_mostrar_cuerpo()


# --- El que se rehace --------------------------------------------------------

func _armar_cuerpo() -> void:
	_cuerpo = Node3D.new()
	add_child(_cuerpo)
	var hueso := Color(0.88, 0.84, 0.72)
	var carne := Color(0.62, 0.13, 0.12)
	var piel := Color(0.86, 0.66, 0.52)
	_pedazo([[Efectos.cono(0.05, 0.05, 0.75), hueso, Vector3(0, 1.1, 0)], [Efectos.caja(Vector3(0.36, 0.14, 0.2)), hueso, Vector3(0, 0.78, 0)]])
	var costillas := []
	for k in 4:
		costillas.append([Efectos.caja(Vector3(0.46 - 0.04 * k, 0.05, 0.28)), hueso, Vector3(0, 1.42 - 0.12 * k, 0)])
	_pedazo(costillas)
	_pedazo([[Efectos.caja(Vector3(0.3, 0.32, 0.3)), hueso, Vector3(0, 1.72, 0)], [Efectos.caja(Vector3(0.08, 0.09, 0.03)), Color(0.05, 0.04, 0.05), Vector3(-0.07, 1.74, 0.15)], [Efectos.caja(Vector3(0.08, 0.09, 0.03)), Color(0.05, 0.04, 0.05), Vector3(0.07, 1.74, 0.15)]])
	_pedazo([[Efectos.cono(0.05, 0.06, 0.75), hueso, Vector3(-0.14, 0.38, 0)], [Efectos.cono(0.05, 0.06, 0.75), hueso, Vector3(0.14, 0.38, 0)]])
	_pedazo([[Efectos.cono(0.04, 0.05, 0.7), hueso, Vector3(-0.36, 1.1, 0)], [Efectos.cono(0.04, 0.05, 0.7), hueso, Vector3(0.36, 1.1, 0)]])
	_pedazo([[Efectos.caja(Vector3(0.14, 0.16, 0.14)), Color(1.0, 0.1, 0.1), Vector3(0.06, 1.3, 0.12)]])
	_pedazo([[Efectos.cono(0.22, 0.28, 0.7), carne, Vector3(0, 1.15, 0)]])
	_pedazo([[Efectos.cono(0.08, 0.12, 0.78), carne, Vector3(-0.14, 0.4, 0)], [Efectos.cono(0.08, 0.12, 0.78), carne, Vector3(0.14, 0.4, 0)]])
	_pedazo([[Efectos.cono(0.07, 0.1, 0.72), carne, Vector3(-0.36, 1.1, 0)], [Efectos.cono(0.07, 0.1, 0.72), carne, Vector3(0.36, 1.1, 0)]])
	_pedazo([[Efectos.caja(Vector3(0.34, 0.37, 0.34)), piel, Vector3(0, 1.73, 0)], [Efectos.caja(Vector3(0.06, 0.06, 0.03)), Color(0.05, 0.04, 0.05), Vector3(-0.08, 1.77, 0.17)], [Efectos.caja(Vector3(0.06, 0.06, 0.03)), Color(0.05, 0.04, 0.05), Vector3(0.08, 1.77, 0.17)]])
	_pedazo([[Efectos.cono(0.48, 0.24, 1.35), Color.WHITE, Vector3(0, 0.78, 0)]])
	_pedazo([[Efectos.cono(0.4, 0.38, 0.05), Color.WHITE, Vector3(0, 1.93, 0)], [Efectos.cono(0.24, 0.02, 0.6), Color.WHITE, Vector3(0, 2.2, 0)], [Efectos.cono(0.02, 0.15, 0.4), Color(0.85, 0.85, 0.85), Vector3(0, 1.45, 0.16)]])
	_tunica = _pedazos[-2].get_child(0)
	_gorro = _pedazos[-1].get_child(1)


func _pedazo(cosas: Array) -> void:
	var n := Node3D.new()
	for c: Array in cosas:
		_pieza(c[0], c[1], c[2], n)
	n.scale = Vector3.ONE * 0.01
	_cuerpo.add_child(n)
	_pedazos.append(n)


func _mostrar_cuerpo() -> void:
	var ahora := Time.get_ticks_msec() * 0.001
	var m := caido()
	for k in CARNES:
		_carnes[k].visible = estado != ABIERTA and k < ofrendas
	_cuerpo.visible = estado == SUENA
	_cuerpo.position = Vector3(1.15, 0.5 + 0.06 * sin(ahora * 2.0), -7.7)  # acostado boca arriba, del lado de afuera
	_cuerpo.rotation = Vector3(-PI / 2.0, PI / 2.0, 0)
	if m != null:
		(_tunica.material_override as StandardMaterial3D).albedo_color = m._tunica
		(_gorro.material_override as StandardMaterial3D).albedo_color = m._tunica.lightened(0.1)
	var hechos := avance() * _pedazos.size()
	for k in _pedazos.size():
		_pedazos[k].scale = _pedazos[k].scale.lerp(Vector3.ONE * (1.0 if hechos >= k + 1 and estado == SUENA else 0.01), 0.25)
