class_name PuffWeaponVisual
extends Node3D

var weapon_id := "rifle"
var muzzle: Node3D
var _color := "#FFB870"
var _accent := "#FFF3D6"


func setup(weapon: Dictionary) -> void:
	# 准备页往返会重复装配同一实例；先彻底拆除旧枪体，避免部件与枪口引用叠加。
	muzzle = null
	for child in get_children():
		remove_child(child)
		child.queue_free()
	weapon_id = str(weapon.get("id", "rifle"))
	_color = str(weapon.get("color", "#FFB870"))
	_accent = str(weapon.get("accent", "#FFF3D6"))
	_build()


func _muzzle_at(x: float, y: float = 0.1) -> void:
	var glow := PuffMeshKit.cylinder(self, Vector3(x, y, 0), 0.055, 0.1, _accent, 6, Vector3(0, 0, 90), 2.4, "MuzzleGlow")
	glow.scale = Vector3(0.8, 1.0, 0.8)
	muzzle = Node3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(x + 0.04, y, 0.0)
	add_child(muzzle)


func _grip(y: float = -0.15) -> void:
	PuffMeshKit.box(self, Vector3(0.03, y, 0), Vector3(0.11, 0.28, 0.13), _accent, Vector3(0, 0, -10), 0.0, "Grip")
	PuffMeshKit.box(self, Vector3(0.03, y + 0.11, 0), Vector3(0.16, 0.06, 0.15), "#3A3E52", Vector3.ZERO, 0.0, "GripBand")


func _build() -> void:
	match weapon_id:
		"pistol":
			PuffMeshKit.box(self, Vector3(0.24, 0.06, 0), Vector3(0.48, 0.13, 0.14), _color, Vector3.ZERO, 0.0, "Slide")
			PuffMeshKit.box(self, Vector3(0.45, 0.06, 0), Vector3(0.14, 0.09, 0.1), _accent, Vector3.ZERO, 0.6, "Tip")
			PuffMeshKit.box(self, Vector3(0.14, 0.16, 0), Vector3(0.2, 0.025, 0.12), "#3A3E52", Vector3.ZERO, 0.0, "Sight")
			PuffMeshKit.cylinder(self, Vector3(0.12, -0.02, 0.13), 0.07, 0.16, _accent, 7, Vector3(90, 0, 0), 0.25, "SeedCanister")
			_grip(-0.15)
			_muzzle_at(0.53)
		"smg":
			PuffMeshKit.box(self, Vector3(0.33, 0.09, 0), Vector3(0.56, 0.2, 0.2), _color, Vector3.ZERO, 0.0, "Body")
			PuffMeshKit.box(self, Vector3(0.62, 0.11, 0), Vector3(0.24, 0.09, 0.11), _accent, Vector3.ZERO, 0.5, "Shroud")
			PuffMeshKit.box(self, Vector3(0.14, -0.14, 0), Vector3(0.12, 0.3, 0.1), "#3A3E52", Vector3(0, 0, -12), 0.0, "Mag")
			PuffMeshKit.box(self, Vector3(-0.08, 0.09, 0), Vector3(0.22, 0.08, 0.13), _color, Vector3.ZERO, 0.0, "Stock")
			PuffMeshKit.box_between(self, Vector3(-0.18, 0.16, 0), Vector3(-0.32, 0.3, 0), 0.025, "#3A3E52", 0.0, "WireStock")
			PuffMeshKit.box(self, Vector3(0.36, 0.22, 0), Vector3(0.26, 0.04, 0.08), _accent, Vector3.ZERO, 0.5, "Rail")
			_grip(-0.12)
			_muzzle_at(0.75, 0.11)
		"rifle":
			PuffMeshKit.box(self, Vector3(0.36, 0.08, 0), Vector3(0.72, 0.2, 0.19), _color, Vector3.ZERO, 0.0, "Receiver")
			PuffMeshKit.box(self, Vector3(0.73, 0.11, 0), Vector3(0.42, 0.1, 0.11), _accent, Vector3.ZERO, 0.45, "BarrelShroud")
			PuffMeshKit.box(self, Vector3(0.86, 0.12, 0), Vector3(0.2, 0.045, 0.05), "#3A3E52", Vector3.ZERO, 0.0, "Barrel")
			PuffMeshKit.box(self, Vector3(-0.06, 0.09, 0), Vector3(0.32, 0.12, 0.15), _color, Vector3.ZERO, 0.0, "Stock")
			var leaf_fin := PuffMeshKit.ico(self, Vector3(-0.16, 0.2, 0), 0.16, _accent, 0.0, "LeafFin")
			leaf_fin.scale = Vector3(1.5, 0.22, 0.55)
			PuffMeshKit.box(self, Vector3(0.27, -0.15, 0), Vector3(0.14, 0.3, 0.11), "#3A3E52", Vector3(0, 0, -14), 0.0, "Mag")
			PuffMeshKit.box(self, Vector3(0.38, 0.25, 0), Vector3(0.34, 0.08, 0.11), _accent, Vector3.ZERO, 0.2, "Scope")
			PuffMeshKit.box(self, Vector3(0.38, 0.31, 0), Vector3(0.12, 0.03, 0.08), "#3A3E52", Vector3.ZERO, 0.0, "Sight")
			_grip(-0.13)
			_muzzle_at(1.0, 0.12)
		"shotgun":
			PuffMeshKit.box(self, Vector3(0.38, 0.1, 0), Vector3(0.72, 0.17, 0.21), _color, Vector3.ZERO, 0.0, "Receiver")
			PuffMeshKit.cylinder(self, Vector3(0.78, 0.13, 0.055), 0.065, 0.7, _accent, 8, Vector3(0, 0, 90), 0.0, "BarrelA")
			PuffMeshKit.cylinder(self, Vector3(0.78, 0.13, -0.055), 0.065, 0.7, _accent, 8, Vector3(0, 0, 90), 0.0, "BarrelB")
			PuffMeshKit.box(self, Vector3(0.57, -0.07, 0), Vector3(0.3, 0.11, 0.18), "#3A3E52", Vector3.ZERO, 0.0, "Pump")
			PuffMeshKit.box(self, Vector3(-0.09, 0.07, 0), Vector3(0.34, 0.14, 0.16), _color, Vector3.ZERO, 0.0, "Stock")
			_grip(-0.12)
			_muzzle_at(1.15, 0.13)
		"marksman":
			PuffMeshKit.box(self, Vector3(0.38, 0.08, 0), Vector3(0.74, 0.17, 0.16), _color, Vector3.ZERO, 0.0, "Receiver")
			PuffMeshKit.box(self, Vector3(0.93, 0.11, 0), Vector3(0.58, 0.07, 0.07), _accent, Vector3.ZERO, 0.4, "LongBarrel")
			PuffMeshKit.box(self, Vector3(-0.08, 0.08, 0), Vector3(0.36, 0.14, 0.14), _color, Vector3.ZERO, 0.0, "Stock")
			PuffMeshKit.cylinder(self, Vector3(0.38, 0.28, 0), 0.09, 0.42, "#3A3E52", 8, Vector3(0, 0, 90), 0.0, "Scope")
			PuffMeshKit.cylinder(self, Vector3(0.59, 0.28, 0), 0.105, 0.05, _accent, 8, Vector3(0, 0, 90), 1.0, "ScopeRing")
			PuffMeshKit.box(self, Vector3(1.16, 0.11, 0), Vector3(0.16, 0.12, 0.12), "#3A3E52", Vector3.ZERO, 0.0, "MuzzleBrake")
			PuffMeshKit.box(self, Vector3(0.24, -0.14, 0), Vector3(0.12, 0.26, 0.09), "#3A3E52", Vector3(0, 0, -8), 0.0, "Mag")
			_grip(-0.13)
			_muzzle_at(1.22, 0.11)
		"lmg":
			PuffMeshKit.box(self, Vector3(0.4, 0.12, 0), Vector3(0.84, 0.27, 0.25), _color, Vector3.ZERO, 0.0, "BoxBody")
			PuffMeshKit.box(self, Vector3(0.85, 0.13, 0), Vector3(0.4, 0.11, 0.12), _accent, Vector3.ZERO, 0.35, "Shroud")
			PuffMeshKit.cylinder(self, Vector3(0.3, -0.17, 0), 0.23, 0.13, "#3A3E52", 10, Vector3(0, 0, 90), 0.0, "Drum")
			PuffMeshKit.cylinder(self, Vector3(0.3, -0.17, 0.072), 0.16, 0.02, _accent, 10, Vector3(0, 0, 90), 0.4, "DrumCap")
			for i in 3:
				PuffMeshKit.cylinder(self, Vector3(0.08 + i * 0.09, -0.2, 0.16), 0.035, 0.07, _accent, 6, Vector3(90, 0, 0), 0.2, "BeltRound")
			PuffMeshKit.box(self, Vector3(-0.05, 0.12, 0), Vector3(0.3, 0.16, 0.18), _color, Vector3.ZERO, 0.0, "Stock")
			PuffMeshKit.box(self, Vector3(0.82, -0.15, 0.15), Vector3(0.05, 0.3, 0.04), "#3A3E52", Vector3(0, 0, 14), 0.0, "BipodA")
			PuffMeshKit.box(self, Vector3(0.82, -0.15, -0.15), Vector3(0.05, 0.3, 0.04), "#3A3E52", Vector3(0, 0, -14), 0.0, "BipodB")
			_grip(-0.13)
			_muzzle_at(1.08, 0.13)
		"launcher":
			PuffMeshKit.cylinder(self, Vector3(0.38, 0.1, 0), 0.13, 0.72, _color, 9, Vector3(0, 0, 90), 0.0, "Tube")
			PuffMeshKit.cylinder(self, Vector3(0.74, 0.1, 0), 0.18, 0.16, _accent, 9, Vector3(0, 0, 90), 0.8, "MuzzleRing")
			PuffMeshKit.cylinder(self, Vector3(0.18, -0.17, 0), 0.19, 0.12, "#3A3E52", 8, Vector3(0, 0, 90), 0.0, "Drum")
			PuffMeshKit.box(self, Vector3(-0.09, 0.08, 0), Vector3(0.28, 0.16, 0.17), _color, Vector3.ZERO, 0.0, "Stock")
			PuffMeshKit.box(self, Vector3(0.22, 0.25, 0), Vector3(0.2, 0.06, 0.1), _accent, Vector3.ZERO, 0.2, "Sight")
			PuffMeshKit.box(self, Vector3(0.58, -0.08, 0.16), Vector3(0.28, 0.05, 0.12), _accent, Vector3(0, 0, -18), 0.0, "LauncherFinA")
			PuffMeshKit.box(self, Vector3(0.58, -0.08, -0.16), Vector3(0.28, 0.05, 0.12), _accent, Vector3(0, 0, 18), 0.0, "LauncherFinB")
			_grip(-0.13)
			_muzzle_at(0.87, 0.1)
		"rail":
			PuffMeshKit.box(self, Vector3(0.42, 0.08, 0), Vector3(0.84, 0.11, 0.12), _color, Vector3.ZERO, 0.0, "Rail")
			PuffMeshKit.box(self, Vector3(0.53, 0.17, 0), Vector3(0.42, 0.045, 0.05), _accent, Vector3.ZERO, 1.7, "Coil")
			PuffMeshKit.box(self, Vector3(0.24, -0.05, 0), Vector3(0.12, 0.28, 0.1), "#3A3E52", Vector3(0, 0, -12), 0.0, "Mag")
			PuffMeshKit.box(self, Vector3(0.93, 0.13, 0.08), Vector3(0.22, 0.035, 0.035), _accent, Vector3(0, 0, 10), 1.4, "ProngA")
			PuffMeshKit.box(self, Vector3(0.93, 0.13, -0.08), Vector3(0.22, 0.035, 0.035), _accent, Vector3(0, 0, -10), 1.4, "ProngB")
			PuffMeshKit.box(self, Vector3(0.4, 0.14, 0), Vector3(0.2, 0.05, 0.08), "#3A3E52", Vector3.ZERO, 0.0, "Sight")
			PuffMeshKit.cylinder(self, Vector3(0.3, -0.12, 0.14), 0.06, 0.24, _accent, 7, Vector3(90, 0, 0), 0.8, "Capacitor")
			_grip(-0.11)
			_muzzle_at(1.04, 0.13)
		_:
			PuffMeshKit.box(self, Vector3(0.4, 0.1, 0), Vector3(0.8, 0.18, 0.16), _color, Vector3.ZERO, 0.0, "Default")
			_grip()
			_muzzle_at(0.82)


func muzzle_position() -> Vector3:
	if muzzle != null:
		return muzzle.global_position
	return global_position
