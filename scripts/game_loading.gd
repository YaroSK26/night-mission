extends CanvasLayer

const GAME_SCENE := "res://scenes/main.tscn"

func open_game(from_scene: Node) -> void:
	var tree := from_scene.get_tree()
	tree.root.add_child(self)
	layer = 120
	var backdrop := ColorRect.new()
	backdrop.color = Color.BLACK
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var caption := Label.new()
	caption.text = "Loading…"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(caption)

	# Draw the loading screen before loading and building the cabin.
	await tree.process_frame
	await tree.process_frame
	var error := ResourceLoader.load_threaded_request(GAME_SCENE, "PackedScene")
	if error == OK:
		while ResourceLoader.load_threaded_get_status(GAME_SCENE) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		if ResourceLoader.load_threaded_get_status(GAME_SCENE) == ResourceLoader.THREAD_LOAD_LOADED:
			var scene := ResourceLoader.load_threaded_get(GAME_SCENE) as PackedScene
			if scene and tree.change_scene_to_packed(scene) == OK:
				await tree.scene_changed
				queue_free()
				return
	caption.text = "Could not load the game."
	await tree.create_timer(2.0).timeout
	queue_free()
