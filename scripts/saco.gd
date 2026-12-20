class_name Saco
extends Usable
## Lo que lleva encima un muerto: se abre con un clic, como un cofre. Sigue al cuerpo; si el cuerpo
## de un bicho se rompe, lo que le quedaba cae al piso. Los de un mago duran hasta que vuelva.

const DURA := 60.0

var clave := ""
var mago: Mago
var cadaver: Cadaver
var _t := 0.0


func _ready() -> void:
	blanco = 1.3
	if cadaver != null:
		cadaver.guarda = true


func _process(delta: float) -> void:
	_t += delta
	var j := Juego.actual
	var cosas: Array = j.botines.get(clave, [])
	if mago != null:
		if not is_instance_valid(mago) or not mago.espera_vida:
			j.soltar_saco(clave)
			return
		titulo = mago.nombre + ("" if not cosas.is_empty() else " (vacío)")
		global_position = mago.global_position * Vector3(1, 0, 1)
		return
	if not is_instance_valid(cadaver) or cadaver.is_queued_for_deletion():
		if Red.manda():
			for c: Dictionary in cosas:
				if not c.has("suelto"):
					j._cae(c, global_position + Vector3.UP * 0.6, global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))
		j.soltar_saco(clave)
		return
	global_position = cadaver.donde() * Vector3(1, 0, 1)
	if cosas.is_empty() or _t > DURA:
		cadaver.guarda = false
		cadaver._t = minf(cadaver._t, 10.0)
		j.soltar_saco(clave)


func se_puede() -> bool:
	return true


func usar() -> void:
	Juego.actual.abrir_botin(self, clave)
