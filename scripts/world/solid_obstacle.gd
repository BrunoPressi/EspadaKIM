@tool
class_name SolidObstacle
extends StaticBody2D

@export_group("Dimensões e Visual")
@export var obstacle_size: Vector2 = Vector2(128.0, 32.0):
	set(value):
		obstacle_size = Vector2(maxf(value.x, 8.0), maxf(value.y, 8.0))
		_apply_obstacle_properties()

@export var obstacle_color: Color = Color(0.32, 0.36, 0.44, 1.0):
	set(value):
		obstacle_color = value
		_apply_obstacle_properties()

@export_group("Referências")
@export var collision_shape: CollisionShape2D
@export var visual_rect: ColorRect


func _ready() -> void:
	_apply_obstacle_properties()


func _apply_obstacle_properties() -> void:
	if not is_node_ready():
		return

	if collision_shape != null:
		var rect_shape: RectangleShape2D = RectangleShape2D.new()
		rect_shape.size = obstacle_size
		collision_shape.shape = rect_shape

	if visual_rect != null:
		var half_size: Vector2 = obstacle_size * 0.5
		visual_rect.offset_left = -half_size.x
		visual_rect.offset_top = -half_size.y
		visual_rect.offset_right = half_size.x
		visual_rect.offset_bottom = half_size.y
		visual_rect.color = obstacle_color
