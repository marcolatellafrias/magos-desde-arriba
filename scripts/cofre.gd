class_name Cofre
extends Usable
## Un cofre: con un clic se abre al lado del inventario. Vacío, al rato se vuelve a llenar.
## Qué trae lo decide el que manda.

const VUELVE := 45.0
const MADERA := Color(0.4, 0.25, 0.14)
const CHAPA := Color(0.72, 0.56, 0.26)

var indice := 0
var abierto := false
var _falta := 0.0
var _tapa := Node3D.new()
var _luz := OmniLight3D.new()


func _ready() -> void:
	titulo = "Cofre"
	_chocar(0.6, 0.8)
	_pieza(Efectos.caja(Vector3(1.1, 0.5, 0.7)), MADERA, Vector3(0, 0.27, 0))
	_pieza(Efectos.caja(Vector3(1.0, 0.06, 0.6)), Color(0.07, 0.05, 0.05), Vector3(0, 0.5, 0))
	for x: float in [-0.46, 0.0, 0.46]:
		_pieza(Efectos.caja(Vector3(0.1, 0.54, 0.74)), CHAPA.darkened(0.15), Vector3(x, 0.27, 0))
	_tapa.position = Vector3(0, 0.53, -0.35)
	add_child(_tapa)
	# La tapa, en dos tablas que hacen la panza.
	for p: Array in [[Vector3(0, 0.07, 0.35), Vector3(1.12, 0.14, 0.72)], [Vector3(0, 0.18, 0.35), Vector3(1.1, 0.1, 0.5)]]:
		_pieza(Efectos.caja(p[1]), MADERA.lightened(0.06), p[0], "", _tapa)
		for x: float in [-0.46, 0.46]:
			_pieza(Efectos.caja(Vector3(0.1, p[1].y + 0.03, p[1].z + 0.04)), CHAPA.darkened(0.15), p[0] + Vector3(x, 0, 0), "", _tapa)
	_pieza(Efectos.caja(Vector3(0.2, 0.2, 0.08)), CHAPA, Vector3(0, 0.02, 0.73), "", _tapa)
	_luz.light_color = Color(1, 0.8, 0.4)
	_luz.position.y = 1.0
	_luz.omni_range = 4.0
	_luz.light_energy = 0.0
	add_child(_luz)


func clave() -> String:
	return "c%d" % indice


func usar() -> void:
	Juego.actual.abrir_botin(self, clave())


func poner(si: bool) -> void:
	abierto = si
	var t := create_tween().set_parallel()
	t.tween_property(_tapa, "rotation:x", -1.9 if si else 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var j := Juego.actual
	if si:
		_luz.light_energy = 1.2
		t.tween_property(_luz, "light_energy", 0.0, 1.6)
		j.sonidos.tocar("golpe", 1.3, -6.0)
	else:
		j.sonidos.tocar("golpe", 1.6, -14.0)


func _process(delta: float) -> void:
	var cosas: Variant = Juego.actual.botines.get(clave())
	var vacio: bool = cosas != null and cosas.is_empty()
	titulo = "Cofre (vacío)" if vacio else "Cofre"
	if not vacio:
		_falta = VUELVE
	elif Red.manda():
		_falta -= delta
		if _falta <= 0.0:
			Red.mundo("se_llena", [clave()])
