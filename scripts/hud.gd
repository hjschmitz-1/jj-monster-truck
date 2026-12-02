class_name Hud
extends CanvasLayer
## Big score with a candy icon, "+100" pop-ups, the flip-over hint, pause,
## and the picture guide to the tricks.

signal go_home

var player_index := 0

var _score_label: Label
var _flip_hint: Control
var _pause_layer: Control
var _resume_btn: IconButton
var _pause_btn: IconButton
var _guide_btn: IconButton
var _guide: TrickGuide
var _popup_root: Control
var _input: PlayerInput
var _touch: TouchControls
var _shown_score := 0.0
var _target_score := 0
var _hint_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_input = PlayerInput.new(player_index)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Score: candy icon + number, top middle.
	var box := HBoxContainer.new()
	place(box, Vector2(0.5, 0.0), Rect2(-200, 16, 400, 90))
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	root.add_child(box)
	var icon := CandyIcon.new()
	icon.custom_minimum_size = Vector2(90, 90)
	box.add_child(icon)
	_score_label = _big_label("0", 72)
	box.add_child(_score_label)

	_popup_root = Control.new()
	_popup_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_popup_root)

	# Flip hint: shows the Y button and the R key.
	_flip_hint = FlipHint.new()
	place(_flip_hint, Vector2(0.5, 0.5), Rect2(-140, 40, 280, 140))
	_flip_hint.visible = false
	root.add_child(_flip_hint)

	# On-screen driving buttons, only on phones and tablets (player 1 only).
	if player_index == 0:
		_touch = TouchControls.new()
		root.add_child(_touch)

	# Pause button in the corner, for touch/mouse (Esc and Start also work).
	# It opens the pause screen instead of going straight home, so a stray
	# tap mid-drive doesn't end the game.
	_pause_btn = IconButton.make("pause", 110)
	place(_pause_btn, Vector2(0.0, 0.0), Rect2(20, 20, 110, 110))
	_pause_btn.pressed.connect(_set_paused.bind(true))
	root.add_child(_pause_btn)
	# No focus, so driving keys (Space/Enter) never press it by accident.
	_pause_btn.focus_mode = Control.FOCUS_NONE

	# Star button next to it opens the trick guide (Tab and Back/Select also work).
	_guide_btn = IconButton.make("tricks", 110)
	place(_guide_btn, Vector2(0.0, 0.0), Rect2(150, 20, 110, 110))
	_guide_btn.pressed.connect(_set_guide.bind(true))
	root.add_child(_guide_btn)
	_guide_btn.focus_mode = Control.FOCUS_NONE

	# Pause screen: two picture buttons (keep playing / go home).
	_pause_layer = ColorRect.new()
	(_pause_layer as ColorRect).color = Color(0.25, 0.1, 0.35, 0.6)
	_pause_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_layer.visible = false
	root.add_child(_pause_layer)
	var row := HBoxContainer.new()
	place(row, Vector2(0.5, 0.5), Rect2(-230, -100, 460, 200))
	row.add_theme_constant_override("separation", 60)
	_pause_layer.add_child(row)
	_resume_btn = IconButton.make("play", 200)
	_resume_btn.pressed.connect(_set_paused.bind(false))
	row.add_child(_resume_btn)
	var home := IconButton.make("home", 200)
	home.pressed.connect(func():
		_set_paused(false)
		go_home.emit())
	row.add_child(home)

	# Trick guide: pictures of each trick and the buttons that do it.
	_guide = TrickGuide.new()
	_guide.truck_color = GameState.truck_configs[player_index].color
	_guide.visible = false
	root.add_child(_guide)
	_guide.close_button.pressed.connect(_set_guide.bind(false))
	# Show it by itself the first time someone drives this visit.
	if player_index == 0 and not TrickGuide.seen:
		_set_guide.call_deferred(true)

	GameState.score_changed.connect(_on_score_changed)
	_target_score = GameState.scores[player_index]
	_shown_score = _target_score


## Pins a control to an anchor point (0..1 of the screen) with a rect relative to it.
static func place(c: Control, anchor: Vector2, rect: Rect2) -> void:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = rect.position.x
	c.offset_top = rect.position.y
	c.offset_right = rect.end.x
	c.offset_bottom = rect.end.y


func _big_label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font_size = font_size
	ls.font_color = Color.WHITE
	ls.outline_size = 16
	ls.outline_color = Color("#5a2a82")
	ls.shadow_size = 4
	ls.shadow_color = Color(0, 0, 0, 0.3)
	ls.shadow_offset = Vector2(3, 4)
	l.label_settings = ls
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _process(delta: float) -> void:
	# Count the score up smoothly so it's fun to watch.
	if _shown_score < _target_score:
		_shown_score = minf(_target_score, _shown_score + maxf(60.0, (_target_score - _shown_score) * 6.0) * delta)
		_score_label.text = str(int(_shown_score))

	var pause_pressed := _input.just_pressed("pause")
	var help_pressed := _input.just_pressed("help")
	if _guide.visible:
		if pause_pressed or help_pressed:
			_set_guide(false)
	elif help_pressed and not _pause_layer.visible:
		_set_guide(true)
	elif pause_pressed:
		_set_paused(not get_tree().paused)

	if _flip_hint.visible:
		_hint_t += delta
		_flip_hint.modulate.a = 0.6 + 0.4 * sin(_hint_t * 8.0)


func set_flip_hint(on: bool) -> void:
	# Touch players get a big flip button instead of the Y / R picture.
	if _touch and TouchControls.active:
		on = false
	if on and not _flip_hint.visible:
		_hint_t = 0.0
	_flip_hint.visible = on


## Shows the touch flip button (sooner than the keyboard hint: tapping is easy).
func set_touch_flip(on: bool) -> void:
	if _touch:
		_touch.flip_visible = on


func popup(text: String, points: int, color := Color("#ffd23f")) -> void:
	var l := _big_label("%s +%d" % [text, points] if text != "" else "+%d" % points, 64 if text != "" else 48)
	l.label_settings = l.label_settings.duplicate()
	l.label_settings.font_color = color
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var stack := _popup_root.get_child_count()
	place(l, Vector2(0.5, 0.5), Rect2(-300, -170 + stack * 70, 600, 90))
	l.pivot_offset = Vector2(300, 45)
	l.scale = Vector2.ZERO
	_popup_root.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.6)
	tw.parallel().tween_property(l, "offset_top", l.offset_top - 80, 0.9).set_delay(0.6)
	tw.parallel().tween_property(l, "offset_bottom", l.offset_bottom - 80, 0.9).set_delay(0.6)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.6)
	tw.tween_callback(l.queue_free)


func _set_paused(p: bool) -> void:
	get_tree().paused = p
	_pause_layer.visible = p
	_pause_btn.visible = not p
	_guide_btn.visible = not p
	if _touch:
		_touch.visible = TouchControls.active and not p
	if p:
		_resume_btn.grab_focus()


func _set_guide(open: bool) -> void:
	TrickGuide.seen = true
	get_tree().paused = open
	_guide.visible = open
	_pause_btn.visible = not open
	_guide_btn.visible = not open
	if _touch:
		_touch.visible = TouchControls.active and not open
	if open:
		_guide.close_button.grab_focus()


func _on_score_changed(index: int, score: int) -> void:
	if index != player_index:
		return
	_target_score = score
	if score < _shown_score:
		_shown_score = score
		_score_label.text = str(score)


## Wrapped candy drawn with shapes.
class CandyIcon extends Control:
	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) * 0.26
		var wrap := Color("#ffd23f")
		draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.8, 0), c + Vector2(-r * 1.8, -r * 0.8), c + Vector2(-r * 1.8, r * 0.8)]), wrap)
		draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.8, 0), c + Vector2(r * 1.8, -r * 0.8), c + Vector2(r * 1.8, r * 0.8)]), wrap)
		draw_circle(c, r * 1.05, Color("#5a2a82"))
		draw_circle(c, r, Color("#ff4f9a"))
		draw_arc(c, r * 0.6, -PI * 0.9, -PI * 0.3, 16, Color(1, 1, 1, 0.8), r * 0.2, true)


## "Press Y or R" picture: a yellow Y gamepad button and an R key, with a flip arrow.
class FlipHint extends Control:
	func _draw() -> void:
		var h := size.y
		var font := get_theme_default_font()
		# Y button.
		var yc := Vector2(h * 0.5, h * 0.5)
		draw_circle(yc, h * 0.4, Color("#ffd23f"))
		draw_arc(yc, h * 0.4, 0, TAU, 48, Color.WHITE, 6.0, true)
		draw_string(font, yc + Vector2(-h * 0.17, h * 0.17), "Y", HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.5), Color("#5a2a82"))
		# Curved flip arrow in the middle.
		var mc := Vector2(size.x * 0.5, h * 0.5)
		draw_arc(mc, h * 0.25, PI, TAU * 0.98, 24, Color.WHITE, 10.0, true)
		var tip := mc + Vector2(h * 0.25, 0)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(-16, -4), tip + Vector2(16, -4), tip + Vector2(0, 18)]), Color.WHITE)
		# R key.
		var kr := Rect2(Vector2(size.x - h * 0.9, h * 0.1), Vector2(h * 0.8, h * 0.8))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#f2f2f2")
		sb.set_corner_radius_all(14)
		sb.set_border_width_all(6)
		sb.border_color = Color("#9aa0aa")
		draw_style_box(sb, kr)
		draw_string(font, kr.position + Vector2(h * 0.22, h * 0.58), "R", HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.5), Color("#5a2a82"))
