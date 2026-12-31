extends Control
## Atmospheric loading transition screen with tip rotation and smooth progress bar.

const TIPS := [
	"Holy Towers deal massive bonus damage against Shadow Demons and Bosses.",
	"Cannons cannot hit Flying Demons — pair them with Archers or Lightning Towers!",
	"Lightning chains pierce heavy armor, making them ideal against Armored Brutes.",
	"Calling waves early awards bonus Gold to build stronger defenses.",
	"Spend Soul Crystals in the Armory to unlock towers and permanent upgrades.",
	"Time Freeze halts every demon on the map — save it for overwhelming rushes!",
]

var _bar: ProgressBar
var _elapsed: float = 0.0
var _target: String = ""
var _switched: bool = false

func _ready() -> void:
	_target = SceneManager.get_target_scene()
	if _target.is_empty():
		_target = "res://src/ui/MainMenu.tscn"

	var bg := TextureRect.new()
	bg.texture = load("res://assets/textures/backgrounds/splash.jpg")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.55, 0.52, 0.62)
	add_child(bg)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	vbox.offset_left = -280
	vbox.offset_right = 280
	vbox.offset_top = -150
	vbox.offset_bottom = -42
	vbox.add_theme_constant_override("separation", 12)
	add_child(vbox)

	var lbl := UITheme.make_label("Preparing the Bastion...", 22, UITheme.COL_GOLD_BRIGHT, true)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(lbl)

	_bar = ProgressBar.new()
	_bar.min_value = 0.0
	_bar.max_value = 100.0
	_bar.value = 10.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(560, 14)
	_bar.add_theme_stylebox_override("background", UITheme.make_panel_style(Color(0.06, 0.05, 0.10), UITheme.COL_GOLD_DIM, 2, 7))
	var fill := StyleBoxFlat.new()
	fill.bg_color = UITheme.COL_GOLD
	fill.set_corner_radius_all(5)
	_bar.add_theme_stylebox_override("fill", fill)
	vbox.add_child(_bar)

	var tip := UITheme.make_label("Tip: " + TIPS[randi() % TIPS.size()], 15, UITheme.COL_TEXT_MUTED)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(tip)

	ResourceLoader.load_threaded_request(_target)

func _process(delta: float) -> void:
	_elapsed += delta
	var progress := [0.0]
	var status := ResourceLoader.load_threaded_get_status(_target, progress)
	var visual_pct := maxf(float(progress[0]) * 100.0, minf(98.0, _elapsed * 180.0))
	_bar.value = lerpf(_bar.value, visual_pct, minf(1.0, delta * 10.0))
	if not _switched and _elapsed >= 0.42 and status == ResourceLoader.THREAD_LOAD_LOADED:
		_switched = true
		var packed := ResourceLoader.load_threaded_get(_target) as PackedScene
		SceneManager.mark_loading_done()
		if packed != null:
			get_tree().change_scene_to_packed(packed)
		else:
			get_tree().change_scene_to_file(_target)
	elif not _switched and (status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE):
		_switched = true
		SceneManager.mark_loading_done()
		get_tree().change_scene_to_file(_target)
