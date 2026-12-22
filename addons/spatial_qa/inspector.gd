## One snapshot of world-space boxes and live doorway probes. Use metres, Y up.
extends RefCounted

const PENETRATION_M := 0.025
const CONTACT_M := 0.02
const EPS := 0.000001

var _ids := {}
var _boxes := {}
var _doors: Array[Dictionary] = []
var _errors: Array[Dictionary] = []


func _invalid(id: String, detail: String) -> void:
	_errors.append({"rule": "invalid.input", "subject": id, "detail": detail})


func _claim(id: String) -> bool:
	if id.strip_edges().is_empty() or _ids.has(id):
		_invalid(id, "Use a unique, nonblank ID.")
		return false
	_ids[id] = true
	return true


func add_mesh(id: String, node: MeshInstance3D, support := "") -> void:
	if not is_instance_valid(node) or node.mesh == null or not node.is_inside_tree():
		_invalid(id, "Provide a mesh instance in the scene tree.")
		return
	var bounds := node.mesh.get_aabb()
	add_box(id, node.global_transform.translated_local(bounds.get_center()), bounds.size, support)


func add_box(id: String, center: Transform3D, size: Vector3, support := "") -> void:
	_register(id, center, size, support, false)


func add_keepout(id: String, center: Transform3D, size: Vector3) -> void:
	_register(id, center, size, "", true)


func _register(id: String, center: Transform3D, size: Vector3, support: String, zone: bool) -> void:
	if not _claim(id):
		return
	if not center.is_finite() or not size.is_finite():
		_invalid(id, "Use finite geometry.")
		return
	var scaled := size * center.basis.get_scale().abs()
	if not scaled.is_finite() or scaled[scaled.min_axis_index()] <= 0.0:
		_invalid(id, "Dimensions and absolute scale must be positive.")
		return
	var b := Basis(center.basis.x.normalized(), center.basis.y.normalized(), center.basis.z.normalized())
	if not (b.transposed() * b).is_equal_approx(Basis.IDENTITY):
		_invalid(id, "Remove shear or degenerate axes.")
		return
	var xf := Transform3D(b, center.origin)
	_boxes[id] = {"id": id, "xf": xf, "size": scaled, "support": support, "zone": zone,
		"bounds": xf * AABB(-scaled * 0.5, scaled)}


## Threshold origin is the middle of the opening at floor level. Local +Z is the positive face.
func add_doorway(id: String, threshold: Transform3D, width: float, exclude: Array[RID] = []) -> void:
	if not _claim(id):
		return
	var b := threshold.basis
	var rotation := (b.transposed() * b).is_equal_approx(Basis.IDENTITY) and b.determinant() > 0
	if not threshold.is_finite() or not rotation or not b.y.is_equal_approx(Vector3.UP) \
			or not is_finite(width) or width <= 0.1:
		_invalid(id, "Use an upright, unscaled rotation and an opening wider than 0.10 m.")
		return
	_doors.append({"id": id, "xf": threshold, "width": width, "exclude": exclude.duplicate()})


func inspect(space: PhysicsDirectSpaceState3D = null, collision_mask := 1) -> Dictionary:
	var findings := _errors.duplicate(true)
	var solids := 0
	var contacts := 0
	var faces := 0
	var boxes := _boxes.values()
	for i in boxes.size():
		var a: Dictionary = boxes[i]
		if not a.zone:
			solids += 1
		if a.support != "" and _contact(a, findings):
			contacts += 1
		for j in range(i + 1, boxes.size()):
			var b: Dictionary = boxes[j]
			if (a.zone and b.zone) or not a.bounds.intersects(b.bounds):
				continue
			# Declared contact has its own, tighter tolerance.
			if (a.support == b.id or b.support == a.id) and not (a.zone or b.zone):
				continue
			var depth := _penetration(a, b)
			if depth > PENETRATION_M + EPS:
				findings.append({"rule": "keepout.blocked" if a.zone or b.zone else "solid.intersection",
					"subject": b.id if a.zone else a.id, "other": a.id if a.zone else b.id, "depth_m": snappedf(depth, EPS)})
	for door in _doors:
		if space == null or collision_mask <= 0 or collision_mask > 0xffffffff:
			findings.append({"rule": "invalid.input", "subject": door.id,
				"detail": "Doorways require a live physics space and nonzero 32-bit layer mask."})
			continue
		_check_door(door, space, collision_mask, findings)
		faces += 2
	return {"checked": {"solids": solids, "keepouts": boxes.size() - solids,
		"contacts": contacts, "door_faces": faces}, "findings": findings}


func _contact(a: Dictionary, findings: Array) -> bool:
	var host: Dictionary = _boxes.get(a.support, {})
	var finding := {"subject": a.id, "other": a.support}
	if host.is_empty() or host.zone or a.support == a.id:
		finding.merge({"rule": "invalid.input", "detail": "Name a different registered solid as support."})
		findings.append(finding)
		return false
	for box: Dictionary in [a, host]:
		if not box.xf.basis.y.abs().is_equal_approx(Vector3.UP):
			finding.merge({"rule": "invalid.input", "detail": "Support checks need upright boxes."})
			findings.append(finding)
			return false
	# Align heights to test actual footprint overlap, including yawed desks.
	var aligned := a.duplicate()
	var xf: Transform3D = a.xf
	xf.origin.y = host.xf.origin.y
	aligned.xf = xf
	var gap: float = a.bounds.position.y - host.bounds.end.y
	if _penetration(aligned, host) <= EPS:
		finding.rule = "support.missed"
	elif absf(gap) > CONTACT_M + EPS:
		finding.rule = "support.embedded" if gap < 0.0 else "support.floating"
		finding.gap_m = snappedf(gap, EPS)
	else:
		return true
	findings.append(finding)
	return true


func _check_door(door: Dictionary, space: PhysicsDirectSpaceState3D, mask: int, findings: Array) -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(door.width - 0.1, 1.8, 1.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.exclude = door.exclude
	q.collision_mask = mask
	for side: float in [-1.0, 1.0]:
		q.transform = door.xf.translated_local(Vector3(0, 1, side * 0.6))
		var hits := space.intersect_shape(q, 8)
		if hits.is_empty():
			continue
		var names: Array[String] = []
		for hit: Dictionary in hits:
			var body := hit.collider as Node
			var label := str(body.name) if body != null else "(unnamed)"
			if not names.has(label):
				names.append(label)
		names.sort()
		findings.append({"rule": "doorway.obstructed", "subject": door.id,
			"side": "+Z" if side > 0 else "-Z", "colliders": names})


static func _axes(xf: Transform3D) -> Array:
	return [xf.basis.x.normalized(), xf.basis.y.normalized(), xf.basis.z.normalized()]


## Separating-axis test; returns the minimum penetration depth (<= 0 means separated).
static func _penetration(a: Dictionary, b: Dictionary) -> float:
	var ax: Array = _axes(a["xf"])
	var bx: Array = _axes(b["xf"])
	var ha: Vector3 = a["size"] * 0.5
	var hb: Vector3 = b["size"] * 0.5
	var d: Vector3 = (b["xf"] as Transform3D).origin - (a["xf"] as Transform3D).origin
	var tests: Array = ax + bx
	for i in 3:
		for j in 3:
			var c: Vector3 = (ax[i] as Vector3).cross(bx[j])
			if c.length_squared() > 1e-6:
				tests.append(c.normalized())
	var best := INF
	for axis: Vector3 in tests:
		var ra := 0.0
		var rb := 0.0
		for i in 3:
			ra += absf(ha[i] * (ax[i] as Vector3).dot(axis))
			rb += absf(hb[i] * (bx[i] as Vector3).dot(axis))
		var o := ra + rb - absf(d.dot(axis))
		if o <= 0.0:
			return o
		best = minf(best, o)
	return best
