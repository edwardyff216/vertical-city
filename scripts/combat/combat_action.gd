class_name CombatAction
extends RefCounted
## 战斗行动队列中的单个原子行动节点。

var tag: String = ""
var duration: float = 0.0
var elapsed: float = 0.0
var started: bool = false
var is_done: bool = false
var callback: Callable = Callable()


func _init(p_callback: Callable = Callable(), p_tag: String = "", p_duration: float = 0.0) -> void:
	callback = p_callback
	tag = p_tag
	duration = maxf(0.0, p_duration)


func execute_once() -> void:
	if started:
		return
	started = true
	if callback.is_valid():
		callback.call()
	if duration <= 0.0:
		is_done = true
