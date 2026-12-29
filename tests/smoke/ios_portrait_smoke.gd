extends SceneTree
## 桌面触控预览下的 iOS 竖屏布局测试。
## 运行：godot --path . --windowed --resolution 432x768 --rendering-method gl_compatibility -s res://tests/smoke/ios_portrait_smoke.gd -- --touch-controls

const OUTPUT := "res://build/ios/portrait-preview"
const PORTRAIT_SIZE := Vector2i(432, 768)
const LANDSCAPE_SIZE := Vector2i(768, 432)
var app: GameApplication
var pad: TouchControls
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, label: String) -> void:
	print(("ok   " if value else "FAIL ") + label)
	if not value:
		failures += 1


func frames(count: int) -> void:
	for i in count:
		await process_frame


func point(node: Control) -> Vector2:
	return node.get_global_transform_with_canvas() * (node.size * 0.5)


func touch(id: int, position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = position
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func tap(node: Control, id := 0) -> void:
	touch(id, point(node), true)
	touch(id, point(node), false)
	await frames(5)


func capture(name: String) -> void:
	await frames(16)
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image != null:
		image.save_png(OUTPUT.path_join(name + ".png"))


func check_portrait_layout(label: String) -> Rect2:
	var frame := GameDisplay.frame_rect(root.size.x, root.size.y)
	check(GameDisplay.is_portrait_window(root.size), label + " portrait window")
	check(frame.position.y < 1.0 and frame.position.x >= 0.0, label + " game at top")
	check(absf(frame.size.y - frame.size.x * 240.0 / 256.0) < 1.0, label + " keeps 4:3 frame")
	check(frame.size.y <= root.size.y * 0.7 + 1.0, label + " reserves control area")
	for node_name in ["DirectionPad", "Confirm", "Cancel"]:
		var node: Control = pad.get_node(node_name)
		var rect := node.get_global_rect()
		check(rect.position.y >= frame.end.y, label + " " + node_name + " below frame")
		check(rect.position.x >= 0.0 and rect.end.x <= root.size.x + 0.5, label + " " + node_name + " inside width")
		check(rect.position.y >= 0.0 and rect.end.y <= root.size.y + 0.5, label + " " + node_name + " inside height")
	return frame


func _run() -> void:
	if DisplayServer.get_name() == "headless" or not GameDisplay.touch_enabled:
		printerr("Use a window with -- --touch-controls")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	GameplaySettings.settings_path = "user://PortraitCheck/settings.json"
	GameplaySettings.settings = GameplaySettings.SettingsData.new()
	root.mode = Window.MODE_WINDOWED
	root.size = PORTRAIT_SIZE
	app = load("res://game/main/main.tscn").instantiate()
	root.add_child(app)
	app.saves = SaveStore.new(OUTPUT.path_join("records-%d" % OS.get_process_id()))
	await frames(10)
	pad = app.touch_controls
	app.start_village_preview()
	app.records_active = false
	await frames(15)
	check_portrait_layout("boot")
	check(pad.visible, "virtual controls visible")
	check(GameTransitions.window_canvas_width() == GameDisplay.portrait_view_width(root.size),
			"portrait uses the selected canvas width")
	var directions := {"Up": 0, "Right": 1, "Down": 2, "Left": 3}
	for entry in directions:
		check(pad._hit(point(pad.get_node("DirectionPad/" + entry))) == directions[entry],
				"direction hit " + entry)
	check(pad._hit(point(pad.get_node("Confirm"))) == TouchControls.A, "A hit area")
	check(pad._hit(point(pad.get_node("Cancel"))) == TouchControls.B, "B hit area")
	var saved_canvas := GameplaySettings.portrait_canvas()
	GameplaySettings.set_portrait_canvas(GameplaySettings.PortraitCanvas.STANDARD)
	await frames(3)
	var standard_height := GameDisplay.frame_rect(root.size.x, root.size.y).size.y
	check(GameTransitions.window_canvas_width() == 256, "portrait 4:3 canvas option")
	GameplaySettings.set_portrait_canvas(GameplaySettings.PortraitCanvas.FULL)
	await frames(3)
	check(GameTransitions.window_canvas_width() == GameDisplay.landscape_canvas_width(root.size),
			"portrait full-width canvas option")
	check(GameDisplay.frame_rect(root.size.x, root.size.y).size.y < standard_height,
			"wider option gives a shorter frame")
	GameplaySettings.set_portrait_canvas(saved_canvas)
	await frames(3)

	# 模拟刘海和底部手势区，确认竖屏按键不会越过安全区。
	var saved_rect := GameDisplay.safe_rect
	var saved_window := GameDisplay.safe_window
	var simulated := Vector2i(480, 900)
	GameDisplay.safe_window = simulated
	GameDisplay.safe_rect = Rect2i(0, 60, 480, 780)
	var simulated_play := GameDisplay.play_rect(simulated)
	var simulated_frame := GameDisplay.frame_rect(simulated.x, simulated.y)
	check(is_equal_approx(simulated_frame.position.y, 60.0), "safe area pushes game below notch")
	pad._layout_buttons(simulated_play, simulated)
	for node_name in ["DirectionPad", "Confirm", "Cancel"]:
		var node: Control = pad.get_node(node_name)
		var rect := node.get_global_rect()
		check(rect.position.y >= simulated_frame.end.y and rect.end.y <= simulated_play.end.y + 0.5,
				"safe area " + node_name + " clear of notch and home bar")
	pad._layout()
	GameDisplay.safe_window = saved_window
	GameDisplay.safe_rect = saved_rect
	await capture("village")

	var before: int = app.state.x
	touch(0, point(pad.get_node("DirectionPad/Right")), true)
	await frames(20)
	touch(0, point(pad.get_node("DirectionPad/Right")), false)
	await frames(8)
	check(app.state.x > before, "portrait direction pad walks")

	await tap(pad.get_node("Cancel"))
	check(app.mode == ScreenMode.MENU, "B opens field menu")
	await capture("menu")
	await tap(pad.get_node("Cancel"))
	check(app.mode == ScreenMode.WORLD, "B closes field menu")
	await tap(pad.get_node("Cancel"))
	for i in 7:
		await tap(pad.get_node("DirectionPad/Down"))
	await tap(pad.get_node("Confirm"))
	check(app.menu != null and app.menu.title == "设置", "A opens settings")
	await capture("settings")
	FieldSettings._show_display(app)
	await frames(3)
	var portrait_option_found := false
	for entry in app.menu.entries:
		if entry is FieldSettings.Option and entry.caption == "竖屏视野":
			portrait_option_found = true
	check(portrait_option_found, "portrait view option listed in display settings")
	FieldSettings._show_mapping(app)
	await frames(5)
	check(app.menu is InputMappingMenu, "mapping menu opens")
	await capture("mapping")
	app.return_to_world()
	await frames(5)

	# 对话结束后的旧窗格重绘转场：快照必须从竖屏顶部画面裁剪。
	app.say("竖屏转场对齐测试", -1, func(): pass)
	await frames(20)
	GameFieldRedraw.redraw_source_field(app, func(): app.return_to_world())
	await frames(1)
	var frame_top := -GameDisplay.frame_rect(root.size.x, root.size.y).position.y
	var frozen: SceneCapture = null
	if app.visual_before != null:
		frozen = app.visual_before.frame as SceneCapture
	check(frozen != null and is_equal_approx(frozen.viewport.canvas_transform.origin.y, frame_top),
			"redraw snapshot aligned to top frame")
	var transition_guard := 0
	while app.mode == ScreenMode.TRANSITION and transition_guard < 120:
		await process_frame
		transition_guard += 1
	check(app.visual_stages == null and app.mode == ScreenMode.WORLD, "redraw transition returns to world")
	await frames(5)

	root.size = LANDSCAPE_SIZE
	await frames(12)
	var landscape := GameDisplay.frame_rect(root.size.x, root.size.y)
	check(not GameDisplay.is_portrait_window(root.size), "rotates to landscape")
	check(landscape.size.y <= root.size.y + 0.5 and landscape.position.x > 0.0, "landscape frame centered")
	await capture("landscape")
	root.size = PORTRAIT_SIZE
	await frames(12)
	check_portrait_layout("rotated back")
	await capture("portrait-again")
	print("PORTRAIT FAILS=", failures)
	quit(1 if failures > 0 else 0)
