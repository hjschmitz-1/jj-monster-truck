extends GameMode
## Free Play: drive around candy land forever. Collect candy and do tricks.
## No timer, no losing.

var arena: ArenaCandy


func _ready() -> void:
	GameState.reset_scores()
	arena = ArenaCandy.new()
	add_child(arena)
	var slot := spawn_player(0, arena.spawn_points[0])
	for p in arena.pickups:
		p.collected.connect(_on_candy.bind(slot))


func _on_candy(pickup: Pickup, truck: Truck, slot: PlayerSlot) -> void:
	if truck != slot.truck:
		return
	award(slot, "", pickup.points(), pickup.color.lightened(0.3))
	Sfx.play("chime", 1.0 + pickup.kind * 0.12, -12.0)
