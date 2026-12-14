extends RefCounted

# Use system fonts so the project does not need bundled font files.
static func title_font() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Georgia", "Times New Roman"])
	font.allow_system_fallback = true
	return font

# Use a typewriter-style font for the story and interaction text.
static func typewriter_font() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Courier New", "Consolas"])
	font.allow_system_fallback = true
	return font

static func add_continue_button(parent: Control) -> Button:
	var button := Button.new()
	button.name = "ContinueButton"
	button.text = "Continue"
	button.add_theme_font_override("font", typewriter_font())
	button.add_theme_font_size_override("font_size", 20)
	parent.add_child(button)
	button.anchor_left = 0.5
	button.anchor_right = 0.5
	button.anchor_top = 0.58
	button.anchor_bottom = 0.58
	button.offset_left = -90.0
	button.offset_right = 90.0
	button.offset_bottom = 44.0
	button.hide()
	return button
