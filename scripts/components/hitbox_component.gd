class_name HitboxComponent
extends Area2D

signal hit_landed(target: Node2D)

@export_group("Combate")
@export_range(1, 1000, 1) var damage: int = 10
@export_range(0.0, 2000.0, 10.0) var knockback_force: float = 200.0

@export_group("Referências")
@export var collision_shape: CollisionShape2D

var _hit_targets: Array[Node2D] = []


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	deactivate()


func activate() -> void:
	_hit_targets.clear()
	monitoring = true
	if collision_shape != null:
		collision_shape.disabled = false


func deactivate() -> void:
	monitoring = false
	if collision_shape != null:
		collision_shape.disabled = true
	_hit_targets.clear()


func _on_area_entered(area: Area2D) -> void:
	_process_hit(area)


func _on_body_entered(body: Node2D) -> void:
	_process_hit(body)


func _process_hit(target: Node2D) -> void:
	if target == owner or target in _hit_targets:
		return

	_hit_targets.append(target)

	var knockback_direction: Vector2 = (target.global_position - global_position).normalized()
	var knockback: Vector2 = knockback_direction * knockback_force

	if target.has_method(&"take_damage"):
		target.call(&"take_damage", damage, knockback)

	hit_landed.emit(target)
