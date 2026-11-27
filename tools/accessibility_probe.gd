extends SceneTree


func _init() -> void:
	print("AccessibilityServer constants: ", ClassDB.class_get_integer_constant_list("AccessibilityServer"))
	for class_name_value in ["Control", "Button", "Label"]:
		print("== %s ==" % class_name_value)
		for property in ClassDB.class_get_property_list(class_name_value):
			var property_name := str(property.get("name", ""))
			if property_name.contains("accessibility") or property_name.contains("focus"):
				print(property_name)
	quit(0)
