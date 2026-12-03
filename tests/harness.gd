extends SceneTree
## Shared setup for the headless tests: each test script extends this and defines run().

const Data := preload("res://data.gd")

var game
var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("run")


func load_game() -> void: # the real main scene, with every node's per-frame processing off so tests drive time themselves
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for node in [game, game.get_node("Combat"), game.get_node("Hud"), game.get_node("Title")]:
		node.set_process(false)


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", message)


func finish() -> void:
	print("%d checks, %d failures" % [checks, failures])
	game.free()
	quit(1 if failures else 0)
