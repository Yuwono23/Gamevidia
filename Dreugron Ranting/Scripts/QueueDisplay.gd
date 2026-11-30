extends Label

@export var deployment_manager: DeploymentManager

func _ready() -> void:
	if deployment_manager == null:
		return
	deployment_manager.queue_changed.connect(_on_queue_changed)
	_on_queue_changed(deployment_manager.get_queue())

func _on_queue_changed(queue: Array) -> void:
	if queue.is_empty():
		text = ""
		return
	var names: Array[String] = []
	for data in queue:
		if data != null:
			names.append(data.display_name)
	text = "Queued: " + ", ".join(names)
