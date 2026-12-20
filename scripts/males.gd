class_name Males
extends Node3D
## Lo que te queda encima por mucho rato. Tres clases, y la diferencia no es el nombre:
##   Enfermedad  del cuerpo: se pasa sola, pero contagia al que está cerca.
##   Maldición   de la magia: no contagia, pero no se va sola, ni muriendo.
##   Bendición   ayuda, y se pierde al morir.
## Cada uno se lee en el cuerpo del que lo tiene: el nodo es esa marca.

enum { FLAQUEZA, FIEBRE, TOS, PESTE, PLOMO, SILENCIO, DEUDA, VIDRIO, ROBLE, PULSO, ALAS, VELA }
enum { ENFERMEDAD, MALDICION, BENDICION }
const CLASES := ["Enfermedades", "Maldiciones", "Bendiciones"]
const COMO := ["contagian; se van solas", "no se van solas", "se pierden al morir"]
const COLORES := [Color(0.68, 0.8, 0.4), Color(0.72, 0.5, 0.85), Color(0.95, 0.88, 0.65)]
const DURA := 60.0  # una enfermedad
const CERCA := 2.3  # desde ahí contagia
const TARDA := 2.5  # segundos al lado para contagiarse
## `vida`, `paso`, `ritmo` y `dano` multiplican. Todo lo que hace cada uno se lee acá o en Mago.
const LISTA := [
	{"nombre": "Flaqueza", "clase": ENFERMEDAD, "dice": "media vida", "vida": 0.5, "piel": Color(0.75, 0.75, 0.7, 0.55)},
	{"nombre": "Fiebre", "clase": ENFERMEDAD, "dice": "pulso apurado", "ritmo": 0.82, "piel": Color(0.85, 0.2, 0.12, 0.4)},
	{"nombre": "Tos", "clase": ENFERMEDAD, "dice": "te frena de a ratos", "piel": Color(0.5, 0.6, 0.3, 0.3)},
	{"nombre": "Peste", "clase": ENFERMEDAD, "dice": "te va consumiendo", "piel": Color(0.2, 0.26, 0.1, 0.6)},
	{"nombre": "Plomo", "clase": MALDICION, "dice": "pasos pesados", "paso": 0.62},
	{"nombre": "Silencio", "clase": MALDICION, "dice": "no te sale la Q"},
	{"nombre": "Deuda", "clase": MALDICION, "dice": "castear te lastima"},
	{"nombre": "Vidrio", "clase": MALDICION, "dice": "los golpes duelen más", "dano": 1.7, "piel": Color(0.75, 0.92, 0.95, 0.6)},
	{"nombre": "Roble", "clase": BENDICION, "dice": "más vida", "vida": 1.5},
	{"nombre": "Buen pulso", "clase": BENDICION, "dice": "pulso tranquilo", "ritmo": 1.2},
	{"nombre": "Pies ligeros", "clase": BENDICION, "dice": "pasos rápidos", "paso": 1.3},
	{"nombre": "Otra vela", "clase": BENDICION, "dice": "una muerte menos"}]

var cual := 0
var de: Cuerpo
var _t := randf() * 5.0
var _gira: Node3D
var _cada := 0.0


static func factor(tiene: Dictionary, que: String) -> float:
	var f := 1.0
	for k: int in tiene:
		f *= LISTA[k].get(que, 1.0)
	return f


## Le pone al cuerpo las marcas de esos, y le saca las demás.
static func marcar(c: Cuerpo, cuales: Array) -> void:
	for n in c.get_children():
		if n is Males:
			n.queue_free()
	c.piel_muerta = Color(0, 0, 0, 0)
	for k: int in cuales:
		var m := Males.new()
		m.cual = k
		m.de = c
		c.add_child(m)
		if LISTA[k].has("piel"):
			c.piel_muerta = LISTA[k].piel


func _p(malla: Mesh, color: Color, donde: Vector3, padre: Node3D = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = Efectos.mate(color)
	m.position = donde
	padre.add_child(m)
	return m


func _ready() -> void:
	_gira = Node3D.new()
	add_child(_gira)
	var negro := Color(0.06, 0.05, 0.07)
	match cual:
		PESTE:
			for k in 7:
				var a := k * 2.4
				_p(Efectos.piedra(k), Color(0.13, 0.17, 0.05), Vector3(cos(a) * 0.3, 0.75 + 0.14 * k, sin(a) * 0.24)).scale = Vector3.ONE * 0.2
			for k in 5:  # moscas
				_p(Efectos.caja(Vector3.ONE * 0.06), negro, Vector3(0.6 * cos(k * 1.3), 1.5 + 0.12 * k, 0.6 * sin(k * 1.3)), _gira)
		PLOMO:
			_gira.top_level = true
			_p(Efectos.piedra(3), Color(0.13, 0.13, 0.15), Vector3(0, 0.36, 0), _gira).scale = Vector3.ONE * 0.85
			for k in 6:
				_p(Efectos.caja(Vector3(0.11, 0.07, 0.17)), Color(0.3, 0.3, 0.33), Vector3.ZERO).name = "eslabon%d" % k
		SILENCIO:  # una mano que le tapa la cara
			var mano := Node3D.new()
			mano.position = Vector3(0, 1.6, -0.3)
			add_child(mano)
			_p(Efectos.caja(Vector3(0.36, 0.24, 0.1)), negro, Vector3.ZERO, mano)
			for k in 4:
				_p(Efectos.caja(Vector3(0.07, 0.34, 0.08)), negro, Vector3(-0.14 + 0.093 * k, 0.24, 0.05), mano).rotation.x = 0.4
			_p(Efectos.cono(0.06, 0.09, 0.9), negro, Vector3(0.35, -0.35, 0.1), mano).rotation.z = 0.7
		VIDRIO:
			for k in 6:
				var a := k * 1.9
				var r := _p(Efectos.cono(0.07, 0.0, 0.34), Color(0.8, 0.95, 1.0), Vector3(cos(a) * 0.34, 0.7 + 0.16 * k, sin(a) * 0.28))
				r.rotation = Vector3(sin(a) * 1.2, 0, -cos(a) * 1.2)
		ROBLE:
			for k in 9:
				var a := TAU * k / 9.0
				var h := _p(Efectos.cono(0.09, 0.0, 0.42), Color(0.2, 0.42, 0.14).lightened(0.12 * (k % 3)), Vector3(cos(a) * 0.4, 1.42, sin(a) * 0.36))
				h.rotation = Vector3(sin(a) * 0.9, 0, -cos(a) * 0.9)
		PULSO:  # un corazón tranquilo que le late afuera
			_p(Efectos.piedra(1), Color(0.75, 0.12, 0.14), Vector3(0.0, 1.15, -0.38), _gira).scale = Vector3.ONE * 0.36
		ALAS:
			for s: float in [-1.0, 1.0]:
				for k in 3:
					var pluma := _p(Efectos.caja(Vector3(0.42 - 0.08 * k, 0.05, 0.13)), Color(0.93, 0.92, 0.86), Vector3(s * 0.42, 0.22 + 0.1 * k, 0.12), _gira)
					pluma.rotation = Vector3(0, s * -0.5, s * (0.3 + 0.3 * k))
		VELA:
			_p(Efectos.cono(0.1, 0.09, 0.36), Color(0.9, 0.87, 0.76), Vector3(0.0, 2.25, 0), _gira)
			var f := Efectos.estela(Poderes.FUEGO, 0.16, 8)
			f.position.y = 2.5
			_gira.add_child(f)


func _process(delta: float) -> void:
	if not is_instance_valid(de) or de.muerto:
		visible = false
		return
	visible = true
	_t += delta
	_cada -= delta
	var ef := Juego.actual.efectos
	var pecho := de.global_position + Vector3.UP * 1.3
	match cual:
		PESTE:
			_gira.rotation.y = _t * 3.0
			_gira.position.y = sin(_t * 5.0) * 0.1
		FLAQUEZA:
			if _cada <= 0.0:
				_cada = 1.4
				ef.humo(pecho, 2, 0.3, Color(0.6, 0.6, 0.58))
		FIEBRE:
			if _cada <= 0.0:
				_cada = 0.55
				ef.humo(pecho + Vector3.UP * 0.7, 2, 0.28, Color(0.85, 0.8, 0.78))
		TOS:
			if de is Maniqui and _cada <= 0.0:
				_cada = 2.6
				toser(de)
		PLOMO:  # la bola viene a la rastra
			var tira := de.global_position - _gira.global_position
			tira.y = 0.0
			if tira.length() > 4.0:
				_gira.global_position = de.global_position
			elif tira.length() > 1.15:
				_gira.global_position += tira.normalized() * (tira.length() - 1.15)
				_gira.rotation.x += delta * 2.0
			_gira.global_position.y = 0.0
			for k in 6:
				var e: Node3D = get_node("eslabon%d" % k)
				e.global_position = (de.global_position + Vector3.UP * 0.12).lerp(_gira.global_position + Vector3.UP * 0.35, (k + 0.5) / 6.5)
		DEUDA:
			if _cada <= 0.0:
				_cada = 1.1
				for s: float in [-0.4, 0.4]:
					ef.sangrar(de.global_position + de.global_basis.x * s + Vector3.UP * 0.8, Vector3.DOWN, 1)
		PULSO:
			_gira.get_child(0).scale = Vector3.ONE * (0.36 + 0.12 * pow(maxf(0.0, sin(_t * 2.6)), 6.0))
		ALAS:
			for k in 6:
				(_gira.get_child(k) as Node3D).rotation.x = sin(_t * 12.0) * 0.5
		VELA:
			_gira.position.y = sin(_t * 1.6) * 0.06


static func toser(c: Cuerpo) -> void:
	c.pose = 0.6
	c._tambaleo = 0.5
	Juego.actual.efectos.humo(c.global_position + Vector3.UP * 1.5 - c.global_basis.z * 0.5, 7, 0.5, Color(0.42, 0.52, 0.2))
	if c is Mago:
		(c as Mago).sonar("puf", 1.7, -4.0)
