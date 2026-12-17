class_name TrainingDummy
extends CharacterBody2D

@export_group("Física e Knockback")
@export_range(0.0, 5.0, 0.1) var gravity_scale: float = 1.0
@export_range(100.0, 5000.0, 50.0) var knockback_friction: float = 1200.0
@export_range(0.0, 600.0, 10.0) var knockback_lift: float = 140.0

@export_group("Feedback Visual")
@export var hit_flash_color: Color = Color(1.0, 0.3, 0.3, 1.0)
@export_range(0.05, 0.5, 0.01) var hit_flash_duration: float = 0.14
@export_range(0.2, 5.0, 0.1) var respawn_delay: float = 1.0

@export_group("Referências")
@export var health_component: HealthComponent
@export var visual_node: Node2D
@export var health_label: Label

var _flash_tween: Tween
var _is_dead: bool = false


func _ready() -> void:
	if health_component != null:
		health_component.health_changed.connect(_on_health_changed)
		health_component.died.connect(_on_died)
		_update_health_label(health_component.current_health, health_component.max_health)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * gravity_scale * delta

	velocity.x = move_toward(velocity.x, 0.0, knockback_friction * delta)
	move_and_slide()


func take_damage(amount: int, knockback: Vector2) -> void:
	if _is_dead:
		return

	var horizontal_dir: float = signf(knockback.x)
	if is_zero_approx(horizontal_dir):
		horizontal_dir = 1.0

	velocity.x = horizontal_dir * knockback.length()
	velocity.y = -knockback_lift

	_play_hit_flash()

	if health_component != null:
		health_component.apply_damage(amount)


func _play_hit_flash() -> void:
	if visual_node == null:
		return

	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()

	visual_node.modulate = hit_flash_color
	visual_node.scale = Vector2(1.15, 0.85)

	_flash_tween = create_tween()
	_flash_tween.set_parallel(true)
	_flash_tween.tween_property(visual_node, "modulate", Color.WHITE, hit_flash_duration)
	_flash_tween.tween_property(visual_node, "scale", Vector2.ONE, hit_flash_duration) \
		.set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)


func _on_health_changed(current_health: int, max_health: int) -> void:
	_update_health_label(current_health, max_health)


func _on_died() -> void:
	_is_dead = true

	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()

	if health_label != null:
		health_label.text = "KO!"

	if visual_node != null:
		visual_node.scale = Vector2.ONE
		visual_node.modulate = Color(1.0, 1.0, 1.0, 0.35)

	await get_tree().create_timer(respawn_delay).timeout

	_is_dead = false

	if health_component != null:
		health_component.reset_health()

	if visual_node != null:
		visual_node.modulate = Color.WHITE


func _update_health_label(current_health: int, max_health: int) -> void:
	if health_label != null:
		health_label.text = "%d / %d" % [current_health, max_health]
