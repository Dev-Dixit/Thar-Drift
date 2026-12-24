class_name Ui
extends CanvasLayer
## Owns every screen. Screens only send actions; the game decides.

signal action(what: String, value: Variant)

const EDGE: float = 24.0

var loading: LoadingScreen = LoadingScreen.new()
var title: TitleScreen = TitleScreen.new()
var hud: Hud = Hud.new()
var pause: PauseScreen = PauseScreen.new()
var results: ResultsScreen = ResultsScreen.new()
var menus: Dictionary = {}
var debug: DebugPanel
var _screens: Array[Screen] = []
var _blur: ColorRect = ColorRect.new()
var _blur_material: ShaderMaterial = ShaderMaterial.new()
var _blur_amount: float = 0.0
var _fade: ColorRect = ColorRect.new()
var _fade_goal: float = 0.0
var _toast: PanelContainer = Style.panel(Style.PILL, 28.0, 0.0)
var _toast_text: Label = Style.label("", 25)
var _toast_left: float = 0.0
var _toasts: PackedStringArray = PackedStringArray()
var _hint: PanelContainer = Style.panel(Style.PILL, 26.0, 0.0)
var _hint_text: Label = Style.label("", 27)
var _hint_wanted: bool = false


func _init() -> void:
	layer = 5
	_blur_material.shader = load("res://render/shaders/blur.gdshader")
	_blur.material = _blur_material
	_blur.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blur.visible = false
	add_child(_blur)


## Built after the loading screen is visible, because it takes a moment.
func build(goals: Goals, riders: Array, kites: Array, tuning: Tuning) -> void:
	menus = {
		"goals": GoalsScreen.new(goals), "riders": RidersScreen.new(riders, tuning),
		"workshop": WorkshopScreen.new(kites), "settings": SettingsScreen.new(),
	}
	for item: PanelContainer in [_hint, _toast]:
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.modulate.a = 0.0
		item.visible = false
	_hint.add_child(MenuScreen._pad(_hint_text, 24, 6))
	_toast.add_child(MenuScreen._pad(_toast_text, 26, 8))
	_toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toast.offset_bottom = -34
	add_child(_hint)
	for screen: Screen in [hud, title, results, pause]:
		_add(screen)
	for id: String in menus:
		_add(menus[id] as Screen)
	add_child(_toast)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.color = Color(LoadingScreen.HORIZON, 0.0)
	_fade.visible = false
	add_child(_fade)
	move_child(loading, -1)
	debug = DebugPanel.new(tuning)
	debug.action.connect(func(what: String, value: Variant) -> void: action.emit(what, value))
	add_child(debug)
	get_viewport().size_changed.connect(fit)
	fit()


func show_loading() -> void:
	_add(loading)
	loading.open()


func _add(screen: Screen) -> void:
	_screens.append(screen)
	screen.action.connect(func(what: String, value: Variant) -> void: action.emit(what, value))
	add_child(screen)


## Keeps buttons and numbers away from notches and rounded corners.
func fit() -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var window: Vector2 = Vector2(DisplayServer.window_get_size())
	var inset: Vector4 = Vector4.ZERO
	if OS.has_feature("mobile") and window.x > 0.0:
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var k: float = view.x / window.x
		inset = Vector4(maxf(safe.position.x, 0.0), maxf(safe.position.y, 0.0), maxf(window.x - safe.end.x, 0.0), maxf(window.y - safe.end.y, 0.0)) * k
	for screen: Screen in _screens:
		screen.set_safe(EDGE + inset.x, EDGE + inset.y, EDGE + inset.z, EDGE + inset.w)


func arrange(left_handed: bool) -> void:
	title.arrange(left_handed)
	hud.arrange(left_handed)


func open_menu(id: String, profile: Profile) -> void:
	var menu: MenuScreen = menus[id]
	menu.refresh(profile)
	menu.open()


func close_menus() -> void:
	for id: String in menus:
		(menus[id] as MenuScreen).close()


func toast(words: String) -> void:
	_toasts.append(words)


func clear_toasts() -> void:
	_toasts.clear()
	_toast_left = 0.0


## A short hint in the world, next to Mira. Empty text hides it.
func hint(words: String, at: Vector2) -> void:
	_hint_wanted = words != ""
	if _hint_wanted:
		if _hint_text.text != words:
			_hint_text.text = words
			_hint.reset_size()
		_hint.position = at - Vector2(_hint.size.x * 0.5, _hint.size.y)


func fade_to(value: float) -> void:
	_fade_goal = value


func fade_color(color: Color) -> void:
	_fade.color = Color(color, _fade.color.a)


func is_dark() -> bool:
	return _fade.color.a >= 1.0


func tick(dt: float) -> void:
	for screen: Screen in _screens:
		screen.tick(dt)
	_fade.color.a = move_toward(_fade.color.a, _fade_goal, dt / 0.2)
	_fade.visible = _fade.color.a > 0.0
	var wants_blur: bool = pause.is_open and not pause.is_counting()
	for id: String in menus:
		wants_blur = wants_blur or (menus[id] as Screen).is_open
	var goal: float = 1.0 if wants_blur else 0.0
	if _blur_amount != goal:
		_blur_amount = move_toward(_blur_amount, goal, dt * 5.0)
		_blur_material.set_shader_parameter("amount", _blur_amount)
		_blur.visible = _blur_amount > 0.0
	_hint.modulate.a = move_toward(_hint.modulate.a, 1.0 if _hint_wanted else 0.0, dt * 4.0)
	_hint.visible = _hint.modulate.a > 0.0
	if _toast_left <= 0.0 and not _toasts.is_empty():
		_toast_text.text = _toasts[0]
		_toast.reset_size()
		_toasts.remove_at(0)
		_toast_left = 2.6
	_toast_left = maxf(_toast_left - dt, 0.0)
	_toast.modulate.a = move_toward(_toast.modulate.a, 1.0 if _toast_left > 0.3 else 0.0, dt * 4.0)
	if wants_blur:
		_toast.modulate.a = 0.0
	_toast.visible = _toast.modulate.a > 0.0
