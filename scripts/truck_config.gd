class_name TruckConfig
extends Resource
## Everything the truck builder lets JJ choose. The truck reads this to build itself.

enum Body { SHARK, UNICORN }
enum Wheels { GIANT, SPIKY, GLOWING }
enum Sticker { NONE, FLAMES, STARS, HEARTS }

const COLORS: Array[Color] = [
	Color("#ff4f9a"), # pink
	Color("#9b5cff"), # purple
	Color("#3f8cff"), # blue
	Color("#22c7c7"), # teal
	Color("#3ccf4e"), # green
	Color("#ffd23f"), # yellow
	Color("#ff8c1a"), # orange
	Color("#ff3b3b"), # red
]

@export var color: Color = COLORS[0]
@export var body: Body = Body.UNICORN
@export var wheels: Wheels = Wheels.GIANT
@export var sticker: Sticker = Sticker.STARS
@export var truck_name: String = ""
