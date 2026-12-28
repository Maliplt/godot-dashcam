extends CharacterBody2D

signal hurt

@export var speed := 210.0
@export var hp := 5
var coins := 0
var dash_left := 0.0
var safe_for := 0.0


func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if Input.is_action_just_pressed("dash") and dash_left <= 0.0:
		dash_left = 0.18
	dash_left = maxf(0.0, dash_left - delta)
	safe_for = maxf(0.0, safe_for - delta)
	velocity = direction * speed * (3.0 if dash_left > 0.0 else 1.0)
	move_and_slide()
	queue_redraw()


func take_hit(from: Vector2) -> void:
	if safe_for > 0.0:
		return
	safe_for = 1.0
	hp -= 1
	print("Player was hit, hp is now %d" % hp)
	move_and_collide((global_position - from).normalized() * 30.0)
	hurt.emit()


func _draw() -> void:
	draw_circle(Vector2(0, 5), 16, Color(0, 0, 0, 0.25))
	var color := Color.WHITE if dash_left > 0.0 else (Color("ff8a7a") if safe_for > 0.0 else Color("ffd27a"))
	draw_circle(Vector2.ZERO, 15, color)
	var look := velocity.limit_length(5)
	draw_circle(Vector2(-5, -3) + look, 2.5, Color("2b2230"))
	draw_circle(Vector2(5, -3) + look, 2.5, Color("2b2230"))
