class_name HealthComponent
extends Node

signal health_changed(current_health: int, max_health: int)
signal damaged(amount: int)
signal died

@export_group("Vida")
@export_range(1, 10000, 1) var max_health: int = 50

var current_health: int = 50


func _ready() -> void:
	current_health = max_health


func apply_damage(amount: int) -> void:
	if amount <= 0 or current_health <= 0:
		return

	current_health = maxi(current_health - amount, 0)
	damaged.emit(amount)
	health_changed.emit(current_health, max_health)

	if current_health == 0:
		died.emit()


func is_alive() -> bool:
	return current_health > 0


func reset_health() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)
