extends SceneTree

const Inspector := preload("res://addons/spatial_qa/inspector.gd")
const Workshop := preload("res://demo/workshop.tscn")
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _geometry() -> void:
	var qa := Inspector.new()
	var yaw := Basis(Vector3.UP, PI / 4)
	var plank := Vector3(3, 0.3, 0.2)
	qa.add_box("a", Transform3D(yaw, Vector3.ZERO), plank)
	qa.add_box("b", Transform3D(yaw, yaw.z * 0.3), plank)
	_check(qa.inspect().findings.is_empty(), "rotated near miss with overlapping world bounds")
	qa.add_box("c", Transform3D(yaw, -yaw.z * 0.1), plank)
	var hits: Array = qa.inspect().findings
	_check(hits.size() == 1 and hits[0].rule == "solid.intersection"
		and is_equal_approx(hits[0].depth_m, 0.1), "rotated penetration depth")

	qa = Inspector.new()
	qa.add_keepout("aisle", Transform3D.IDENTITY, Vector3.ONE)
	qa.add_keepout("crossing", Transform3D.IDENTITY, Vector3.ONE)
	qa.add_box("case", Transform3D(Basis.from_scale(Vector3(-2, 1, 1)), Vector3(1.4, 0, 0)), Vector3.ONE)
	hits = qa.inspect().findings
	_check(hits.size() == 2 and hits[0].subject == "case" and hits[1].rule == "keepout.blocked",
		"mirrored scale, no zone versus zone finding")

	qa = Inspector.new()
	qa.add_box("shelf", Transform3D.IDENTITY, Vector3(5, 1, 2))
	for i in 3:
		var gap: float = [-0.08, 0.02, 0.12][i]
		qa.add_box(str(i), Transform3D(Basis.IDENTITY, Vector3(i - 1, 1 + gap, 0)), Vector3.ONE, "shelf")
	qa.add_box("miss", Transform3D(Basis.IDENTITY, Vector3(4, 1, 0)), Vector3.ONE, "shelf")
	hits = qa.inspect().findings
	_check(hits.size() == 3 and hits[0].rule == "support.embedded" and is_equal_approx(hits[0].gap_m, -0.08)
		and hits[1].rule == "support.floating" and hits[2].rule == "support.missed",
		"signed support gaps, boundary contact and absent footprint")

	qa = Inspector.new()
	qa.add_box("nan", Transform3D.IDENTITY, Vector3(NAN, 1, 1))
	qa.add_box("flat", Transform3D.IDENTITY, Vector3.ZERO)
	qa.add_box("orphan", Transform3D.IDENTITY, Vector3.ONE, "unknown")
	qa.add_box("orphan", Transform3D.IDENTITY, Vector3.ONE)
	qa.add_doorway("narrow", Transform3D.IDENTITY, 0.09)
	qa.add_doorway("no space", Transform3D.IDENTITY, 1.0)
	hits = qa.inspect().findings
	_check(hits.size() == 6 and hits.all(func(f): return f.rule == "invalid.input"),
		"bad bounds, references, duplicate IDs, width and missing physics space")


func _run() -> void:
	_geometry()
	var body := StaticBody3D.new()
	body.name = "Cart"
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3.ONE * 0.25
	body.add_child(shape)
	body.position = Vector3(-0.65, 1, 0)
	root.add_child(body)
	await physics_frame
	await physics_frame
	var space := body.get_world_3d().direct_space_state
	var entry := Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO)
	var qa := Inspector.new()
	qa.add_doorway("door", entry, 1.2)
	var result := qa.inspect(space)
	_check(result.checked.door_faces == 2 and result.findings.size() == 1
		and result.findings[0].side == "-Z" and result.findings[0].colliders == ["Cart"], "rotated doorway")
	_check(qa.inspect(space, 2).findings.is_empty(), "collision layer mask")
	qa = Inspector.new()
	qa.add_doorway("door", entry, 1.2, [body.get_rid()])
	_check(qa.inspect(space).findings.is_empty(), "explicit body exclusion")
	body.free()

	var scene := Workshop.instantiate()
	root.add_child(scene)
	for i in 3:
		await physics_frame
	_check(scene.status.text.ends_with("5 findings") and "doorway.obstructed" in scene.results.text,
		"demo findings displayed")
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	scene._unhandled_key_input(key)
	for i in 3:
		await physics_frame
	_check(scene.fixed and scene.status.text.ends_with("0 findings"), "Space corrects the demo")
	scene.free()
	print("Spatial QA: %d/%d passed" % [checks - failures, checks])
	quit(1 if failures else 0)
