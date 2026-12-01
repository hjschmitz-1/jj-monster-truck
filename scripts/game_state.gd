extends Node
## Autoload: data shared between scenes (chosen trucks, scores).
## Stored per player so local multiplayer can be added later.

signal score_changed(player_index: int, score: int)

const MAX_PLAYERS := 4

var truck_configs: Array[TruckConfig] = []
var scores: Array[int] = []


func _ready() -> void:
	for i in MAX_PLAYERS:
		var cfg := TruckConfig.new()
		cfg.color = TruckConfig.COLORS[i * 2 % TruckConfig.COLORS.size()]
		truck_configs.append(cfg)
		scores.append(0)


func add_score(player_index: int, points: int) -> void:
	scores[player_index] += points
	score_changed.emit(player_index, scores[player_index])


func reset_scores() -> void:
	for i in scores.size():
		scores[i] = 0
		score_changed.emit(i, 0)
