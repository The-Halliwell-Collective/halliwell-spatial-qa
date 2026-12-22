extends Node3D

const Inspector := preload("res://addons/spatial_qa/inspector.gd")
const INK := Color("eaf3ff")
const MINT := Color("70ebcf")
const ALERT := Color("ff9466")
const DOOR := Vector3(-1.95, 0, -1.45)
const AISLE := Vector3(-0.9, 0.9, 1.05)
const CLEARANCE := Vector3(3.7, 1.8, 1.15)

var fixed := OS.get_cmdline_user_args().has("--fixed")
var crate := StaticBody3D.new()
var bench: MeshInstance3D
var meter: MeshInstance3D
var radio: MeshInstance3D
var parcel: MeshInstance3D
var bin: MeshInstance3D
var status: Label
var results: Label
var pending := false


func _ready() -> void:
	_view()
	_block(Vector3(0, -0.11, 0), Vector3(6.7, 0.22, 4.3), Color("53728c"))
	for x in [-0.8, 0.8]:
		_block(DOOR + Vector3(x, 1.1, 0), Vector3(0.14, 2.2, 0.18), MINT)
	_block(DOOR + Vector3.UP * 2.25, Vector3(1.74, 0.14, 0.18), MINT)
	_block(Vector3(AISLE.x, 0, AISLE.z), Vector3(CLEARANCE.x, 0.02, CLEARANCE.z), MINT)
	crate.name = "Crate"
	add_child(crate)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.76, 1.05, 0.76)
	crate.add_child(shape)
	_block(Vector3.ZERO, shape.shape.size, ALERT, crate)
	bench = _block(Vector3(1.5, 0.45, -0.93), Vector3(2.6, 0.9, 1.18), INK)
	meter = _block(Vector3.ZERO, Vector3(0.68, 0.5, 0.62), ALERT)
	radio = _block(Vector3.ZERO, Vector3(0.8, 0.58, 0.62), ALERT)
	parcel = _block(Vector3.ZERO, Vector3(0.92, 0.68, 0.88), ALERT)
	bin = _block(Vector3(1.78, 0.52, 1.08), Vector3(1.02, 1.04, 0.94), Color("889fca"))
	_place()


func _place() -> void:
	crate.position = Vector3(-0.55 if fixed else DOOR.x, 0.525, -0.85)
	meter.position = Vector3(0.88, 1.15 if fixed else 1.07, -0.93)
	radio.position = Vector3(2.1, 1.19 if fixed else 1.52, -0.93)
	parcel.position = Vector3(-2.65 if fixed else 0.96, 0.34, -0.05 if fixed else 1.08)
	# Let the physics server sync the moved crate before requesting the check.
	await get_tree().physics_frame
	pending = true


func _physics_process(_delta: float) -> void:
	if not pending:
		return
	pending = false
	var qa := Inspector.new()
	qa.add_mesh("Bench", bench)
	qa.add_mesh("Meter", meter, "Bench")
	qa.add_mesh("Radio", radio, "Bench")
	qa.add_mesh("Parcel", parcel)
	qa.add_mesh("Bin", bin)
	qa.add_keepout("Aisle", Transform3D(Basis.IDENTITY, AISLE), CLEARANCE)
	qa.add_doorway("Entry", Transform3D(Basis.IDENTITY, DOOR), 1.46)
	var report := qa.inspect(get_world_3d().direct_space_state)
	print(JSON.stringify(report))
	status.text = "%s   /   %d findings" % ["Corrected" if fixed else "Original", report.findings.size()]
	status.modulate = MINT if report.findings.is_empty() else ALERT
	results.text = ""
	for f: Dictionary in report.findings:
		var target := str(f.get("other", ", ".join(f.get("colliders", []))))
		results.text += "%s   /   %s\n%s\n\n" % [f.subject, target, f.rule]
	if report.findings.is_empty():
		results.text = "Both approaches clear\nAisle clear\nNo overlapping boxes\nBoth devices on the bench"

	if DisplayServer.get_name() == "headless" and get_tree().current_scene == self:
		get_tree().quit()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		fixed = not fixed
		_place()


func _block(at: Vector3, size: Vector3, color: Color, parent: Node = self) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = size
	mesh.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh


func _view() -> void:
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.6
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("0b1521")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("b8d3eb")
	camera.environment.ambient_light_energy = 0.4
	add_child(camera)
	camera.look_at_from_position(Vector3(5, 8, 12), Vector3(0, 0.6, 0))
	camera.translate_object_local(Vector3(2.03, 0, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -32, 0)
	sun.light_energy = 0.55
	sun.shadow_enabled = true
	add_child(sun)
	_label("HALLIWELL    /    SPATIAL QA", 40, 30, 14, MINT)
	_label("Workshop inspection", 38, 56, 32)
	status = _label("", 685, 145, 21)
	results = _label("", 685, 205, 17)
	_label("SPACE    Switch layout and recheck", 40, 610, 17)
	_label("Teal marks the doorway and aisle. Orange marks movable items.", 40, 640, 14, Color("b6cbde"))


func _label(value: String, x: int, y: int, size: int, color := INK) -> Label:
	var label := Label.new()
	label.position = Vector2(x, y)
	label.text = value
	label.modulate = color
	label.add_theme_font_size_override("font_size", size)
	add_child(label)
	return label
