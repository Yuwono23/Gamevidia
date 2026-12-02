class_name UnitData
extends Resource

@export var display_name: String = "Unit"
@export var icon: Texture2D
@export var unit_scene: PackedScene
@export var cost: float = 20.0
@export var cooldown: float = 2.0
@export var role: StringName = &"melee"
@export var hold_offset: float = 0.0
@export var max_health: float = 100.0

@export_group("Manpower Limits")
## How much manpower is consumed when this unit is deployed.
@export var manpower_cost: float = 10.0
## If current manpower drops BELOW this number, this unit is locked out.
@export var required_manpower_threshold: float = 0.0 
