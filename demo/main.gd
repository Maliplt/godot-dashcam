extends Node2D
## Move with WASD, dash with Space, collect the coins, keep away from the slimes.
## One of the scripts here has a bug. Play until it shows, then open the file Dashcam wrote.

const COIN := preload("coin.tscn")
const COINS := [Vector2(150, 130), Vector2(480, 100), Vector2(820, 140), Vector2(300, 300),
		Vector2(660, 300), Vector2(140, 440), Vector2(480, 450), Vector2(830, 430)]
const WALLS := [Rect2(0, 0, 960, 24), Rect2(0, 516, 960, 24), Rect2(0, 0, 24, 540), Rect2(936, 0, 24, 540),
		Rect2(210, 170, 150, 24), Rect2(600, 170, 150, 24), Rect2(210, 370, 150, 24), Rect2(600, 370, 150, 24)]

@onready var player: CharacterBody2D = $Player


func _ready() -> void:
	for rect: Rect2 in WALLS:
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = rect.size
		shape.position = rect.get_center()
		$Walls.add_child(shape)
	for i in COINS.size():
		var coin := COIN.instantiate()
		coin.name = "Coin%d" % (i + 1)
		coin.position = COINS[i]
		coin.taken.connect(_on_coin_taken)
		$Coins.add_child(coin)
	$SlimeA.target = $Coins/Coin3
	$SlimeB.target = $Coins/Coin6
	player.hurt.connect(_update_hud)
	_update_hud()
	print("Round started with %d coins" % COINS.size())
	if "--autoplay" in OS.get_cmdline_user_args():
		add_child(load("res://demo/autoplay.gd").new())


func _physics_process(_delta: float) -> void:
	for slime: CharacterBody2D in [$SlimeA, $SlimeB]:
		if slime.global_position.distance_to(player.global_position) < 30.0:
			player.take_hit(slime.global_position)


func _on_coin_taken(coin: Area2D) -> void:
	player.coins += 1
	print("Picked up %s, %d of %d" % [coin.name, player.coins, COINS.size()])
	if player.coins == 4:
		Dashcam.mark("half of the coins")
	coin.queue_free()
	_update_hud()


func _update_hud() -> void:
	$Hud/Label.text = "Coins %d/%d    HP %d" % [player.coins, COINS.size(), player.hp]


func _draw() -> void:
	for x in range(24, 936, 48):
		for y in range(24, 516, 48):
			if (x + y) / 48 % 2 == 1:
				draw_rect(Rect2(x, y, 48, 48), Color(1, 1, 1, 0.025))
	for rect: Rect2 in WALLS:
		draw_rect(rect, Color("4a4358"))
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 5)), Color("665d78"))
