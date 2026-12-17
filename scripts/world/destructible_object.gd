@tool
class_name DestructibleObject
extends StaticBody2D

signal broken(object_position: Vector2)

@export_group("Dimensões e Visual")
@export var object_size: Vector2 = Vector2(40.0, 40.0):
	set(value):
		object_size = Vector2(maxf(value.x, 8.0), maxf(value.y, 8.0))
		_apply_object_properties()

@export var object_color: Color = Color(0.62, 0.4, 0.2, 1.0):
	set(value):
		object_color = value
		_apply_object_properties()

@export var damaged_color: Color = Color(0.42, 0.25, 0.12, 1.0)

@export_group("Feedback Visual")
@export var hit_flash_color: Color = Color(1.0, 0.85, 0.65, 1.0)
@export_range(0.05, 0.5, 0.01) var hit_flash_duration: float = 0.12
@export_range(0.0, 20.0, 0.5) var shake_intensity: float = 5.0
@export_range(0.1, 1.0, 0.02) var break_duration: float = 0.25

@export_group("Barra de Vida")
@export var health_bar_size: Vector2 = Vector2(36.0, 6.0):
	set(value):
		health_bar_size = Vector2(maxf(value.x, 8.0), maxf(value.y, 2.0))
		_apply_object_properties()

@export_range(2.0, 40.0, 1.0) var health_bar_offset_y: float = 10.0:
	set(value):
		health_bar_offset_y = value
		_apply_object_properties()

@export var show_health_bar_when_full: bool = true

@export_group("Referências")
@export var health_component: HealthComponent
@export var collision_shape: CollisionShape2D
@export var visual_node: Node2D
@export var visual_rect: ColorRect
@export var health_bar: ProgressBar

var _is_broken: bool = false
var _hit_tween: Tween
var _base_visual_position: Vector2 = Vector2.ZERO


func _ready() -> void:
	_apply_object_properties()

	if visual_node != null:
		_base_visual_position = visual_node.position

	if Engine.is_editor_hint():
		return

	if health_component != null:
		health_component.health_changed.connect(_on_health_changed)
		health_component.died.connect(_on_died)
		_update_health_bar(health_component.current_health, health_component.max_health)


func take_damage(amount: int, knockback: Vector2) -> void:
	if _is_broken:
		return

	_play_hit_feedback(knockback)

	if health_component != null:
		health_component.apply_damage(amount)


func _apply_object_properties() -> void:
	if not is_node_ready():
		return

	if collision_shape != null:
		var rect_shape: RectangleShape2D = RectangleShape2D.new()
		rect_shape.size = object_size
		collision_shape.shape = rect_shape

	if visual_rect != null:
		var half_size: Vector2 = object_size * 0.5
		visual_rect.offset_left = -half_size.x
		visual_rect.offset_top = -half_size.y
		visual_rect.offset_right = half_size.x
		visual_rect.offset_bottom = half_size.y
		visual_rect.color = object_color

	if health_bar != null:
		var bar_half_width: float = health_bar_size.x * 0.5
		var top_y: float = -(object_size.y * 0.5) - health_bar_offset_y - health_bar_size.y
		health_bar.offset_left = -bar_half_width
		health_bar.offset_top = top_y
		health_bar.offset_right = bar_half_width
		health_bar.offset_bottom = top_y + health_bar_size.y


func _play_hit_feedback(knockback: Vector2) -> void:
	if visual_node == null:
		return

	if _hit_tween != null and _hit_tween.is_running():
		_hit_tween.kill()

	var push_dir: float = signf(knockback.x)
	if is_zero_approx(push_dir):
		push_dir = 1.0

	visual_node.modulate = hit_flash_color
	visual_node.scale = Vector2(1.12, 0.88)
	visual_node.position = _base_visual_position + Vector2(push_dir * shake_intensity, 0.0)

	_hit_tween = create_tween()
	_hit_tween.set_parallel(true)
	_hit_tween.tween_property(visual_node, "modulate", Color.WHITE, hit_flash_duration)
	_hit_tween.tween_property(visual_node, "scale", Vector2.ONE, hit_flash_duration) \
		.set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	_hit_tween.tween_property(visual_node, "position", _base_visual_position, hit_flash_duration) \
		.set_trans(Tween.TRANS_SINE) \
		.set_ease(Tween.EASE_OUT)


func _on_health_changed(current_health: int, max_health: int) -> void:
	_update_health_bar(current_health, max_health)

	if visual_rect == null or max_health <= 0:
		return

	var damage_ratio: float = 1.0 - (float(current_health) / float(max_health))
	visual_rect.color = object_color.lerp(damaged_color, clampf(damage_ratio, 0.0, 1.0))


func _update_health_bar(current_health: int, max_health: int) -> void:
	if health_bar == null:
		return

	health_bar.max_value = max_health
	health_bar.value = current_health
	health_bar.visible = current_health > 0 and (show_health_bar_when_full or current_health < max_health)


func _on_died() -> void:
	if _is_broken:
		return

	_is_broken = true

	if _hit_tween != null and _hit_tween.is_running():
		_hit_tween.kill()

	if collision_shape != null:
		collision_shape.set_deferred(&"disabled", true)

	if visual_node != null:
		visual_node.visible = false

	if health_bar != null:
		health_bar.visible = false

	broken.emit(global_position)
	_spawn_debris_and_free()


func _spawn_debris_and_free() -> void:
	var piece_size: Vector2 = object_size * 0.4
	var offsets: Array[Vector2] = [
		Vector2(-1.0, -1.0),
		Vector2(1.0, -1.0),
		Vector2(-1.0, 1.0),
		Vector2(1.0, 1.0),
	]

	var break_tween: Tween = create_tween()
	break_tween.set_parallel(true)

	for dir: Vector2 in offsets:
		var piece: ColorRect = ColorRect.new()
		piece.size = piece_size
		piece.position = (dir * piece_size * 0.5) - (piece_size * 0.5)
		piece.pivot_offset = piece_size * 0.5
		piece.color = damaged_color
		add_child(piece)

		var target_pos: Vector2 = piece.position + Vector2(dir.x * 28.0, dir.y * 16.0 - 18.0)
		var target_rot: float = dir.x * 0.9

		break_tween.tween_property(piece, "position", target_pos, break_duration) \
			.set_trans(Tween.TRANS_QUAD) \
			.set_ease(Tween.EASE_OUT)
		break_tween.tween_property(piece, "rotation", target_rot, break_duration)
		break_tween.tween_property(piece, "modulate:a", 0.0, break_duration) \
			.set_ease(Tween.EASE_IN)

	await break_tween.finished
	queue_free()
