class_name Opciones
## Lo que cada uno elige en el menú de Escape. Se guarda en user://opciones.cfg.

const RITMO := ["latido", "nota", "perfecto", "aspira"]  # lo que suena para tocar a tiempo

static var ruta := "user://opciones.cfg"
static var general := 1.0
static var ritmo := 1.0
static var hechizos := 1.0
static var temblor := 1.0
static var completa := false
static var circulo := 0  # cómo se dibuja el ritmo: cuál de Circulo.ESTILOS
static var oido := 0  # cómo se oye: cuál de Sonidos.SENIALES
static var gesto := 0  # qué hace el mago: cuál de MagoCuerpo.GESTOS
static var _leidas := false


static func leer() -> void:
	if _leidas:
		return
	_leidas = true
	var c := ConfigFile.new()
	if c.load(ruta) != OK:
		return
	general = clampf(c.get_value("sonido", "general", 1.0), 0.0, 1.0)
	ritmo = clampf(c.get_value("sonido", "ritmo", 1.0), 0.0, 1.0)
	hechizos = clampf(c.get_value("sonido", "hechizos", 1.0), 0.0, 1.0)
	temblor = clampf(c.get_value("pantalla", "temblor", 1.0), 0.0, 1.0)
	circulo = clampi(c.get_value("pantalla", "circulo", 0), 0, Circulo.ESTILOS.size() - 1)
	oido = clampi(c.get_value("sonido", "oido", 0), 0, Sonidos.SENIALES.size() - 1)
	gesto = clampi(c.get_value("pantalla", "gesto", 0), 0, MagoCuerpo.GESTOS.size() - 1)
	completa = c.get_value("pantalla", "completa", false)
	if completa:
		poner_pantalla()


static func guardar() -> void:
	var c := ConfigFile.new()
	c.set_value("sonido", "general", general)
	c.set_value("sonido", "ritmo", ritmo)
	c.set_value("sonido", "hechizos", hechizos)
	c.set_value("pantalla", "temblor", temblor)
	c.set_value("pantalla", "completa", completa)
	c.set_value("pantalla", "circulo", circulo)
	c.set_value("sonido", "oido", oido)
	c.set_value("pantalla", "gesto", gesto)
	c.save(ruta)


static func poner_sonido() -> void:
	AudioServer.set_bus_volume_db(0, _db(general))
	AudioServer.set_bus_mute(0, general <= 0.0)


static func poner_pantalla() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if completa else DisplayServer.WINDOW_MODE_MAXIMIZED)


## Cuánto sumarle, en decibeles, a un sonido según de qué es.
static func volumen(sonido: String) -> float:
	return _db(ritmo if sonido in RITMO else hechizos)


## Al cuadrado: así la mitad de la barra se oye como la mitad.
static func _db(cuanto: float) -> float:
	return linear_to_db(maxf(0.0001, cuanto * cuanto))
