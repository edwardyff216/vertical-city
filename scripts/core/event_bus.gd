extends Node
## 全局信号总线（Autoload: EventBus，严禁声明同名 class_name）。

# ==============================================================================
# 局生命周期
# ==============================================================================
@warning_ignore("unused_signal")
signal run_started(run_state: RunState)
@warning_ignore("unused_signal")
signal run_loaded(run_state: RunState)
@warning_ignore("unused_signal")
signal run_ended(victory: bool, score: int, summary: Dictionary)
@warning_ignore("unused_signal")
signal run_abandoned()
@warning_ignore("unused_signal")
signal act_changed(new_act: int)
@warning_ignore("unused_signal")
signal floor_changed(new_floor: int)

# ==============================================================================
# 场景与房间切换
# ==============================================================================
@warning_ignore("unused_signal")
signal screen_change_requested(screen_name: String, params: Dictionary)
@warning_ignore("unused_signal")
signal room_entered(room_type: int, room_data: Dictionary)
@warning_ignore("unused_signal")
signal room_completed(room_type: int, rewards: Dictionary)
@warning_ignore("unused_signal")
signal map_opened(can_select_next: bool)
@warning_ignore("unused_signal")
signal map_closed()
@warning_ignore("unused_signal")
signal map_node_selected(node_pos: Vector2i)
signal location_selected(location_id: String)
signal location_travel_requested(location_id: String)
@warning_ignore("unused_signal")
signal map_updated()

# ==============================================================================
# 战斗流程与状态
# ==============================================================================
@warning_ignore("unused_signal")
signal combat_started(encounter_id: String, enemies: Array)
@warning_ignore("unused_signal")
signal combat_ended(victory: bool, escaped: bool, stats: Dictionary)
@warning_ignore("unused_signal")
signal combat_state_changed()
@warning_ignore("unused_signal")
signal player_turn_started(turn_num: int)
@warning_ignore("unused_signal")
signal player_turn_ended(turn_num: int)
@warning_ignore("unused_signal")
signal enemy_turn_started(turn_num: int)
@warning_ignore("unused_signal")
signal enemy_turn_ended(turn_num: int)
@warning_ignore("unused_signal")
signal energy_changed(current: int, max_energy: int)

@warning_ignore("unused_signal")
signal card_drawn(card_instance: CardInstance)
@warning_ignore("unused_signal")
signal card_played(card_instance: CardInstance, target_index: int)
@warning_ignore("unused_signal")
signal card_discarded(card_instance: CardInstance)
@warning_ignore("unused_signal")
signal card_exhausted(card_instance: CardInstance)
@warning_ignore("unused_signal")
signal card_created_in_combat(card_instance: CardInstance, pile: int)
@warning_ignore("unused_signal")
signal card_upgraded_in_combat(card_instance: CardInstance)
@warning_ignore("unused_signal")
signal piles_changed(draw_count: int, hand_count: int, discard_count: int, exhaust_count: int)

@warning_ignore("unused_signal")
signal power_applied(target_id: String, power_id: String, amount: int, total: int)
@warning_ignore("unused_signal")
signal power_removed(target_id: String, power_id: String)

@warning_ignore("unused_signal")
signal orb_channeled(orb_type: int, slot_index: int)
@warning_ignore("unused_signal")
signal orb_evoked(orb_type: int, slot_index: int)
@warning_ignore("unused_signal")
signal orbs_changed(orbs: Array, max_slots: int)

@warning_ignore("unused_signal")
signal stance_changed(old_stance: int, new_stance: int)
@warning_ignore("unused_signal")
signal mantra_changed(current_mantra: int)

@warning_ignore("unused_signal")
signal enemy_intent_changed(enemy_index: int, intent_data: IntentData)
@warning_ignore("unused_signal")
signal enemy_spawned(enemy_index: int, enemy_data: Variant)
@warning_ignore("unused_signal")
signal enemy_died(enemy_index: int, enemy_id: String)
@warning_ignore("unused_signal")
signal enemy_escaped(enemy_index: int, enemy_id: String)

# ==============================================================================
# 伤害 / 格挡 / 治疗 / 特效 / 音效
# ==============================================================================
@warning_ignore("unused_signal")
signal damage_dealt(source_id: String, target_id: String, amount: int, blocked: int, unblocked: int, is_hp_loss: bool)
@warning_ignore("unused_signal")
signal block_gained(target_id: String, amount: int, total_block: int)
@warning_ignore("unused_signal")
signal block_broken(target_id: String)
@warning_ignore("unused_signal")
signal healed(target_id: String, amount: int)

@warning_ignore("unused_signal")
signal floating_text_requested(world_pos: Vector2, text: String, color: Color, style: String)
@warning_ignore("unused_signal")
signal vfx_requested(vfx_id: String, world_pos: Vector2, params: Dictionary)
@warning_ignore("unused_signal")
signal screen_shake_requested(intensity: float, duration: float)
@warning_ignore("unused_signal")
signal sfx_requested(sfx_id: String, params: Dictionary)
@warning_ignore("unused_signal")
signal bgm_requested(track_id: String, fade_sec: float)
@warning_ignore("unused_signal")
signal relic_triggered(relic_id: String)

# ==============================================================================
# 局内资源 / 牌组 / 遗物 / 药水 / 钥匙 / 存档
# ==============================================================================
@warning_ignore("unused_signal")
signal deck_changed()
@warning_ignore("unused_signal")
signal card_added_to_deck(card_instance: CardInstance)
@warning_ignore("unused_signal")
signal card_removed_from_deck(card_instance: CardInstance)
@warning_ignore("unused_signal")
signal card_upgraded_in_deck(card_instance: CardInstance)

@warning_ignore("unused_signal")
signal relic_added(relic_id: String)
@warning_ignore("unused_signal")
signal relic_removed(relic_id: String)
@warning_ignore("unused_signal")
signal relic_counter_changed(relic_id: String, value: int)

@warning_ignore("unused_signal")
signal potion_added(slot_index: int, potion_id: String)
@warning_ignore("unused_signal")
signal potion_removed(slot_index: int, potion_id: String)
@warning_ignore("unused_signal")
signal potion_used(slot_index: int, potion_id: String, target_index: int)
@warning_ignore("unused_signal")
signal potion_slots_changed(new_slots: int)

@warning_ignore("unused_signal")
signal gold_changed(new_gold: int, delta: int)
@warning_ignore("unused_signal")
signal hp_changed(current_hp: int, max_hp: int, delta: int)
@warning_ignore("unused_signal")
signal key_obtained(key_type: int)

@warning_ignore("unused_signal")
signal save_completed(success: bool)
@warning_ignore("unused_signal")
signal save_deleted()
@warning_ignore("unused_signal")
signal settings_changed()

# ==============================================================================
# UI 提示框 / 弹窗 / 选牌请求
# ==============================================================================
@warning_ignore("unused_signal")
signal tooltip_show_requested(title: String, body: String, screen_pos: Vector2, accent_color: Color)
@warning_ignore("unused_signal")
signal tooltip_multi_show_requested(entries: Array, screen_pos: Vector2)
@warning_ignore("unused_signal")
signal tooltip_hide_requested()
@warning_ignore("unused_signal")
signal toast_requested(message: String, color: Color)

@warning_ignore("unused_signal")
signal modal_requested(modal_id: String, params: Dictionary)
@warning_ignore("unused_signal")
signal modal_closed(modal_id: String, result: Dictionary)

## 统一异步选牌协议：request 字典含 request_id, title_cn, cards, min_select, max_select,
## can_cancel, show_upgrade_preview, action_type, source_pile 等字段。
@warning_ignore("unused_signal")
signal card_choice_requested(request: Dictionary)
@warning_ignore("unused_signal")
signal card_choice_resolved(request_id: String, selected_cards: Array)
@warning_ignore("unused_signal")
signal deck_view_requested(pile_type: int, title: String, cards: Array)
