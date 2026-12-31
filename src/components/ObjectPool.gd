extends Node
## Reusable object pool to minimize runtime allocations on low-end Android devices.
class_name ObjectPool

var _factory: Callable
var _parent: Node
var _available: Array = []
var _active: Array = []
var total_created: int = 0

func setup(factory: Callable, parent: Node, initial_size: int = 16) -> void:
	_factory = factory
	_parent = parent
	for i in range(initial_size):
		var obj: Node = _factory.call()
		obj.set_meta("_in_pool", true)
		_deactivate(obj)
		_parent.add_child(obj)
		_available.append(obj)
		total_created += 1

func acquire() -> Node:
	var obj: Node = null
	while _available.size() > 0:
		var cand: Node = _available.pop_back()
		if is_instance_valid(cand):
			obj = cand
			break
	if obj == null:
		obj = _factory.call()
		_parent.add_child(obj)
		total_created += 1
	obj.set_meta("_in_pool", false)
	if obj is CanvasItem:
		obj.visible = true
	obj.set_process(true)
	obj.set_physics_process(true)
	_active.append(obj)
	return obj

func release(obj: Node) -> void:
	if not is_instance_valid(obj) or obj.get_meta("_in_pool", false):
		return
	obj.set_meta("_in_pool", true)
	_deactivate(obj)
	_active.erase(obj)
	_available.append(obj)

func release_all() -> void:
	var copy := _active.duplicate()
	for obj in copy:
		release(obj)

func _deactivate(obj: Node) -> void:
	if obj is CanvasItem:
		obj.visible = false
	obj.set_process(false)
	obj.set_physics_process(false)

func get_stats() -> Dictionary:
	return {
		"available": _available.size(),
		"active": _active.size(),
		"total_created": total_created,
	}
