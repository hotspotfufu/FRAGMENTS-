class_name ModelFit
extends RefCounted
## Helpers for imported models whose size, origin or facing we don't control
## (Meshy/Higgsfield exports, Sketchfab/Fab downloads, scans).


## Transform of `node` relative to `root`, without needing either to be in the tree.
static func relative_transform(node: Node, root: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != root:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


## Combined bounds of every mesh under `root`, in root's local space
## (root's own transform is not included).
static func local_aabb(root: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for n in _descendants(root):
		if n is VisualInstance3D and not (n is Light3D):
			var a: AABB = (n as VisualInstance3D).get_aabb()
			if a.size == Vector3.ZERO:
				continue
			var box: AABB = relative_transform(n, root) * a
			if first:
				result = box
				first = false
			else:
				result = result.merge(box)
	return result


## Scale `model` uniformly so it is `height` tall, with its feet on y=0 and
## centred on x/z. `yaw` turns it (use PI for models that face +Z).
static func fit_to_height(model: Node3D, height: float, yaw: float = 0.0) -> float:
	var box := local_aabb(model)
	if box.size.y <= 0.0001:
		return 1.0
	var s := height / box.size.y
	_place(model, box, s, yaw)
	return s


## Same as fit_to_height, but by the larger horizontal side.
static func fit_to_width(model: Node3D, width: float, yaw: float = 0.0) -> float:
	var box := local_aabb(model)
	var w := maxf(box.size.x, box.size.z)
	if w <= 0.0001:
		return 1.0
	var s := width / w
	_place(model, box, s, yaw)
	return s


static func _place(model: Node3D, box: AABB, s: float, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s)
	var anchor := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	model.transform = Transform3D(b, -(b * anchor))


static func _descendants(root: Node) -> Array[Node]:
	var out: Array[Node] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out


static func find_first_mesh(root: Node) -> MeshInstance3D:
	for n in _descendants(root):
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			return n as MeshInstance3D
	return null


## Turn off shadow casting on everything under root (cheap props, grass).
static func set_cast_shadows(root: Node, mode: GeometryInstance3D.ShadowCastingSetting) -> void:
	for n in _descendants(root):
		if n is GeometryInstance3D:
			(n as GeometryInstance3D).cast_shadow = mode


## Static trimesh collision for every mesh under root (for props like the house).
static func add_trimesh_collision(root: Node3D, layer: int = 1) -> void:
	for n in _descendants(root):
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var mi := n as MeshInstance3D
			var body := StaticBody3D.new()
			body.collision_layer = layer
			body.collision_mask = 0
			var cs := CollisionShape3D.new()
			cs.shape = mi.mesh.create_trimesh_shape()
			body.add_child(cs)
			mi.add_child(body)
