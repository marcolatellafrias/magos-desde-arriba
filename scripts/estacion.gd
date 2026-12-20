class_name Estacion
extends Usable
## El caldero y el yunque. Cambian la lista de cosas que se hacen y cómo responde cada golpe; el
## minijuego es el mismo (Faena).

var cual := "caldero"
var _fuego: CPUParticles3D
var _caldo: MeshInstance3D
var _martillo := Node3D.new()
var _pega := 0.0


func _ready() -> void:
	alcance = 2.4
	blanco = 1.5
	_chocar(0.85, 1.2)
	var luz := OmniLight3D.new()
	luz.omni_range = 5.0
	luz.light_energy = 1.2
	add_child(luz)
	add_child(_martillo)
	if cual == "caldero":
		_armar_caldero()
		luz.light_color = Color(0.4, 1.0, 0.5)
		luz.light_energy = 0.8
		luz.position.y = 2.2
	else:
		_armar_yunque()
		luz.light_color = Color(1.0, 0.55, 0.25)
		luz.position = Vector3(0, 1.6, -0.4)
	add_child(_fuego)


func _armar_caldero() -> void:
	titulo = "Caldero: pociones"
	for i in 5:
		var a := TAU * i / 5.0
		var l := _pieza(Efectos.cono(0.08, 0.07, 0.8), Color(0.3, 0.19, 0.12), Vector3(cos(a) * 0.35, 0.1, sin(a) * 0.35))
		l.rotation = Vector3(sin(a) * 1.3, 0, -cos(a) * 1.3)
	var hierro := Color(0.2, 0.2, 0.24)
	_pieza(Efectos.cono(0.4, 0.75, 0.35), hierro, Vector3(0, 0.42, 0))
	_pieza(Efectos.cono(0.75, 0.68, 0.4), hierro.lightened(0.05), Vector3(0, 0.79, 0))
	_pieza(Efectos.cono(0.78, 0.78, 0.1), hierro.lightened(0.15), Vector3(0, 1.0, 0))
	_caldo = _pieza(Efectos.cono(0.64, 0.64, 0.03), Color(0.12, 0.5, 0.22), Vector3(0, 1.06, 0))
	var m: StandardMaterial3D = _caldo.material_override
	m.emission_enabled = true
	m.emission = m.albedo_color
	m.emission_energy_multiplier = 0.3
	_fuego = Efectos.estela(Poderes.FUEGO, 0.3, 12)
	_fuego.position.y = 0.15


func _armar_yunque() -> void:
	titulo = "Yunque: herrería"
	_pieza(Efectos.cono(0.42, 0.38, 0.5), Color(0.35, 0.23, 0.14), Vector3(0, 0.25, 0))
	var hierro := Color(0.36, 0.38, 0.44)
	_pieza(Efectos.caja(Vector3(0.6, 0.12, 0.4)), hierro.darkened(0.2), Vector3(0, 0.55, 0))
	_pieza(Efectos.caja(Vector3(0.34, 0.16, 0.26)), hierro.darkened(0.1), Vector3(0, 0.68, 0))
	_pieza(Efectos.caja(Vector3(0.85, 0.2, 0.4)), hierro, Vector3(0, 0.86, 0))
	_pieza(Efectos.cono(0.14, 0.02, 0.45), hierro, Vector3(-0.62, 0.87, 0)).rotation.z = PI / 2.0
	# La fragua, atrás.
	_pieza(Efectos.caja(Vector3(1.5, 0.8, 0.8)), Color(0.4, 0.36, 0.38), Vector3(0, 0.4, -1.1), "piedra")
	_pieza(Efectos.cono(0.5, 0.3, 1.1), Color(0.34, 0.3, 0.33), Vector3(0, 1.6, -1.25), "piedra")
	_pieza(Efectos.caja(Vector3(0.9, 0.06, 0.45)), Color(1.0, 0.4, 0.1), Vector3(0, 0.82, -1.0))
	_fuego = Efectos.estela(Poderes.FUEGO, 0.35, 14)
	_fuego.position = Vector3(0, 0.95, -1.0)
	_martillo.position = Vector3(0.75, 0.95, 0.25)
	_pieza(Efectos.cono(0.035, 0.03, 0.6), Color(0.5, 0.33, 0.2), Vector3(-0.3, 0, 0), "", _martillo).rotation.z = PI / 2.0
	_pieza(Efectos.caja(Vector3(0.16, 0.3, 0.16)), hierro.lightened(0.1), Vector3(-0.6, 0, 0), "", _martillo)


func usar() -> void:
	Juego.actual.taller.abrir(self)


func sonar(calidad: int, lugar: int) -> void:
	var s := Juego.actual.sonidos
	if calidad == Conjuro.MAL:
		s.tocar("puf", 1.2, -8.0)
		return
	s.tocar("nota", [1.0, 1.2, 1.335, 1.5, 1.8, 2.0][lugar % 6], -5.0)
	if calidad == Conjuro.PERFECTO:
		s.tocar("perfecto", 1.2, -9.0)


## Da lo que salió, o lo que pasa si salió mal. Devuelve qué decir.
func entregar(receta: Dictionary, calidad: int) -> String:
	var j := Juego.actual
	if calidad == 0:  # al caldero lo arruina el tiempo: te deja bebé; al yunque, el fuego
		var con := Poderes.TIEMPO if cual == "caldero" else Poderes.FUEGO
		j.mago.conjuro.cortar()
		j.mago._al_pifiar([con, con, con], "Salió mal")
		return ""
	j.sonidos.tocar("perfecto", [0.8, 1.0, 1.35][calidad - 1], -2.0)
	if receta.sale == "mejora":
		var b: Dictionary = Mochila.puesto.baston
		b["m"] = mini(Items.MEJORA_MAXIMA, b.get("m", 0) + calidad)
		return "Tu bastón quedó en +%d" % b.m
	var item := Items.nuevo(receta.sale)
	if Items.de(item).clase == Items.POCION:
		item["q"] = calidad
	elif Items.de(item).clase == Items.BASTON and calidad > 1:
		item["m"] = calidad - 1
	if not Mochila.agregar(item):
		j.tirar_item(item)
		return "No te entró: quedó en el piso"
	return "Salió: " + Items.nombre(item)


## Sube del caldero o del yunque, y va a parar a tus manos.
func _mostrar_salida(tipo: String, alto := 1.5) -> void:
	var j := Juego.actual
	var f := Obrador.figura(tipo, 1.4 if Items.TIPOS[tipo].clase == Items.BASTON else 0.8)
	j.add_child(f)
	f.global_position = global_position + Vector3.UP * alto
	j.efectos.chispas(f.global_position, Obrador.COLORES[2], 30, 5.0, 0.12, Vector3.UP)
	var t := f.create_tween()
	t.tween_property(f, "position:y", 3.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(f, "rotation:y", TAU, 1.1)
	t.tween_method(func(u: float) -> void:
		f.global_position = (global_position + Vector3.UP * 3.0).lerp(j.mago.global_position + Vector3.UP, u)
		f.scale = Vector3.ONE * (1.0 - 0.8 * u), 0.0, 1.0, 0.3)
	t.tween_callback(f.queue_free)


## Cómo responde a cada nota.
func latir(calidad: int, color: Color) -> void:
	var j := Juego.actual
	var bien := calidad != Conjuro.MAL
	if cual == "caldero":
		var m: StandardMaterial3D = _caldo.material_override
		m.albedo_color = m.albedo_color.lerp(color.darkened(0.35) if bien else Color(0.25, 0.2, 0.15), 0.4)
		m.emission = m.albedo_color
		var arriba := global_position + Vector3.UP * 1.15
		if bien:
			j.efectos.chispas(arriba, color, 2 + 8 * calidad, 4.0, 0.08, Vector3.UP)
		else:
			j.efectos.humo(arriba, 7, 0.6)
		return
	_pega = 1.0
	if bien:
		j.efectos.chispas(global_position + Vector3.UP, Color(1, 0.7, 0.3), 2 + 12 * calidad, 6.0, 0.14, Vector3.UP)
		j.efectos.sacudir(0.06)
		j.sonidos.tocar("golpe", 1.5, -8.0)
	else:
		j.sonidos.tocar("chof", 0.8, -4.0)


func _process(delta: float) -> void:
	_pega = maxf(0.0, _pega - delta * 5.0)
	_martillo.rotation.z = _pega - 1.0
	if _caldo != null:
		_caldo.position.y = 1.06 + sin(Time.get_ticks_msec() * 0.004) * 0.015
		_caldo.rotation.y += delta
