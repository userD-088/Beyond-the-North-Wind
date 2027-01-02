extends Node
## Where the program begins: straight on to the title, behind the loading screen.


func _ready() -> void:
	Game.open_title.call_deferred()
