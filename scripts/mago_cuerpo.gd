class_name MagoCuerpo
extends Cuerpo
## El cuerpo del mago: malla low poly, túnica y capa de tela, y cómo la magia lo levanta del piso.
## `cadenas` dice cuánto: 1 le mueve la ropa, 2 lo despega, 3 lo sienta en el aire,
## 4 lo desata y 5 lo asciende (lo que se ve alrededor está en Ascenso).

## Cómo se viste cada jugador: túnica, capa, forro, ribete, barba, y sus formas.
const ASPECTOS := [
	{"tunica": Color(0.4, 0.36, 0.72), "capa": Color(0.25, 0.23, 0.52), "forro": Color(0.62, 0.13, 0.2), "ribete": Color(0.85, 0.64, 0.24),
		"barba": Color(0.88, 0.88, 0.92), "trenzas": false, "gorro": 1.0, "ala": 1.0},
	{"tunica": Color(0.34, 0.6, 0.34), "capa": Color(0.42, 0.27, 0.16), "forro": Color(0.85, 0.6, 0.2), "ribete": Color(0.78, 0.8, 0.84),
		"barba": Color(0.8, 0.34, 0.12), "trenzas": true, "gorro": 0.6, "ala": 1.22},
	{"tunica": Color(0.66, 0.2, 0.2), "capa": Color(0.2, 0.17, 0.2), "forro": Color(0.7, 0.7, 0.72), "ribete": Color(0.85, 0.64, 0.24),
		"barba": Color(0.2, 0.17, 0.18), "trenzas": false, "gorro": 1.25, "ala": 0.85},
	{"tunica": Color(0.8, 0.74, 0.6), "capa": Color(0.2, 0.5, 0.55), "forro": Color(0.95, 0.9, 0.75), "ribete": Color(0.6, 0.4, 0.75),
		"barba": Color(0.55, 0.42, 0.28), "trenzas": true, "gorro": 0.85, "ala": 1.1}]
## Cómo marca el ritmo. Se cambia con la B y queda en Opciones.
enum { QUIETO, BASTON, PALMAS, DIRECTOR, RESPIRA }
const GESTOS := [["Como siempre", "estira los brazos al tocar"], ["Bastón", "lo levanta, y cae justo en la nota"],
	["Palmas", "los brazos se cierran y chocan en la nota"], ["Director", "los brazos van de lado a lado; la nota está en la punta"],
	["Respira", "se encoge, y en la nota se estira"]]
const ARENA := Color(0.74, 0.63, 0.46)
const CUERO := Color(0.36, 0.22, 0.14)
const PIEL := Color(0.9, 0.7, 0.55)
const ALTURAS := [0.0, 0.0, 0.28, 0.8, 1.6, 2.5]  # según cuántas cadenas; después sigue de a poco
const ALTURA_MAXIMA := 3.1

var _tunica: Color
var _capa: Color
var _forro: Color
var _ribete: Color
var _pelo: Color
var _aspecto: Dictionary = ASPECTOS[0]
var _ropa := []
var cadenas := 0
var sosten := 0.0  # segundos que queda en el aire después de lanzar
var telas: Array[Tela] = []
var _codos: Array[Node3D] = []
var _rodillas: Array[Node3D] = []
var _gorro: Array[Node3D] = []
var _sombreros := {}  # los que se puede poner, ya hechos: se ve uno
var _barba: Array[Node3D] = []
var _cae := 0.0
var _venia := 0.0  # desde qué altura cae
var _cruce := 0.0
var _patada := 0.0
var _flexiona := 0.0
var gesto_va := 0.0  # de 0 a 1, cuánto se acercó la nota que viene
var gesto_vale := 0.0  # cuánto manda el gesto sobre lo demás
var lado := 1.0  # para qué lado va el director
var _dobla := Vector2.ZERO  # cuánto se van para atrás el gorro y la barba
var _dobla_v := Vector2.ZERO
var ascenso := Ascenso.new()
var _baston := Baston.new()
var _motas: CPUParticles3D
var _piedritas: Array[MeshInstance3D] = []
var _color := Color.WHITE
static var _material: StandardMaterial3D


func vestir(cual: int) -> void:
	_aspecto = ASPECTOS[cual % ASPECTOS.size()]


func armar_mago() -> void:
	_tunica = _aspecto.tunica
	_capa = _aspecto.capa
	_forro = _aspecto.forro
	_ribete = _aspecto.ribete
	_pelo = _aspecto.barba
	add_child(modelo)
	_armar_torso()
	_armar_cabeza()
	for s: float in [-1.0, 1.0]:
		_armar_brazo(s)
		_armar_pierna(s)
	_capsula()
	_armar_telas()
	add_child(ascenso)
	ascenso.armar(self)
	_motas = Efectos._emisor("brillo", true, 1, 26, 1.1, 0.16, 0.2, [Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	_motas.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_motas.emission_ring_axis = Vector3.UP
	_motas.emission_ring_radius = 1.1
	_motas.emission_ring_inner_radius = 0.4
	_motas.emission_ring_height = 0.1
	_motas.gravity = Vector3.UP * 3.5
	_motas.tangential_accel_min = 1.5
	_motas.tangential_accel_max = 3.0
	_motas.emitting = false
	add_child(_motas)
	for i in 8:
		var r := MeshInstance3D.new()
		r.mesh = Efectos.piedra(i)
		r.material_override = Efectos.mate(Color(0.42, 0.42, 0.5), "piedra")
		r.scale = Vector3.ONE * (0.1 + 0.05 * (i % 3))
		r.visible = false
		add_child(r)
		_piedritas.append(r)


# --- El modelo ---------------------------------------------------------------

func _armar_torso() -> void:
	_pivote("torso", Vector3(0, 1.02, 0), Vector3.ZERO, Vector3(0.48, 0.64, 0.32))
	var t: Node3D = partes["torso"]
	_pieza(t, [[-0.34, 0.2, 0.16, 0.0, _capa], [-0.2, 0.2, 0.155, 0.0, _tunica], [0.08, 0.25, 0.18, 0.0, _tunica], [0.27, 0.24, 0.16, 0.0, _tunica], [0.36, 0.1, 0.09, 0.0, _tunica]], 8)
	# Cinturón con hebilla, pechera y cuello alto.
	_pieza(t, [[-0.24, 0.225, 0.18, 0.0, CUERO], [-0.15, 0.22, 0.175, 0.0, CUERO]], 8)
	_caja(t, Vector3(0, -0.195, -0.185), Vector3(0.11, 0.11, 0.03), _ribete)
	_caja(t, Vector3(0, 0.05, -0.17), Vector3(0.1, 0.42, 0.03), _ribete)
	_pieza(t, [[0.28, 0.18, 0.15, 0.0, _forro], [0.45, 0.22, 0.2, 0.02, _ribete]], 8, false)
	# Bolsita al costado.
	_pieza(t, [[-0.4, 0.03, 0.03, 0.0, CUERO], [-0.34, 0.075, 0.06, 0.0, CUERO], [-0.24, 0.04, 0.04, 0.0, CUERO]], 5).position = Vector3(0.21, 0, -0.08)


func _armar_cabeza() -> void:
	_pivote("cabeza", Vector3(0, 1.38, 0), Vector3(0, 0.2, 0), Vector3(0.36, 0.36, 0.36))
	var c: Node3D = partes["cabeza"]
	_pieza(c, [[0.0, 0.09, 0.09, 0.0, PIEL.darkened(0.2)], [0.08, 0.13, 0.14, -0.02, PIEL], [0.22, 0.155, 0.165, 0.0, PIEL], [0.36, 0.13, 0.14, 0.01, PIEL]], 8)
	_pieza(c, [[0.14, 0.035, 0.05, -0.19, PIEL.darkened(0.08)], [0.25, 0.015, 0.02, -0.16, PIEL]], 4)
	for s: float in [-1.0, 1.0]:
		_caja(c, Vector3(s * 0.065, 0.235, -0.155), Vector3(0.04, 0.035, 0.02), Color(0.08, 0.07, 0.12))
		_caja(c, Vector3(s * 0.07, 0.28, -0.165), Vector3(0.09, 0.03, 0.03), _pelo).rotation.z = s * 0.25
		_pieza(c, [[0.05, 0.03, 0.06, 0.02, _pelo], [0.27, 0.045, 0.1, 0.03, _pelo]], 5).position.x = s * 0.135
	# Barba en dos tramos que se hamacan.
	var b := _bisagra(c, Vector3(0, 0.12, -0.12))
	_pieza(b, [[-0.16, 0.1, 0.06, -0.03, _pelo], [0.03, 0.13, 0.07, 0.0, _pelo]], 6)
	var b2 := _bisagra(b, Vector3(0, -0.16, -0.03))
	_pieza(b2, [[-0.24, 0.01, 0.01, 0.0, _pelo.darkened(0.15)], [0.01, 0.1, 0.06, 0.0, _pelo]], 6)
	_barba = [b, b2]
	if _aspecto.trenzas:  # más ancha, y termina en dos trenzas atadas
		b.scale = Vector3(1.45, 1.0, 1.2)
		for h in b2.get_children():
			h.queue_free()
		for s: float in [-1.0, 1.0]:
			var tr := _bisagra(b2, Vector3(s * 0.055, 0.02, 0))
			tr.rotation.z = s * 0.22
			_pieza(tr, [[-0.14, 0.03, 0.04, 0.0, _pelo.darkened(0.2)], [-0.07, 0.048, 0.055, 0.0, _pelo], [0.02, 0.045, 0.05, 0.0, _pelo]], 5)
			_pieza(tr, [[-0.18, 0.035, 0.04, 0.0, _ribete], [-0.14, 0.035, 0.04, 0.0, _ribete]], 5)
			_pieza(tr, [[-0.27, 0.01, 0.01, 0.0, _pelo], [-0.18, 0.04, 0.045, 0.0, _pelo]], 5)
	# Gorro: ala caída, cinta y punta en tres tramos.
	var g := _bisagra(c, Vector3(0, 0.3, 0.01))
	g.rotation.x = 0.1
	_pieza(g, [[-0.035, 0.4, 0.42, 0.0, _capa], [0.03, 0.2, 0.21, 0.0, _tunica], [0.2, 0.15, 0.155, 0.0, _tunica]], 9)
	_pieza(g, [[0.03, 0.208, 0.218, 0.0, _ribete], [0.085, 0.192, 0.2, 0.0, _ribete]], 9)
	var g1 := _bisagra(g, Vector3(0, 0.19, 0))
	_pieza(g1, [[-0.02, 0.152, 0.157, 0.0, _tunica], [0.2, 0.09, 0.09, 0.0, _tunica]], 8)
	var g2 := _bisagra(g1, Vector3(0, 0.19, 0))
	_pieza(g2, [[-0.01, 0.092, 0.092, 0.0, _tunica], [0.17, 0.045, 0.045, 0.0, _tunica.lightened(0.1)]], 7)
	var g3 := _bisagra(g2, Vector3(0, 0.165, 0))
	_pieza(g3, [[-0.01, 0.046, 0.046, 0.0, _tunica.lightened(0.1)], [0.15, 0.006, 0.006, 0.0, _tunica.lightened(0.2)]], 6)
	_gorro = [g1, g2, g3]
	g.scale = Vector3(_aspecto.ala, 1.0, _aspecto.ala)
	g1.scale = Vector3(1.0, _aspecto.gorro, 1.0)
	_sombreros = {"sombrero0": g}
	# Con los demás se le ve el pelo.
	_pieza(c, [[0.27, 0.165, 0.17, 0.02, _pelo], [0.36, 0.14, 0.15, 0.02, _pelo], [0.41, 0.06, 0.07, 0.02, _pelo]], 8)
	for cual: String in ["alero", "tiara", "astas"]:
		_sombreros[cual] = _bisagra(c, Vector3(0, 0.3, 0))
		_sombreros[cual].visible = false
	var alero: Node3D = _sombreros["alero"]
	_pieza(alero, [[0.0, 0.42, 0.44, 0.0, _capa], [0.03, 0.2, 0.21, 0.0, _tunica], [0.15, 0.17, 0.18, 0.02, _tunica], [0.2, 0.06, 0.07, 0.03, _tunica]], 11)
	_pieza(alero, [[0.035, 0.205, 0.215, 0.0, _ribete], [0.075, 0.197, 0.207, 0.0, _ribete]], 11)
	var oro := Color(0.9, 0.7, 0.28)
	_pieza(_sombreros["tiara"], [[0.0, 0.172, 0.182, 0.0, oro], [0.035, 0.172, 0.182, 0.0, oro]], 10)
	_pieza(_sombreros["tiara"], [[-0.025, 0.004, 0.004, -0.185, Color(0.35, 0.8, 1.0)], [0.02, 0.035, 0.025, -0.185, Color(0.45, 0.85, 1.0)], [0.065, 0.004, 0.004, -0.185, Color(0.7, 0.95, 1.0)]], 6)
	var asta := Color(0.42, 0.3, 0.18)
	_pieza(_sombreros["astas"], [[0.0, 0.172, 0.182, 0.0, asta.darkened(0.2)], [0.04, 0.172, 0.182, 0.0, asta.darkened(0.2)]], 10)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var punta := _pieza(_sombreros["astas"], [[0.0, 0.026, 0.026, 0.0, asta], [0.32 - i * 0.07, 0.004, 0.004, 0.0, asta.lightened(0.2)]], 5)
			punta.position = Vector3(s * (0.1 + i * 0.03), 0.03, -0.08 + i * 0.07)
			punta.rotation.z = -s * (0.3 + i * 0.35)


func _armar_brazo(s: float) -> void:
	var nombre := "brazo_i" if s < 0.0 else "brazo_d"
	_pivote(nombre, Vector3(s * 0.27, 1.27, 0), Vector3(0, -0.28, 0), Vector3(0.17, 0.62, 0.17))
	var h: Node3D = partes[nombre]
	_pieza(h, [[-0.3, 0.08, 0.08, 0.0, _tunica], [-0.02, 0.1, 0.1, 0.0, _tunica], [0.07, 0.05, 0.05, 0.0, _tunica.lightened(0.1)]], 6)
	var codo := _bisagra(h, Vector3(0, -0.28, 0))
	# Manga ancha, abierta en la muñeca.
	_pieza(codo, [[-0.27, 0.145, 0.16, 0.03, _ribete], [-0.22, 0.135, 0.15, 0.025, _tunica], [0.03, 0.075, 0.075, 0.0, _tunica]], 7, false)
	_pieza(codo, [[-0.27, 0.04, 0.04, 0.0, PIEL], [0.0, 0.045, 0.045, 0.0, PIEL]], 5)
	_pieza(codo, [[-0.4, 0.025, 0.04, -0.01, PIEL], [-0.33, 0.045, 0.06, 0.0, PIEL], [-0.26, 0.035, 0.04, 0.0, PIEL]], 5)
	_codos.append(codo)
	if s > 0.0:
		_baston.position = Vector3(0.05, -0.34, -0.03)
		codo.add_child(_baston)


func _armar_pierna(s: float) -> void:
	var nombre := "pierna_i" if s < 0.0 else "pierna_d"
	_pivote(nombre, Vector3(s * 0.12, 0.72, 0), Vector3(0, -0.35, 0), Vector3(0.2, 0.7, 0.22))
	var h: Node3D = partes[nombre]
	_pieza(h, [[-0.36, 0.085, 0.09, 0.0, ARENA], [-0.1, 0.115, 0.12, 0.0, ARENA], [0.04, 0.09, 0.1, 0.0, ARENA]], 6)
	var r := _bisagra(h, Vector3(0, -0.34, 0))
	_pieza(r, [[-0.18, 0.08, 0.085, 0.0, ARENA.darkened(0.15)], [0.05, 0.09, 0.095, 0.0, ARENA]], 6)
	# Bota con puntera.
	_pieza(r, [[-0.36, 0.075, 0.09, 0.0, CUERO], [-0.26, 0.075, 0.085, 0.0, CUERO], [-0.13, 0.105, 0.11, 0.0, CUERO.lightened(0.15)]], 6)
	_pieza(r, [[-0.37, 0.075, 0.15, -0.09, CUERO], [-0.28, 0.05, 0.09, -0.06, CUERO]], 6)
	_rodillas.append(r)


func _armar_telas() -> void:
	var torso: Node3D = partes["torso"]
	var cuerpos := [[torso, Vector3(0, -0.3, 0), Vector3(0, 0.2, 0), 0.19]]
	for i in 2:
		var pierna: Node3D = partes[["pierna_i", "pierna_d"][i]]
		cuerpos.append([pierna, Vector3.ZERO, Vector3(0, -0.34, 0), 0.135])
		cuerpos.append([_rodillas[i], Vector3.ZERO, Vector3(0, -0.3, 0), 0.12])
	# La pollera de la túnica, abierta adelante.
	_tela(_campana(PI - 0.32, 14, 6, Vector3(0.22, 0.8, 0.175), Vector3(0.43, 0.14, 0.4)), cuerpos, _tunica, _forro.darkened(0.35), 5.0)
	# La capa, de hombro a hombro, por encima de la pollera.
	var gordo := [[torso, Vector3(0, -0.36, 0), Vector3(0, 0.15, 0), 0.25]]
	gordo.append_array(cuerpos.slice(1))
	_tela(_campana(1.15, 9, 8, Vector3(0.25, 1.36, 0.19), Vector3(0.44, 0.16, 0.52)), gordo, _capa, _forro, 3.0)


func _tela(filas: Array, cuerpos: Array, color: Color, forro: Color, repite: float) -> void:
	var t := Tela.new()
	add_child(t)
	t.armar(modelo, filas, cuerpos, color, forro, _ribete, repite)
	telas.append(t)


## Filas de un paño curvo alrededor de la espalda, de `arriba` a `abajo` (radio x, altura, radio z).
func _campana(abre: float, columnas: int, filas: int, arriba: Vector3, abajo: Vector3) -> Array:
	var res := []
	for f in filas:
		var k := float(f) / (filas - 1)
		var m := arriba.lerp(abajo, k)
		var fila := PackedVector3Array()
		for c in columnas:
			var a := lerpf(-abre, abre, float(c) / (columnas - 1))
			# Tablas: de más tela abajo salen los pliegues.
			var pliegue := 1.0 + (0.1 * k if c % 2 == 0 else 0.0)
			fila.append(Vector3(sin(a) * m.x * pliegue, m.y, cos(a) * m.z * pliegue))
		res.append(fila)
	return res


func _bisagra(padre: Node3D, donde: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = donde
	padre.add_child(n)
	return n


func _caja(padre: Node3D, donde: Vector3, tamano: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Efectos.caja(tamano)
	m.material_override = Efectos.mate(color)
	m.position = donde
	padre.add_child(m)
	return m


## Un tronco de pocos lados. Cada anillo, de abajo a arriba: [altura, radio x, radio z, corrido z, color].
func _pieza(padre: Node3D, anillos: Array, lados: int, tapas := true) -> MeshInstance3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.albedo_texture = Texturas.dar("tela")
		_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_material.roughness = 1.0
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var punto := func(i: int, k: int) -> void:
		var r: Array = anillos[i]
		var a := TAU * (k + 0.5) / lados
		t.set_color(r[4])
		t.set_uv(Vector2(float(k) / lados * 2.0, r[0] * 3.0))
		t.add_vertex(Vector3(sin(a) * r[1], r[0], cos(a) * r[2] + r[3]))
	for i in anillos.size() - 1:
		for k in lados:
			for v: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
				punto.call(v[0], v[1])
	if tapas:
		t.set_smooth_group(-1)
		var ultimo := anillos.size() - 1
		for k in range(1, lados - 1):
			for v: int in [0, k + 1, k]:
				punto.call(ultimo, v)
			for v: int in [0, k, k + 1]:
				punto.call(0, v)
	t.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = t.commit()
	m.material_override = _material
	padre.add_child(m)
	return m


# --- El vuelo ----------------------------------------------------------------

func tenir(color: Color) -> void:
	_color = color


func soplar(impulso: Vector3) -> void:
	for t in telas:
		t.soplar(impulso)
	_dobla_v += Vector2(impulso.x, impulso.z) * 0.6


## Al lanzar: estira las piernas, la ropa sale para atrás, y queda un instante en el aire.
func patear(fuerza: float) -> void:
	sosten = 0.22
	_patada = 1.0
	soplar(global_basis.z * minf(9.0, 2.0 + fuerza) + Vector3.UP * 1.5)


func tiznar(color: Color) -> void:
	for t in telas:
		t.tiznar(color)


## El bastón que lleva (-1: ninguno).
func equipar(cual: int) -> void:
	_baston.armar(cual)
	_cubierto = false  # las mallas nuevas no tienen la capa


## Se cambia la túnica (con la capa y el color del sombrero), las botas y lo de la cabeza. La de siempre es la de su aspecto.
func vestir_ropa(ropa: Array) -> void:
	if ropa.size() < 3 or ropa == _ropa or not Items.TIPOS.has(ropa[0]) or not Items.TIPOS.has(ropa[1]):
		return
	_ropa = ropa.duplicate()
	for cual: String in _sombreros:
		_sombreros[cual].visible = cual == ropa[2]
	var t: Dictionary = Items.TIPOS[ropa[0]]
	var tunica: Color = t.color if t.has("capa") else _aspecto.tunica
	var capa: Color = t.get("capa", _aspecto.capa)
	var botas: Color = Items.TIPOS[ropa[1]].color
	var cambia := [[_aspecto.tunica, tunica], [_aspecto.tunica.lightened(0.1), tunica.lightened(0.1)], [_aspecto.tunica.lightened(0.2), tunica.lightened(0.2)], [_aspecto.capa, capa]]
	for m: MeshInstance3D in _mallas():
		if m.mesh is ArrayMesh and not _baston.is_ancestor_of(m):
			var es_bota: bool = _rodillas.any(func(r: Node3D) -> bool: return r.is_ancestor_of(m))
			_recolorar(m, [[CUERO, botas], [CUERO.lightened(0.15), botas.lightened(0.15)]] if es_bota else cambia)
	telas[0].pintar(tunica)
	telas[1].pintar(capa)


## Cambia unos colores por otros en la malla. Parte siempre de los originales.
func _recolorar(m: MeshInstance3D, cambia: Array) -> void:
	var datos := m.mesh.surface_get_arrays(0)
	if datos[Mesh.ARRAY_COLOR] == null:
		return
	if not m.has_meta("colores"):
		m.set_meta("colores", datos[Mesh.ARRAY_COLOR])
	var colores: PackedColorArray = m.get_meta("colores").duplicate()
	for i in colores.size():
		for par: Array in cambia:
			if absf(colores[i].r - par[0].r) + absf(colores[i].g - par[0].g) + absf(colores[i].b - par[0].b) < 0.02:
				colores[i] = par[1]
				break
	datos[Mesh.ARRAY_COLOR] = colores
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	m.mesh = malla


func _apagar() -> void:
	global_position.y += altura
	altura = 0.0
	_cae = 0.0
	_cruce = 0.0
	cadenas = 0
	_motas.emitting = false
	for t in telas:
		t.encender(_color, 0.0)
		t.visible = nivel != Muertes.DESINTEGRADO


func desarmar(impulso: Vector3, dispersion: float) -> void:
	super(impulso, dispersion)
	for t in telas:  # la ropa queda vacía y cae sola
		t.suelta = true
		t.soplar(impulso * 0.8 + Vector3.UP * 3.0)


func rearmar() -> void:
	super()
	for t in telas:
		t.visible = true
		t.reiniciar()


## La tela va después de mover el cuerpo, también cuando está en pedazos.
func flamear(delta: float) -> void:
	var fuerza := minf(cadenas, 5)
	for t in telas:
		t.escala = modelo.scale.x
		t.ingravidez = move_toward(t.ingravidez, [0.0, 0.15, 0.4, 0.6, 0.65, 0.7][int(fuerza)], delta * 1.5)
		t.sube = move_toward(t.sube, [0.0, 4.0, 7.0, 9.0, 10.5, 12.0][int(fuerza)], delta * 24.0)
		t.gira = move_toward(t.gira, fuerza * 1.6, delta * 10.0)
		t.simular(delta)
		if not muerto:
			t.encender(_color, fuerza / 4.0 * (0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.012)))
	_motas.emitting = cadenas >= 2 and not muerto
	_motas.color = _color
	_motas.position.y = altura * 0.3
	# A partir de la tercera, el piso también se suelta.
	for i in _piedritas.size():
		var r := _piedritas[i]
		var sube := cadenas >= 3 and i < (cadenas - 2) * 4 and not muerto
		var a := TAU * i / 8.0 + Time.get_ticks_msec() * 0.0005
		var meta := 0.25 + 0.16 * (i * 5 % 8) + sin(Time.get_ticks_msec() * 0.002 + i) * 0.08
		var lejos := 1.55 + 0.3 * (i % 3)
		if sube:
			if not r.visible:
				r.position = Vector3(cos(a) * lejos, -0.1, sin(a) * lejos)
				r.set_meta("cae", 0.0)
			r.visible = true
			r.position = r.position.lerp(Vector3(cos(a) * lejos, meta, sin(a) * lejos), delta * 2.5)
			r.rotation += Vector3(0.9, 1.3, 0.4) * delta * (1.0 + i % 3)
		elif r.visible:
			var v: float = r.get_meta("cae", 0.0) + GRAVEDAD * delta
			r.set_meta("cae", v)
			r.position.y -= v * delta
			r.visible = r.position.y > -0.1


func _flotar(delta: float) -> void:
	sosten -= delta
	var meta := 0.0
	if caido <= 0.0 and not sostenido:
		meta = ALTURAS[mini(cadenas, 5)] + maxf(0.0, cadenas - 5) * 0.12
		meta = minf(meta, ALTURA_MAXIMA)
	if meta >= altura - 0.02:
		altura = lerpf(altura, meta, minf(1.0, 3.2 * delta))
		_cae = 0.0
		_venia = altura
	elif sosten <= 0.0:
		_cae += GRAVEDAD * 0.8 * delta
		altura = maxf(meta, altura - _cae * delta)
		if altura <= 0.0 and _venia > 0.2:
			# Aterriza: polvo, golpe y la ropa que se asienta.
			Juego.actual.efectos.humo(global_position + Vector3.UP * 0.1, 5 + int(_venia * 8.0), 0.45, Color(0.45, 0.43, 0.46))
			Juego.actual.sonidos.tocar("golpe", 1.3 - _venia * 0.4, -14.0 + _venia * 6.0)
			Juego.actual.efectos.sacudir(_venia * 0.12)
			soplar(Vector3.UP * 2.5)
			if _venia > 1.2:  # de tan alto, retumba
				Juego.actual.efectos.onda(global_position + Vector3.UP * 0.05, _color, _venia * 1.5, 0.35, 0.5)
			_flexiona = 1.0
			_venia = 0.0


## Marca el ritmo con el cuerpo. La regla es una: el gesto termina justo en la nota, sea tocar o soltar.
func _gesticular() -> void:
	var va := gesto_va
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var brazo: Node3D = partes[["brazo_i", "brazo_d"][i]]
		var giro := brazo.rotation
		var codo: float = _codos[i].rotation.x
		match Opciones.gesto:
			BASTON:  # sube despacio y cae de golpe
				var alto := smoothstep(0.0, 0.7, va) * (1.0 - pow(clampf((va - 0.82) / 0.18, 0.0, 1.0), 2.0))
				giro = Vector3(0.9 + 2.1 * alto, 0, s * lerpf(-0.12, 0.45, alto))
				codo = 0.1 + 0.3 * (1.0 - alto)
				if i == 0:
					modelo.rotation.x += lerpf(-0.05, 0.03, alto) * gesto_vale
			PALMAS:  # abiertos de par en par, se cierran y chocan
				var cierra := va * va
				giro = Vector3(lerpf(0.25, 1.5, cierra), 0, s * lerpf(1.6, -0.3, cierra))
				codo = 0.15
			DIRECTOR:  # de un lado al otro: en la punta está la nota
				var donde := lado * cos(PI * pow(va, 1.6))
				giro = Vector3(1.5, 0.95 * donde, s * 0.12)
				codo = 0.25
			RESPIRA:  # se encoge, y en la nota se estira
				var junta := smoothstep(0.0, 0.85, va) * (1.0 - smoothstep(0.88, 1.0, va))
				giro = Vector3(0.5 + 0.7 * junta, 0, s * lerpf(0.75, 0.05, junta))
				codo = 0.3 + 1.3 * junta
				if i == 0:
					modelo.position.y -= 0.03 * junta * gesto_vale
					modelo.rotation.x -= 0.06 * junta * gesto_vale
			_:
				return
		brazo.rotation = brazo.rotation.lerp(giro, gesto_vale)
		_codos[i].rotation.x = lerpf(_codos[i].rotation.x, codo, gesto_vale)


func _animar(delta: float) -> void:
	_flotar(delta)
	for nombre: String in ["brazo_i", "brazo_d", "pierna_i", "pierna_d"]:
		partes[nombre].rotation = Vector3.ZERO
	var local := global_basis.inverse() * velocity
	var flota := clampf(altura / 0.25, 0.0, 1.0)
	# En el aire no camina: se inclina hacia donde va.
	inclina = Vector2(local.z * 0.05 + _patada * 0.3, -local.x * 0.05) * flota
	inclina.x -= _flexiona * 0.25
	zancada = 1.0 - flota
	balanceo = sin(Time.get_ticks_msec() * 0.0022) * 0.06 * flota
	super(delta)
	_cruce = move_toward(_cruce, 1.0 if cadenas == 3 and caido <= 0.0 else 0.0, delta * (2.6 if cadenas >= 3 else 6.0))
	_patada = move_toward(_patada, 0.0, delta * 3.0)
	_flexiona = move_toward(_flexiona, 0.0, delta * 4.0)
	modelo.position.y -= _flexiona * 0.03
	var cruce := smoothstep(0.0, 1.0, _cruce)
	var cuelga := flota * (1.0 - cruce)
	var abierto := flota * (1.0 - clampf(pose, 0.0, 1.0)) * (1.0 if caido <= 0.0 else 0.0)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var pierna: Node3D = partes[["pierna_i", "pierna_d"][i]]
		var paso := pierna.rotation.x
		# Al caminar la rodilla se dobla cuando la pierna va para atrás; colgando, las dos un poco.
		var muslo := Quaternion.from_euler(Vector3(paso + cuelga * (0.35 + 0.15 * s) + _flexiona * 0.7 - _patada * 0.2, 0, s * 0.1 * cuelga))
		var tibia := Quaternion.from_euler(Vector3(-maxf(0.0, -paso) * 1.1 - cuelga * (0.7 - 0.2 * s) - _flexiona * 1.3, 0, 0))
		var sentado := Quaternion(Vector3.DOWN, Vector3(s * 0.95, -0.08, -0.36).normalized())
		var plegada := sentado.inverse() * Quaternion(Vector3.DOWN, Vector3(-s * 0.95, -0.12 - 0.12 * i, -0.3 + 0.35 * i).normalized())
		pierna.quaternion = muslo.slerp(sentado, cruce)
		_rodillas[i].quaternion = tibia.slerp(plegada, cruce)
		# Brazos: en el aire se abren, con las palmas para arriba.
		var brazo: Node3D = partes[["brazo_i", "brazo_d"][i]]
		var ola := sin(Time.get_ticks_msec() * 0.002 + i * 2.0) * 0.1
		brazo.rotation.z = s * (0.08 + abierto * (0.75 + 0.25 * cruce + ola + 0.45 * ascenso.desatado + 0.75 * ascenso.ascendido))
		brazo.rotation.x += abierto * 0.35
		_codos[i].rotation.x = 0.25 + abierto * 0.7 + clampf(pose, 0.0, 1.0) * 0.1
	if gesto_vale > 0.0 and caido <= 0.0:
		_gesticular()
	# Ascendido, tira la cabeza para atrás.
	partes["cabeza"].rotation.x = 0.4 * ascenso.ascendido * (1.0 - clampf(pose, 0.0, 1.0) * 0.6)
	# El gorro y la barba van atrasados, como un resorte.
	var tira := Vector2(local.x, local.z) * -0.07
	var agita := minf(cadenas, 5) * 0.05
	var t := Time.get_ticks_msec() * 0.001
	tira += Vector2(sin(t * 9.0), cos(t * 7.3)) * agita
	_dobla_v += ((tira - _dobla) * 130.0 - _dobla_v * 11.0) * delta
	_dobla = (_dobla + _dobla_v * delta).limit_length(0.9)
	for i in _gorro.size():
		# De la mitad para arriba está doblado; con magia se para.
		var quiebre: float = [0.1, 0.45, 0.6][i] * (1.0 - 0.8 * minf(1.0, cadenas / 3.0))
		_gorro[i].rotation = Vector3(quiebre + _dobla.y * 0.7, 0, -_dobla.x * 0.7 + quiebre * 0.4)
	for i in _barba.size():
		_barba[i].rotation = Vector3(-0.1 + maxf(-0.1, -_dobla.y) * 0.6 + agita * 1.6, 0, _dobla.x * 0.5)
	# El bastón va siempre parado, y apunta un poco cuando estira los brazos.
	_baston.global_basis = modelo.global_basis * Basis(Vector3.RIGHT, -0.12 - 0.5 * clampf(pose, 0.0, 1.2))
	_temblar()
