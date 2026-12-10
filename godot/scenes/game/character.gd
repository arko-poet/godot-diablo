class_name Character
extends Node2D

signal died(character: Character)

enum Direction {
	S,
	SW,
	W,
	NW,
	N,
	NE,
	E,
	SE,
}

enum State {
	IDLE,
	WALK,
	ATTACK,
	DIE,
	HIT
}

const VECTOR_TO_DIRECTION := {
	Vector2i(-1, -1): Direction.W,
	Vector2i(-1, 0): Direction.SW,
	Vector2i(-1, 1): Direction.S,
	Vector2i(0, -1): Direction.NW,
	Vector2i(0, 1): Direction.SE,
	Vector2i(1, -1): Direction.N,
	Vector2i(1, 0): Direction.NE,
	Vector2i(1, 1): Direction.E,
}

@export var attack_animation_hit_frame: int
@export var sprite_frames: SpriteFrames
@export var sprite_offset: Vector2
@export var death_sound: AudioStream
@export var entrance_speech: AudioStream
@export var attack_sound: AudioStream
@export var walk_duration: float
@export var walking_sound: AudioStream
@export var hit_sound: AudioStream
@export var hp: int:
	set(value):
		print("---")
		print(self)
		print(value)
		hp = value
		if hp <= 0:
			_die()

var path: PackedVector2Array
var target_position := position
var target_character: Node2D
var movement_tween : Tween
var _direction := Direction.SE:
	set(value):
		_direction = value
		_update_animation()
var _state := State.IDLE:
	set(value):
		_state = value
		_update_animation()

@onready var animated_sprite: AnimatedSprite2D = %AnimatedSprite
@onready var position_label: Label = %PositionLabel


func _ready() -> void:
	if sprite_frames:
		animated_sprite.sprite_frames = sprite_frames
	animated_sprite.position = sprite_offset
	
	SfxController.play(entrance_speech)


func _process(_delta: float) -> void:
	if movement_tween and not movement_tween.is_running() and _state == State.WALK:
		_state = State.IDLE # TODO this is just band aid, need to change movement logic
	if path and _state == State.IDLE:
		move()
	
	position_label.text = "(%.1f, %.1f)" % [position.x, position.y]


func move() -> void:
	#if movement_tween and movement_tween.is_running():
		#await movement_tween.finished
	print("MOVE")
	target_position = path[0]
	path.remove_at(0)

	if target_position == position:
		return

	_direction = VECTOR_TO_DIRECTION[Vector2i((target_position - position).sign())]

	var duration = walk_duration
	if _direction == Direction.NE or _direction == Direction.SW:
		duration *= 2
	movement_tween = create_tween()
	movement_tween.tween_property(self, ^"position", target_position, duration)
	SfxController.play(walking_sound)
	if _state != State.WALK:
		#SfxController.register_looping_stream(walking_sound)
		_state = State.WALK

	await movement_tween.finished
	if path:
		move()
	else:
		_state = State.IDLE
		#SfxController.deregister_looping_stream(walking_sound)


func hit(damage: int) -> void:
	print("HIT")
	if movement_tween:
		movement_tween.stop()
	_state = State.HIT
	SfxController.play(hit_sound)
	hp -= damage


func attack(target: Node2D) -> void:
	print("ATTACK")
	if _state != State.IDLE:
		return

	_direction = VECTOR_TO_DIRECTION[
		Vector2i((Vector2i(target.position - Vector2(0, 16)) - Vector2i(position)).sign())
	]

	target_character = target
	_state = State.ATTACK
	SfxController.play(attack_sound)


func _die() -> void:
	print("DIE")
	_state = State.DIE
	SfxController.play(death_sound)


func _update_animation() -> void:
	animated_sprite.play("%s_%s" % [State.keys()[_state], Direction.keys()[_direction]])


func _on_frame_changed() -> void:
	if (
		_state == State.ATTACK and target_character
		and animated_sprite.frame == attack_animation_hit_frame
	):
		print("attack hit")
		target_character.hit(1)


func _on_animation_finished() -> void:
	print("state %s " % _state)
	if _state == State.HIT:
		_state = State.IDLE
	if _state == State.ATTACK:
		_state = State.IDLE
	if _state == State.DIE:
		print("died")
		died.emit(self)
		
