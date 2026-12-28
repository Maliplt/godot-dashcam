extends Area2D

signal taken(coin: Area2D)


func _ready() -> void:
	body_entered.connect(func(body: Node2D) -> void:
		if body.name == "Player":
			taken.emit(self))


func _draw() -> void:
	draw_circle(Vector2.ZERO, 9, Color("f2b632"))
	draw_circle(Vector2.ZERO, 6, Color("ffdf87"))
