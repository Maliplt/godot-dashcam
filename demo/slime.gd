extends CharacterBody2D

@export var speed := 62.0
var target: Node2D
var mood := "hungry"


func _ready() -> void:
	$Think.timeout.connect(_think)


func _think() -> void:
	# The deliberate bug: the player may have picked this coin up since the last time.
	_walk_to(target.global_position)


func _walk_to(point: Vector2) -> void:
	velocity = global_position.direction_to(point) * speed


func _physics_process(_delta: float) -> void:
	move_and_slide()
	queue_redraw()


func _draw() -> void:
	var wobble := sin(Time.get_ticks_msec() / 160.0) * 2.0
	draw_circle(Vector2(0, 6), 17, Color(0, 0, 0, 0.25))
	draw_circle(Vector2(0, wobble), 15, Color("6fcf7c"))
	draw_circle(Vector2(-5, wobble - 3), 3, Color.WHITE)
	draw_circle(Vector2(5, wobble - 3), 3, Color.WHITE)
	draw_circle(Vector2(-5, wobble - 3), 1.5, Color.BLACK)
	draw_circle(Vector2(5, wobble - 3), 1.5, Color.BLACK)
