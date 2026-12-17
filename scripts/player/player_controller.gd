class_name PlayerController
extends CharacterBody2D

const ACTION_MOVE_LEFT: StringName = &"move_left"
const ACTION_MOVE_RIGHT: StringName = &"move_right"
const ACTION_JUMP: StringName = &"jump"
const ACTION_CROUCH: StringName = &"crouch"

@export_group("Movimento")
@export_range(50.0, 1000.0, 10.0) var move_speed: float = 260.0
@export_range(100.0, 5000.0, 50.0) var acceleration: float = 1800.0
@export_range(100.0, 5000.0, 50.0) var friction: float = 1600.0
@export_range(0.0, 5.0, 0.1) var gravity_scale: float = 1.0

@export_group("Pulo")
@export_range(100.0, 1200.0, 10.0) var jump_force: float = 460.0
@export_range(0.0, 1.0, 0.05) var jump_cut_multiplier: float = 0.5
@export_range(0.0, 0.3, 0.01) var coyote_time: float = 0.1
@export_range(0.0, 0.3, 0.01) var jump_buffer_time: float = 0.1

@export_group("Agachar")
@export_range(0.0, 1.0, 0.05) var crouch_speed_multiplier: float = 0.5
@export_range(0.2, 0.9, 0.05) var crouch_height_scale: float = 0.5

@export_group("Referências")
@export var visual_node: Node2D
@export var collision_shape: CollisionShape2D

var _facing_direction: float = 1.0
var _is_crouching: bool = false
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0

var _rect_shape: RectangleShape2D
var _standing_height: float = 64.0
var _standing_collision_y: float = 0.0
var _standing_visual_y: float = 0.0
var _standing_visual_scale_y: float = 1.0


func _ready() -> void:
	if visual_node != null:
		_standing_visual_y = visual_node.position.y
		_standing_visual_scale_y = visual_node.scale.y

	if collision_shape != null and collision_shape.shape is RectangleShape2D:
		_rect_shape = collision_shape.shape.duplicate() as RectangleShape2D
		collision_shape.shape = _rect_shape
		_standing_height = _rect_shape.size.y
		_standing_collision_y = collision_shape.position.y


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	_update_timers(delta)
	_handle_crouch()
	_handle_jump()
	_handle_horizontal_movement(delta)
	move_and_slide()


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * gravity_scale * delta


func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed(ACTION_JUMP):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)


func _handle_crouch() -> void:
	var wants_crouch: bool = is_on_floor() and Input.is_action_pressed(ACTION_CROUCH)

	if wants_crouch and not _is_crouching:
		_set_crouching(true)
	elif not wants_crouch and _is_crouching and _can_stand_up():
		_set_crouching(false)


func _handle_jump() -> void:
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and _can_stand_up():
		if _is_crouching:
			_set_crouching(false)
		velocity.y = -jump_force
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0

	if Input.is_action_just_released(ACTION_JUMP) and velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier


func _handle_horizontal_movement(delta: float) -> void:
	var direction: float = Input.get_axis(ACTION_MOVE_LEFT, ACTION_MOVE_RIGHT)
	var current_speed: float = move_speed * (crouch_speed_multiplier if _is_crouching else 1.0)

	if not is_zero_approx(direction):
		var target_speed: float = direction * current_speed
		velocity.x = move_toward(velocity.x, target_speed, acceleration * delta)
		_update_facing(direction)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)


func _update_facing(direction: float) -> void:
	var new_facing: float = signf(direction)
	if is_equal_approx(new_facing, _facing_direction):
		return

	_facing_direction = new_facing
	if visual_node != null:
		visual_node.scale.x = absf(visual_node.scale.x) * _facing_direction


func _set_crouching(crouching: bool) -> void:
	_is_crouching = crouching

	var height_diff: float = _standing_height * (1.0 - crouch_height_scale)

	if _rect_shape != null and collision_shape != null:
		if crouching:
			_rect_shape.size.y = _standing_height * crouch_height_scale
			collision_shape.position.y = _standing_collision_y + height_diff * 0.5
		else:
			_rect_shape.size.y = _standing_height
			collision_shape.position.y = _standing_collision_y

	if visual_node != null:
		if crouching:
			visual_node.scale.y = _standing_visual_scale_y * crouch_height_scale
			visual_node.position.y = _standing_visual_y + height_diff * 0.5
		else:
			visual_node.scale.y = _standing_visual_scale_y
			visual_node.position.y = _standing_visual_y


func _can_stand_up() -> bool:
	if not _is_crouching:
		return true

	var height_diff: float = _standing_height * (1.0 - crouch_height_scale)
	return not test_move(global_transform, Vector2(0.0, -height_diff))
