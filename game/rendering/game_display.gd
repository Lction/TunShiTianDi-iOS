## 桌面全屏由 project.godot 在创建窗口时指定，地图和战场可独立于界面缩放。
class_name GameDisplay
extends RefCounted


const LOGICAL_WIDTH := 256
const LOGICAL_HEIGHT := 240
const WINDOWED_WIDTH: int = 1024
const WINDOWED_HEIGHT: int = 960

## 桌面可用 -- --touch-controls 在独立窗口预览手机布局。
static var touch_enabled := OS.has_feature("android") or OS.has_feature("ios") or "--touch-controls" in OS.get_cmdline_user_args()
## 安全区和移动端帧率限制与虚拟按键的显示开关相互独立。
static var safe_margin := Vector2i.ZERO
## 竖屏使用真实四边安全区，不再取四边最大值做对称留白。
static var safe_rect := Rect2i()
static var safe_window := Vector2i.ZERO
static var touch_hud_width := 0
## 按方向盘的基础尺寸保留行内留白，放大触控键不会改变菜单排版。
static var touch_pad_right := -LOGICAL_WIDTH


## 让系统在当前显示器上切换全屏，保留桌面分辨率。
static func apply_default_fullscreen() -> void:
	if not can_toggle_fullscreen():
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


## 嵌入运行时由编辑器管理窗口。
static func can_toggle_fullscreen() -> bool:
	return not touch_enabled and not Engine.is_editor_hint() and not Engine.is_embedded_in_editor() \
			and DisplayServer.get_name() != "headless"


static func is_portrait_window(window: Vector2i) -> bool:
	return window.y > window.x


## 当前是否处于触屏竖屏布局。
static func portrait() -> bool:
	return touch_enabled and is_portrait_window(render_size())


## 触屏竖屏使用实际安全区；横屏沿用四周取最大值的对称安全边距。
static func play_rect(window: Vector2i) -> Rect2i:
	if not touch_enabled:
		return Rect2i(Vector2i.ZERO, window)
	if is_portrait_window(window):
		if safe_window == window and safe_rect.has_area():
			return safe_rect
		return Rect2i(Vector2i.ZERO, window)
	return play_area(window, safe_margin)


## 同一设备横向时的宽画布宽度（按长边/短边换算）。竖屏用它保持左右视野一致。
static func landscape_canvas_width(window: Vector2i) -> int:
	var long_side := maxi(window.x, window.y)
	var short_side := maxi(1, mini(window.x, window.y))
	var span := LOGICAL_HEIGHT * float(long_side) / float(short_side)
	return LOGICAL_WIDTH + 2 * ceili(maxf(0.0, (span - LOGICAL_WIDTH) * 0.5))


static func portrait_canvas_available() -> bool:
	return touch_enabled and (OS.has_feature("ios") or "--touch-controls" in OS.get_cmdline_user_args())


## 竖屏视野宽度：越宽越接近横屏，但整体等比缩小时画面和文字越小。
static func portrait_view_width(window: Vector2i) -> int:
	const PORTRAIT_BALANCED := 360
	const PORTRAIT_WIDE := 428
	var landscape := landscape_canvas_width(window)
	match GameplaySettings.portrait_canvas():
		GameplaySettings.PortraitCanvas.STANDARD:
			return mini(LOGICAL_WIDTH, landscape)
		GameplaySettings.PortraitCanvas.WIDE:
			return mini(PORTRAIT_WIDE, landscape)
		GameplaySettings.PortraitCanvas.FULL:
			return landscape
		_:
			return mini(PORTRAIT_BALANCED, landscape)


## 竖屏顶部把横屏的宽画面等比缩到当前宽度，底部至少留出三成安全高度给虚拟按键。
static func portrait_frame_rect(window: Vector2i) -> Rect2:
	var play := play_rect(window)
	var wide := portrait_view_width(window)
	var scale := minf(play.size.x / float(wide), play.size.y * 0.7 / float(LOGICAL_HEIGHT))
	scale = maxf(scale, 0.01)
	var width := LOGICAL_WIDTH * scale
	var height := LOGICAL_HEIGHT * scale
	return Rect2(play.position.x + (play.size.x - width) * 0.5, play.position.y, width, height)


## 在独立窗口和桌面全屏之间切换。
static func toggle_fullscreen() -> void:
	if not can_toggle_fullscreen():
		return
	var fullscreen := DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN
	_set_mode(fullscreen)
	GameplaySettings.set_fullscreen(fullscreen)


static func restore_mode() -> void:
	if can_toggle_fullscreen() and not GameplaySettings.fullscreen():
		_set_mode(false)


static func _set_mode(fullscreen: bool) -> void:
	if not fullscreen:
		var area := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		# 从全屏恢复时系统沿用启动窗口的左上角，放大后底部可能越过任务栏。
		var border := DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
		var available := (area.size - border).min(Vector2i(WINDOWED_WIDTH, WINDOWED_HEIGHT))
		if available.x > 0 and available.y > 0:
			var size := Vector2i(frame_rect(available.x, available.y).size.floor())
			DisplayServer.window_set_size(size)
			var offset := DisplayServer.window_get_position() - DisplayServer.window_get_position_with_decorations()
			DisplayServer.window_set_position(area.position + (area.size - size - border) / 2 + offset)
	else:
		apply_default_fullscreen()


## 只扣除刘海和手势区。触控键叠在画面上，不参与游戏画幅或菜单缩放。
static func play_area(window: Vector2i, margin: Vector2i) -> Rect2i:
	var safe := (window - 2 * margin).max(Vector2i.ONE)
	return Rect2i((window - safe) / 2, safe)


## 只约束文字、指令和头像。两侧的地图和战场继续画到屏幕边缘。
static func hud_width(width: int) -> int:
	return mini(width, touch_hud_width) if touch_enabled and touch_hud_width > 0 else width


## 原始 256×240 画面在窗口中的居中矩形。
static func frame_rect(screen_width: int, screen_height: int) -> Rect2:
	var window := Vector2i(screen_width, screen_height)
	if touch_enabled and is_portrait_window(window):
		return portrait_frame_rect(window)
	var available := window
	if touch_enabled:
		available = play_area(available, safe_margin).size
	var scale := minf(available.x / float(GameDisplay.LOGICAL_WIDTH),
		available.y / float(GameDisplay.LOGICAL_HEIGHT))
	var width := GameDisplay.LOGICAL_WIDTH * scale
	var height := GameDisplay.LOGICAL_HEIGHT * scale
	return Rect2((screen_width - width) / 2.0, (screen_height - height) / 2.0, width, height)


## 窗口切换模式时系统报告的客户区尺寸可能滞后一帧，画面以实际根视口为准。
static func render_size() -> Vector2i:
	var tree := Engine.get_main_loop() as SceneTree
	var size := DisplayServer.window_get_size()
	if tree != null and tree.root != null and DisplayServer.get_name() != "headless":
		size = tree.root.size
	if size.x <= 0 or size.y <= 0:
		return Vector2i(WINDOWED_WIDTH, WINDOWED_HEIGHT)
	return size


## 三英寸左右的 4:3 掌机屏（如 1024×768、960×720）。菜单和对白改用大字排版。
## 方屏和更小的屏幕放不下 3 倍点阵，仍用原排版，横屏和大窗口也不受影响。
static func small_screen() -> bool:
	if touch_enabled:
		return false
	var view := render_size()
	return view.y >= 720 and view.y < 800 and view.x * 4 >= view.y * 5 and view.x * 2 < view.y * 3


## 1080p 的菜单和文字仍按 4.5 倍排版，场景图像使用整数像素。
static func art_scale(ui_scale: float) -> float:
	return 4.0 if is_equal_approx(ui_scale, 1080.0 / LOGICAL_HEIGHT) else ui_scale


## 以原视野中心为基准，两侧取整后多出的像素由窗口裁掉。
static func art_padding(canvas_width: int, ui_scale: float) -> Vector2i:
	if ui_scale <= 0.0:
		return Vector2i.ZERO
	if touch_enabled:
		var span := Vector2(render_size()) / art_scale(ui_scale)
		var extra := span - Vector2(canvas_width, LOGICAL_HEIGHT)
		if portrait():
			extra.y = 0.0
		return Vector2i((extra * 0.5).ceil()).max(Vector2i.ZERO)
	var extra := (ui_scale / art_scale(ui_scale) - 1.0) * 0.5
	return Vector2i(ceili(canvas_width * extra), ceili(LOGICAL_HEIGHT * extra))


## 快照合成层保持窗口比例，快照内部的地图和独立人物层使用相同的场景比例。
static func apply_canvas_layout(layer: Node2D, canvas_width: int, field := false) -> float:
	var window := render_size()
	var frame := frame_rect(window.x, window.y)
	var ui_scale := frame.size.y / float(LOGICAL_HEIGHT)
	if ui_scale <= 0.0:
		return 1.0
	var scale := art_scale(ui_scale) if field else ui_scale
	layer.scale = Vector2.ONE * scale
	if touch_enabled and is_portrait_window(window):
		layer.position = Vector2((window.x - canvas_width * scale) * 0.5, frame.position.y)
	else:
		layer.position = (Vector2(window) - Vector2(canvas_width, LOGICAL_HEIGHT) * scale) * 0.5
	return ui_scale
