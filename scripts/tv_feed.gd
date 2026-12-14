extends Node2D

const SCREEN_SIZE := Vector2i(320, 180)
const STATIC_FRAME_TIME := 0.085

var time_to_next_frame := 0.0
var static_frame := 0
var noise := RandomNumberGenerator.new()

func _process(delta: float) -> void:
	time_to_next_frame -= delta
	if time_to_next_frame <= 0.0:
		time_to_next_frame = STATIC_FRAME_TIME
		static_frame += 1
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(SCREEN_SIZE)), Color("#101216"))
	noise.seed = static_frame + 111
	for y in range(0, SCREEN_SIZE.y, 3):
		for streak in range(5):
			var shade := noise.randf_range(0.07, 0.22)
			var x := noise.randi_range(0, SCREEN_SIZE.x - 1)
			var length := mini(noise.randi_range(2, 24), SCREEN_SIZE.x - x)
			draw_rect(Rect2(x, y, length, 1), Color(shade, shade, shade))
	var scan_y := float((static_frame * 3) % SCREEN_SIZE.y)
	draw_rect(Rect2(0.0, scan_y, SCREEN_SIZE.x, 3.0), Color(0.59, 0.64, 0.7, 0.08))
