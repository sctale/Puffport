extends Control

# Control 节点才能收到 NOTIFICATION_ACCESSIBILITY_UPDATE；CanvasLayer 改为通过桥接刷新。
signal update_requested

func _notification(what: int) -> void:
	if what == Node.NOTIFICATION_ACCESSIBILITY_UPDATE:
		print("A11Y_BRIDGE_UPDATE")
		update_requested.emit()
