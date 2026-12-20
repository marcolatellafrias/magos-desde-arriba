class_name Iconos
extends Node
## Le saca una foto a cada ítem para la cuadrícula, y tiene un pedestal donde gira el que estás mirando.

const PUNTO := 96  # píxeles por casillero

var _fotos := {}
var _vitrina: SubViewport
var _en_vitrina := ""
var _gira: Node3D


func foto(tipo: String) -> Texture2D:
	if not _fotos.has(tipo):
		var sv := _cuarto(Items.tamano(tipo) * PUNTO, tipo)
		sv.render_target_update_mode = SubViewport.UPDATE_ONCE
		_fotos[tipo] = sv.get_texture()
	return _fotos[tipo]


## El mismo modelo, girando.
func girando(tipo: String) -> Texture2D:
	if tipo != _en_vitrina:
		if _vitrina != null:
			_vitrina.queue_free()
		_en_vitrina = tipo
		_vitrina = _cuarto(Vector2i(300, 300), tipo)
		_vitrina.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		_gira = _vitrina.get_meta("cosa")
	return _vitrina.get_texture()


func _process(delta: float) -> void:
	if is_instance_valid(_gira):
		_gira.rotation.y += delta * 1.6


func _cuarto(tam: Vector2i, tipo: String) -> SubViewport:
	var sv := SubViewport.new()
	sv.size = tam
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	add_child(sv)
	var cosa := Node3D.new()
	var m := Items.modelo(tipo)
	cosa.add_child(m)
	sv.add_child(cosa)
	var caja := Iconos.medir(cosa)
	m.position -= caja.get_center()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 1.0)
	e.ambient_light_energy = 0.7
	var w := WorldEnvironment.new()
	w.environment = e
	sv.add_child(w)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-40, -35, 0)
	sol.light_energy = 1.3
	sv.add_child(sol)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var ancho := Vector2(caja.size.x, caja.size.z).length() if tam.x == tam.y and tam.x == 300 else caja.size.x
	cam.size = maxf(caja.size.y + caja.size.z * 0.35, ancho * tam.y / tam.x) * 1.18
	sv.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.2, 4.0), Vector3.ZERO)
	sv.set_meta("cosa", cosa)
	return sv


static func medir(n: Node3D) -> AABB:
	var res := AABB()
	var primera := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var p: Node = m
		while p != n:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var c := t * m.get_aabb()
		res = c if primera else res.merge(c)
		primera = false
	return res
