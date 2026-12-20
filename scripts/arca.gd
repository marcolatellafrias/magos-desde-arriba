class_name Arca
extends Usable
## Lo que guarda una ruina, en el medio. Cerrado hasta que la ruina se abre. Hay cuatro:
##   ARCA      un sarcófago con varias cosas: se corre la tapa y se abre como un cofre
##   PEDESTAL  una sola cosa importante, a la vista desde antes, agarrada por cuatro garras
##   RELICARIO una sola cosa, pero encerrada entre cuatro lajas: no se sabe qué es hasta abrirla
##   GUARDIAN  un arca con cuernos: al completar la ruina sale el que la cuida, y se abre cuando cae
## Lo de adentro está en Juego.botines, como lo de los cofres.

enum { ARCA, PEDESTAL, RELICARIO, GUARDIAN }
const PIEDRA := Color(0.37, 0.365, 0.37)
const BRONCE := Color(0.36, 0.32, 0.25)

var tipo := ARCA
var clave := ""
var premio := {}  # lo del pedestal
var abierta := false
var _tapa: Node3D
var _garras: Array[Node3D] = []
var _muestra: Node3D
var _luz: Light3D


func _ready() -> void:
	blanco = 1.4
	if tipo in [ARCA, GUARDIAN]:
		_armar_arca()
		if tipo == GUARDIAN:
			_cuernos()
	elif tipo == RELICARIO:
		_armar_relicario()
	else:
		_armar_pedestal()


func _armar_arca() -> void:
	titulo = "Arca"
	_chocar(0.95, 1.0)
	_pieza(Efectos.caja(Vector3(2.5, 0.16, 1.5)), PIEDRA.darkened(0.25), Vector3(0, 0.1, 0))
	_pieza(Efectos.caja(Vector3(2.0, 0.62, 1.0)), PIEDRA, Vector3(0, 0.48, 0))
	_pieza(Efectos.caja(Vector3(1.78, 0.03, 0.78)), Color(0.04, 0.03, 0.04), Vector3(0, 0.8, 0))
	for x: float in [-0.95, 0.95]:
		for z: float in [-0.45, 0.45]:
			_pieza(Efectos.caja(Vector3(0.22, 0.74, 0.22)), PIEDRA.darkened(0.12), Vector3(x, 0.5, z))
	for x: float in [-0.45, 0.0, 0.45]:  # las figuras del frente
		_pieza(Efectos.caja(Vector3(0.24, 0.34, 0.06)), BRONCE.darkened(0.2), Vector3(x, 0.5, 0.51))
		_pieza(Efectos.cono(0.07, 0.07, 0.06), BRONCE.lightened(0.15), Vector3(x, 0.58, 0.55)).rotation.x = PI / 2.0
	_tapa = Node3D.new()
	_tapa.position.y = 0.82
	add_child(_tapa)
	_pieza(Efectos.caja(Vector3(2.2, 0.16, 1.2)), PIEDRA.lightened(0.05), Vector3(0, 0.08, 0), "", _tapa)
	_pieza(Efectos.caja(Vector3(1.7, 0.12, 0.8)), PIEDRA.lightened(0.1), Vector3(0, 0.22, 0), "", _tapa)
	_pieza(Efectos.caja(Vector3(1.2, 0.05, 0.12)), BRONCE, Vector3(0, 0.3, 0), "", _tapa)
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.75, 0.4)
	l.omni_range = 3.0
	l.position.y = 1.1
	_luz = l
	_luz.light_energy = 0.0
	add_child(_luz)


## Cuatro cuernos en las puntas y sangre vieja: de lejos se ve que acá no es gratis.
func _cuernos() -> void:
	var hueso := Color(0.5, 0.46, 0.38)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var c := Node3D.new()
			c.position = Vector3(x * 1.2, 0.1, z * 0.75)
			c.rotation.y = atan2(-z, x)
			add_child(c)
			_pieza(Efectos.cono(0.2, 0.15, 0.6), hueso.darkened(0.3), Vector3(0.1, 0.28, 0), "", c).rotation.z = -0.35
			_pieza(Efectos.cono(0.15, 0.09, 0.55), hueso.darkened(0.15), Vector3(0.22, 0.8, 0), "", c).rotation.z = -0.02
			_pieza(Efectos.cono(0.09, 0.0, 0.5), hueso, Vector3(0.12, 1.26, 0), "", c).rotation.z = 0.42
	for k in 5:
		_pieza(Efectos.cono(0.3 - k * 0.04, 0.3 - k * 0.04, 0.01), Color(0.16, 0.05, 0.05), Vector3(0.9 * sin(k * 2.1), 0.19, 0.62 + 0.25 * cos(k * 1.7)))


func _armar_relicario() -> void:
	titulo = "Relicario"
	_chocar(0.75, 1.2)
	_pieza(Efectos.caja(Vector3(1.9, 0.18, 1.9)), PIEDRA.darkened(0.25), Vector3(0, 0.1, 0))
	_pieza(Efectos.caja(Vector3(1.4, 0.3, 1.4)), PIEDRA.darkened(0.12), Vector3(0, 0.34, 0))
	for k in 4:  # las lajas: cerradas se juntan en una punta
		var g := Node3D.new()
		g.rotation.y = TAU * k / 4.0
		g.position.y = 0.46
		add_child(g)
		var bisagra := Node3D.new()
		bisagra.position.z = 0.6
		bisagra.rotation.x = -0.36
		g.add_child(bisagra)
		_pieza(Pesebre._bloque(Vector2(1.2, 0.14), Vector2(0.18, 0.1), 1.62), PIEDRA.lightened(0.03 * (k % 2)), Vector3.ZERO, "", bisagra)
		_pieza(Efectos.caja(Vector3(0.5, 0.07, 0.02)), BRONCE, Vector3(0, 0.42, 0.075), "", bisagra)
		_pieza(Efectos.caja(Vector3(0.07, 0.6, 0.02)), BRONCE, Vector3(0, 0.6, 0.07), "", bisagra)
		_garras.append(bisagra)
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.8, 0.5)
	l.omni_range = 3.0
	l.position.y = 1.4
	l.light_energy = 0.0
	_luz = l
	add_child(_luz)


func _armar_pedestal() -> void:
	_chocar(0.75, 1.2)
	_pieza(Efectos.caja(Vector3(1.9, 0.18, 1.9)), PIEDRA.darkened(0.25), Vector3(0, 0.1, 0))
	_pieza(Efectos.caja(Vector3(1.35, 0.22, 1.35)), PIEDRA.darkened(0.1), Vector3(0, 0.3, 0))
	_pieza(Efectos.cono(0.5, 0.38, 0.6), PIEDRA, Vector3(0, 0.7, 0))
	_pieza(Efectos.cono(0.46, 0.6, 0.16), PIEDRA.lightened(0.06), Vector3(0, 1.05, 0))
	_pieza(Efectos.cono(0.52, 0.52, 0.03), BRONCE, Vector3(0, 1.14, 0))
	for k in 4:
		var g := Node3D.new()
		g.rotation.y = TAU * k / 4.0 + PI / 4.0
		g.position = Vector3(0, 1.0, 0)
		add_child(g)
		var codo := Node3D.new()  # gira desde el borde del plato
		codo.position.x = 0.56
		g.add_child(codo)
		var a := _pieza(Efectos.cono(0.12, 0.09, 0.7), BRONCE.darkened(0.25), Vector3(0.08, 0.33, 0), "", codo)
		a.rotation.z = -0.22
		var b := _pieza(Efectos.cono(0.09, 0.0, 0.62), BRONCE.darkened(0.1), Vector3(-0.02, 0.86, 0), "", codo)
		b.rotation.z = 0.75
		_garras.append(codo)
	var s := SpotLight3D.new()  # lo que importa se ve de lejos
	s.light_color = Color(1, 0.86, 0.6)
	s.position.y = 5.0
	s.rotation.x = -PI / 2.0
	s.spot_range = 6.0
	s.spot_angle = 16.0
	_luz = s
	_luz.light_energy = 2.2
	add_child(_luz)


## Qué cosa se exhibe.
func exhibir(item: Dictionary) -> void:
	premio = item
	titulo = Items.nombre(item)
	if _muestra != null:
		_muestra.queue_free()
	_muestra = Node3D.new()
	add_child(_muestra)
	var m := Items.modelo(item.t)
	_muestra.add_child(m)
	var caja := Iconos.medir(_muestra)
	var alto := 1.3 if Items.de(item).clase == Items.BASTON else 0.85
	var k := alto / maxf(caja.size.x, maxf(caja.size.y, caja.size.z))
	m.position = -caja.get_center()
	_muestra.scale = Vector3.ONE * k
	_muestra.position.y = (0.7 if tipo == RELICARIO else 1.2) + caja.size.y * k / 2.0
	_muestra.rotation.x = -0.35  # un poco hacia la cámara


func abrir(si: bool) -> void:
	if si == abierta:
		return
	abierta = si
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC)
	if tipo in [ARCA, GUARDIAN]:
		t.tween_property(_tapa, "position", Vector3(0.35, 0.55, -1.05) if si else Vector3(0, 0.82, 0), 0.9)
		t.tween_property(_tapa, "rotation", Vector3(-0.75, 0.12, 0) if si else Vector3.ZERO, 0.9)
		t.tween_property(_luz, "light_energy", 0.6 if si else 0.0, 0.9)
	elif tipo == RELICARIO:
		t.tween_property(_luz, "light_energy", 0.8 if si else 0.0, 0.9)
		for g in _garras:
			t.tween_property(g, "rotation:x", 1.5 if si else -0.36, 0.8)
		if not si:
			titulo = "Relicario"
	else:
		for g in _garras:
			t.tween_property(g, "rotation:z", -1.25 if si else 0.0, 0.7)


func _process(_delta: float) -> void:
	if _muestra != null:
		_muestra.visible = (tipo == PEDESTAL and not abierta) or not Juego.actual.botines.get(clave, []).is_empty()


func se_puede() -> bool:
	return abierta and (tipo in [ARCA, GUARDIAN] or not Juego.actual.botines.get(clave, []).is_empty())


func usar() -> void:
	if tipo in [ARCA, GUARDIAN]:
		Juego.actual.abrir_botin(self, clave)
		return
	var hay: Array = Juego.actual.botines[clave]
	if Mochila.puedo_juntar(hay[0]):
		Juego.actual.pedir("saca", [clave, hay[0]])
	else:
		Juego.actual.mago.negar()
