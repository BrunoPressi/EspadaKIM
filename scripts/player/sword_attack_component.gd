class_name SwordAttackComponent
extends Node2D

signal attack_started
signal attack_finished

const ACTION_ATTACK: StringName = &"attack"

@export_group("Ataque")
@export_range(0.05, 1.0, 0.01) var attack_duration: float = 0.16
@export_range(0.05, 2.0, 0.01) var attack_cooldown: float = 0.25
@export_range(-180.0, 180.0, 1.0) var swing_start_angle: float = -70.0
@export_range(-180.0, 180.0, 1.0) var swing_end_angle: float = 70.0

@export_group("Referências")
@export var hitbox: HitboxComponent
@export var slash_visual: Node2D

var _is_attacking: bool = false
var _can_attack: bool = true


func _ready() -> void:
	if slash_visual != null:
		slash_visual.visible = false


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed(ACTION_ATTACK):
		_try_attack()


func is_attacking() -> bool:
	return _is_attacking


func _try_attack() -> void:
	if not _can_attack or _is_attacking:
		return

	_perform_attack()


func _perform_attack() -> void:
	_is_attacking = true
	_can_attack = false
	attack_started.emit()

	if hitbox != null:
		hitbox.activate()

	_play_slash_tween()

	await get_tree().create_timer(attack_duration).timeout

	if hitbox != null:
		hitbox.deactivate()

	if slash_visual != null:
		slash_visual.visible = false

	_is_attacking = false
	attack_finished.emit()

	await get_tree().create_timer(attack_cooldown).timeout
	_can_attack = true


func _play_slash_tween() -> void:
	if slash_visual == null:
		return

	slash_visual.visible = true
	slash_visual.rotation_degrees = swing_start_angle
	slash_visual.modulate.a = 1.0

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(slash_visual, "rotation_degrees", swing_end_angle, attack_duration) \
		.set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_OUT)
	tween.tween_property(slash_visual, "modulate:a", 0.0, attack_duration) \
		.set_ease(Tween.EASE_IN)
