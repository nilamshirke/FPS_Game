extends Node3D
class_name Pickup

@onready var platform: CSGCylinder3D = $Base/Platform
@onready var mesh_holder: Node3D = $MeshHolder

const READY_MATERIAL = preload("res://scenes/resources/pickup_ready.tres")
const NOT_READY_MATERIAL = preload("res://scenes/resources/pickup_not_ready.tres")

enum PickupTypes{
	HEALTH,
	GRENADE
}

var pickup_type : PickupTypes

func _ready() -> void:
	match pickup_type:
		PickupTypes.HEALTH:
			var mesh = load("res://models/medkit.glb").instantiate()
			mesh.scale = Vector3(0.3, 0.3, 0.3)
			mesh_holder.add_child(mesh)
		PickupTypes.GRENADE:
			var mesh = load("res://models/Grenade.glb").instantiate()
			mesh.scale = Vector3(0.04, 0.04, 0.04)
			mesh_holder.add_child(mesh)

func cooldown_started():
	platform.material = NOT_READY_MATERIAL
	mesh_holder.hide()

func cooldown_ended():
	platform.material = READY_MATERIAL
	mesh_holder.show()
