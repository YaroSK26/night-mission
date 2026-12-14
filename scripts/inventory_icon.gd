extends Control

var item_id: String = ""

func set_item(value: String) -> void:
	item_id = value
	queue_redraw()

func _draw() -> void:
	if item_id.is_empty():
		return
	var icon_scale := minf(size.x, size.y) / 58.0
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * icon_scale)
	var outline := Color("#182027")
	var steel := Color("#b5c5ce")
	var wood := Color("#a77448")
	match item_id:
		"grave_cross":
			draw_line(Vector2(0, -20), Vector2(0, 22), outline, 11.0, true)
			draw_line(Vector2(-14, -7), Vector2(14, -7), outline, 11.0, true)
			draw_line(Vector2(0, -20), Vector2(0, 22), Color("#d5a75e"), 7.0, true)
			draw_line(Vector2(-14, -7), Vector2(14, -7), Color("#d5a75e"), 7.0, true)
		"flashlight":
			draw_set_transform(size * 0.5, -0.5, Vector2.ONE * icon_scale)
			draw_rect(Rect2(-8, -23, 16, 13), outline)
			draw_rect(Rect2(-6, -21, 12, 8), steel)
			draw_line(Vector2(0, -13), Vector2(0, 18), outline, 14.0, true)
			draw_line(Vector2(0, -13), Vector2(0, 18), Color("#877447"), 10.0, true)
			for y in range(-9, 15, 5):
				draw_line(Vector2(-4, y), Vector2(4, y), Color("#4b4130"), 1.6, true)
			draw_rect(Rect2(-3, -17, 6, 3), Color("#f3dfa2"))
		"shovel":
			draw_set_transform(size * 0.5, -0.37, Vector2.ONE * icon_scale)
			draw_line(Vector2(0, -22), Vector2(0, 12), outline, 8.0, true)
			draw_line(Vector2(0, -22), Vector2(0, 12), wood, 4.0, true)
			draw_arc(Vector2(0, -19), 6.0, PI, TAU, 12, wood, 3.0, true)
			var blade := PackedVector2Array([Vector2(-6, 5), Vector2(6, 5), Vector2(11, 20), Vector2(8, 24), Vector2(-8, 24), Vector2(-11, 20)])
			draw_colored_polygon(blade, steel)
			blade.append(blade[0])
			draw_polyline(blade, outline, 2.0, true)
			draw_line(Vector2(0, 7), Vector2(0, 22), Color("#ecf3f5"), 1.7, true)
		"latrine_key", "car_keys":
			draw_set_transform(size * 0.5, 0.56, Vector2.ONE * icon_scale)
			var brass := steel if item_id == "car_keys" else Color("#dbad5d")
			draw_arc(Vector2(-12, 0), 7.0, 0.0, TAU, 24, outline, 7.0, true)
			draw_arc(Vector2(-12, 0), 7.0, 0.0, TAU, 24, brass, 4.0, true)
			draw_line(Vector2(-5, 0), Vector2(21, 0), outline, 7.0, true)
			draw_line(Vector2(-5, 0), Vector2(21, 0), brass, 4.0, true)
			draw_rect(Rect2(10, 0, 5, 6), brass)
			draw_rect(Rect2(17, 0, 4, 9), brass)
			if item_id == "car_keys":
				draw_rect(Rect2(-21, -11, 14, 21), Color("#be5356"))
				draw_line(Vector2(-18, -7), Vector2(-11, -7), Color("#66363d"), 2.0)
		"bucket":
			var bucket_shape := PackedVector2Array([Vector2(-16, -4), Vector2(16, -4), Vector2(11, 20), Vector2(-11, 20)])
			draw_colored_polygon(bucket_shape, Color("#6c8491"))
			bucket_shape.append(bucket_shape[0])
			draw_polyline(bucket_shape, outline, 2.0, true)
			draw_line(Vector2(-16, -4), Vector2(16, -4), steel, 3.0, true)
			draw_arc(Vector2(0, -5), 14, PI, TAU, 16, steel, 3.0, true)
		"tv_remote":
			draw_rect(Rect2(-9, -23, 18, 46), steel)
			draw_rect(Rect2(-7, -21, 14, 42), Color("#343c44"))
			draw_circle(Vector2(-3, -16), 2.3, Color("#ee7065"), true, -1.0, true)
			draw_arc(Vector2(0, -7), 3.8, 0.0, TAU, 18, steel, 1.8, true)
			for row in range(3):
				for column in range(3):
					draw_circle(Vector2((column - 1) * 4.0, 2.0 + row * 5.0), 1.15, steel, true, -1.0, true)
		"log":
			draw_line(Vector2(-16, 3), Vector2(16, -4), outline, 14.0, true)
			draw_line(Vector2(-16, 3), Vector2(16, -4), wood, 11.0, true)
			draw_circle(Vector2(-16, 3), 5.2, Color("#dfab73"), true, -1.0, true)
			draw_arc(Vector2(-16, 3), 2.8, 0.0, TAU, 16, wood, 1.2, true)
		"sister_scarf":
			var red := Color("#bf3847")
			draw_arc(Vector2(0, -9), 11.0, 0.0, TAU, 28, outline, 12.0, true)
			draw_arc(Vector2(0, -9), 11.0, 0.0, TAU, 28, red, 8.0, true)
			draw_line(Vector2(8, -2), Vector2(12, 19), outline, 12.0, true)
			draw_line(Vector2(8, -2), Vector2(12, 19), Color("#922836"), 8.0, true)
			draw_line(Vector2(8, -2), Vector2(-8, 21), outline, 13.0, true)
			draw_line(Vector2(8, -2), Vector2(-8, 21), red, 9.0, true)
			for offset in [-2.7, 0.0, 2.7]:
				draw_line(Vector2(-8 + offset, 20), Vector2(-10 + offset, 24), red, 1.7, true)
		"snow":
			for index in range(3):
				var arm := Vector2.RIGHT.rotated(index * PI / 3.0) * 15.0
				draw_line(-arm, arm, steel, 2.8, true)
