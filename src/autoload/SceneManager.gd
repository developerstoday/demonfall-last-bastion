extends Node
## Manages animated loading screen transitions and Android back navigation.

const LOADING_SCENE := "res://src/ui/LoadingScreen.tscn"

var pending_battle_config: Dictionary = {}
var _target_scene: String = ""
var _is_loading: bool = false
var _back_handlers: Array[Callable] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().set_auto_accept_quit(false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if what == NOTIFICATION_WM_CLOSE_REQUEST and OS.get_name() != "Android":
			SaveManager.save_game()
			get_tree().quit()
			return
		handle_back_request()

func push_back_handler(handler: Callable) -> void:
	_back_handlers.append(handler)

func pop_back_handler(handler: Callable) -> void:
	_back_handlers.erase(handler)

func handle_back_request() -> void:
	while _back_handlers.size() > 0:
		var h: Callable = _back_handlers.back()
		if h.is_valid():
			if bool(h.call()):
				return
		_back_handlers.pop_back()
	EventBus.request_back_action.emit()

func go_to(scene_path: String, use_loading: bool = true) -> void:
	if _is_loading:
		return
	get_tree().paused = false
	_back_handlers.clear()
	if not use_loading:
		get_tree().change_scene_to_file(scene_path)
		return
	_target_scene = scene_path
	_is_loading = true
	get_tree().change_scene_to_file(LOADING_SCENE)

func get_target_scene() -> String:
	return _target_scene

func mark_loading_done() -> void:
	_is_loading = false

func start_campaign_level(level_num: int) -> void:
	pending_battle_config = {
		"mode": "campaign",
		"level_num": level_num,
	}
	go_to("res://src/ui/BattleScene.tscn", true)

func start_endless() -> void:
	pending_battle_config = {
		"mode": "endless",
		"level_num": 1,
		"env": "burning_wasteland",
	}
	go_to("res://src/ui/BattleScene.tscn", true)

func start_daily_challenge() -> void:
	pending_battle_config = {
		"mode": "daily",
		"daily": GameData.get_daily_challenge(),
	}
	go_to("res://src/ui/BattleScene.tscn", true)
