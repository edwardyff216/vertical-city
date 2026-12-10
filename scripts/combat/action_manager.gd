class_name ActionManager
extends RefCounted
## 1:1 杀戮尖塔确定性行动队列（支持 add_to_bottom / add_to_top、headless 同步模式、UI 帧动画与异步选牌挂起）。

const DEFAULT_MAX_STEPS: int = 2500

var actions: Array[CombatAction] = []
var current_action: CombatAction = null
## true 时立即同步执行全部入队行动（单元测试 / 模拟器零帧延迟）；false 时由 step(delta) 按动画时长推进。
var instant_mode: bool = false
var is_processing: bool = false

## 异步选牌挂起状态。
var is_waiting_for_choice: bool = false
var pending_choice_id: String = ""
var _pending_choice_cb: Callable = Callable()

var max_steps_guard: int = DEFAULT_MAX_STEPS
var _on_queue_idle: Callable = Callable()


func _init(p_instant_mode: bool = false) -> void:
	instant_mode = p_instant_mode


func set_idle_callback(cb: Callable) -> void:
	_on_queue_idle = cb


func add_to_bottom(cb: Callable, tag: String = "", duration: float = 0.0) -> void:
	if not cb.is_valid():
		return
	actions.append(CombatAction.new(cb, tag, duration))


func add_to_top(cb: Callable, tag: String = "", duration: float = 0.0) -> void:
	if not cb.is_valid():
		return
	actions.push_front(CombatAction.new(cb, tag, duration))


func add_action_bottom(action: CombatAction) -> void:
	if action != null:
		actions.append(action)


func add_action_top(action: CombatAction) -> void:
	if action != null:
		actions.push_front(action)


func add_delay_bottom(duration: float, tag: String = "delay") -> void:
	if instant_mode or duration <= 0.0:
		return
	actions.append(CombatAction.new(Callable(), tag, duration))


func pause_for_choice(request_id: String, on_resolved: Callable) -> void:
	is_waiting_for_choice = true
	pending_choice_id = request_id
	_pending_choice_cb = on_resolved


func resolve_choice(request_id: String, selected: Array) -> bool:
	if not is_waiting_for_choice or pending_choice_id != request_id:
		return false
	var cb: Callable = _pending_choice_cb
	is_waiting_for_choice = false
	pending_choice_id = ""
	_pending_choice_cb = Callable()
	if cb.is_valid():
		cb.call(selected)
	if instant_mode:
		flush_instant()
	return true


func is_empty() -> bool:
	return current_action == null and actions.is_empty()


func is_busy() -> bool:
	return is_waiting_for_choice or current_action != null or not actions.is_empty()


func clear() -> void:
	actions.clear()
	current_action = null
	is_processing = false
	is_waiting_for_choice = false
	pending_choice_id = ""
	_pending_choice_cb = Callable()


## 同步耗尽队列（遇到异步选牌挂起或安全步数上限即停止）。
func flush_instant() -> void:
	if is_processing:
		return
	is_processing = true
	var steps: int = 0
	while not is_waiting_for_choice and steps < max_steps_guard:
		if current_action == null:
			if actions.is_empty():
				break
			current_action = actions.pop_front() as CombatAction
		var act: CombatAction = current_action
		current_action = null
		if act != null:
			act.duration = 0.0
			act.execute_once()
			act.is_done = true
		steps += 1
	if steps >= max_steps_guard:
		push_warning("ActionManager: 触发最大步数保护 (%d)，已清空剩余行动以防死循环。" % max_steps_guard)
		actions.clear()
		current_action = null
	is_processing = false
	if is_empty() and not is_waiting_for_choice and _on_queue_idle.is_valid():
		_on_queue_idle.call()


## UI 模式下每帧推进；返回 true 表示本帧仍有未完成行动或等待选牌。
func step(delta: float, anim_scale: float = 1.0) -> bool:
	if instant_mode:
		flush_instant()
		return is_busy()
	if is_waiting_for_choice:
		return true

	var budget: int = 32
	var scale: float = maxf(0.05, anim_scale)
	while budget > 0 and not is_waiting_for_choice:
		budget -= 1
		if current_action == null:
			if actions.is_empty():
				if _on_queue_idle.is_valid():
					_on_queue_idle.call()
				return false
			current_action = actions.pop_front() as CombatAction
			if current_action == null:
				continue
			var executing: CombatAction = current_action
			executing.execute_once()
			if current_action != executing:
				continue
			if is_waiting_for_choice:
				current_action.is_done = true
				current_action = null
				return true
			if current_action.is_done or current_action.duration <= 0.0:
				current_action = null
				continue
			return true
		else:
			current_action.elapsed += delta
			if current_action.elapsed >= current_action.duration * scale:
				current_action.is_done = true
				current_action = null
				delta = 0.0
				continue
			return true
	return is_busy()
