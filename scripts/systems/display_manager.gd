class_name DisplayManager
extends Node

## 窗口模式管理：Windowed / Fullscreen。
## 统一负责 DisplayServer 调用、窗口尺寸与位置恢复、外部状态同步。
## 设置写盘由 GameShell 统一处理（同一个 user://settings.cfg），避免两个写入者互相覆盖。

signal mode_changed(fullscreen: bool)

## 当前是否全屏（以实际窗口状态为准）。
var fullscreen := false
## 运行环境不支持切换（例如编辑器 Embed Game 嵌入模式）。
var unsupported := false

var _windowed_size := Vector2i(1280, 720)
var _windowed_position := Vector2i(-1, -1)


## 当前环境能否操作窗口模式（headless 下不能）。
func is_available() -> bool:
	return DisplayServer.get_name() != "headless"


## 读取实际窗口模式并同步内部状态；外部（Alt+Tab、浏览器退出全屏）改变时也会更新。
func sync() -> void:
	if not is_available():
		return
	var actual := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if actual != fullscreen:
		fullscreen = actual
		unsupported = false
		mode_changed.emit(fullscreen)


## 切换到指定模式。返回是否真正生效。
func apply(value: bool) -> bool:
	if not is_available():
		return false
	# 以「实际窗口状态」比较，而不是内部变量：启动时变量已从配置读入，
	# 但窗口还没进入全屏，不能因此跳过真正的切换。
	var actual := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if value == actual and not unsupported:
		fullscreen = actual
		return true
	if not value:
		_go_windowed()
		fullscreen = false
		unsupported = false
		mode_changed.emit(fullscreen)
		return true
	return _go_fullscreen()


func toggle() -> bool:
	return apply(not fullscreen)


func _go_fullscreen() -> bool:
	# 记住窗口模式下的尺寸与位置，退出全屏时恢复。
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
		_windowed_size = DisplayServer.window_get_size()
		_windowed_position = DisplayServer.window_get_position()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	var ok := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if not ok:
		# 例如编辑器 Embed Game：窗口实际不受我们控制。
		unsupported = true
		fullscreen = false
		return false
	fullscreen = true
	unsupported = false
	mode_changed.emit(fullscreen)
	return true


func _go_windowed() -> void:
	if not is_available():
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	if _windowed_size.x > 0 and _windowed_size.y > 0:
		DisplayServer.window_set_size(_windowed_size)
	if _windowed_position.x >= 0 and _windowed_position.y >= 0:
		DisplayServer.window_set_position(_windowed_position)


## 供设置界面显示的当前模式名称。
func mode_name() -> String:
	return "Fullscreen" if fullscreen else "Windowed"
