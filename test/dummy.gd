extends CharacterBody2D
## Something to record in the tests, with values that are hard to write down.

@export var hp := 5
var score := 1.5
var api_token := "do-not-record-me"
var bad_number := 0.0
var friend: Node2D
var bag := []
var big := range(100)
var steam_id := 76561198000000123
var save_game := {}
var getter_ran := false
var lazy: int:
	get:
		getter_ran = true
		return 1
var title := "</script><img src=x onerror=alert(1)>"


func fail() -> void:
	friend.hide()
