extends Control

const GREEN := Color("#6bb270")
const GREEN_HALF_WIDTH := 0.13
var cursor := 0.0
var progress := 0.0
var feedback := Color("#c9d1d4")

func update_bar(position_on_bar: float, amount: float, hit: int = 0) -> void:
	cursor = position_on_bar
	progress = amount
	if hit != 0:
		feedback = GREEN if hit > 0 else Color("#e99671")
	queue_redraw()

func _draw() -> void:
	var track := Rect2(12.0, 8.0, size.x - 24.0, 24.0)
	draw_rect(track.grow(2.0), Color("#6d797b"))
	draw_rect(track, Color("#263137"))
	draw_rect(Rect2(track.position.x + track.size.x * (0.5 - GREEN_HALF_WIDTH), 8.0, track.size.x * GREEN_HALF_WIDTH * 2.0, 24.0), GREEN)
	var cursor_x := track.position.x + track.size.x * cursor
	draw_rect(Rect2(cursor_x - 2.0, 3.0, 4.0, 34.0), Color("#fff4de"))
	draw_rect(Rect2(track.position.x, 43.0, track.size.x, 5.0), Color("#263137"))
	draw_rect(Rect2(track.position.x, 43.0, track.size.x * progress, 5.0), feedback)
