#!/usr/bin/env python3
"""Static analyzer for the sljt Godot 4.7 (GDScript 2.0) project.

Checks:
  - godot3    : Residual Godot 3 syntax (export, onready, yield, rand_range, .instance, etc.)
  - classname : Duplicate class_name declarations and collisions with project.godot Autoloads
  - paths     : Missing preload("res://...") / load("res://...") targets, autoload paths,
                main_scene, and simple preload circular dependencies
  - tscn      : Missing ext_resource paths, broken ExtResource/SubResource references, duplicate IDs
  - shaders   : Basic .gdshader sanity (shader_type declaration)
  - worldview : Explicitly prohibited WORLDVIEW.md terms in game and preview copy
  - indent    : Mixed tabs and spaces in leading whitespace
  - variant   : Common Variant ':=' type inference traps in GDScript 2.0
  - data      : Synced with ARCHITECTURE.md §5 & §6 canonical `"op"` effect instruction schema:
                - Detects legacy `"type"` key misused in place of `"op"` in effect dicts
                - Detects missing `"op"` key inside effect arrays (`effects`, `upgraded_effects`,
                  `a17_effects`, `then`, `else`, `on_unblocked`, `on_fatal`, `per_card_effects`,
                  relic `on_*` hooks)
                - Detects unregistered `"op"` values & case mismatches (e.g. `damage_per_x` vs
                  `damage_per_X`)
                - Auto-syncs additional ops from ARCHITECTURE.md §5.2/§6.3 & scripts/combat/*.gd
                - Checks Chinese text fields (`name_cn`, `description_cn`, `text_cn`, `label_cn`,
                  etc.), TODO markers, suspicious `!TOKEN!` typos, and duplicate top-level IDs

Usage:
  python3 tests/static_check.py [--project DIR] [--strict] [--json] [--only a,b,c]
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
from collections import defaultdict
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import Dict, List, Optional, Sequence, Set, Tuple

# Canonical combat/card/potion/enemy/relic effect `op` values (ARCHITECTURE.md §5.2).
CANONICAL_COMBAT_OPS: Set[str] = {
    # 伤害类
    "damage",
    "damage_all",
    "damage_random",
    "damage_per_X",
    # 格挡类
    "block",
    "gain_block_per_X",
    "double_block",
    # 能力 / 状态（Power）类
    "apply_power",
    "apply_power_all",
    "apply_power_random",
    "remove_debuffs",
    "remove_power",
    "double_strength",
    "double_poison",
    "trigger_poison",
    # 抽牌 / 弃牌 / 消耗 / 牌堆操作类
    "draw",
    "discard_choose",
    "discard_random",
    "exhaust_choose",
    "exhaust_random",
    "exhaust_hand",
    "exhaust_non_attack",
    "fetch_pile_choose",
    "put_on_draw_choose",
    "play_top_draw",
    "scry",
    # 能量 / 生命 / 金币类
    "gain_energy",
    "gain_energy_next_turn",
    "multiply_energy",
    "heal",
    "lose_hp",
    "increase_max_hp",
    "gain_gold",
    # 生成 / 升级 / 复制 / 发现卡牌类
    "add_card_hand",
    "add_card_draw",
    "add_card_discard",
    "upgrade_hand_choose",
    "upgrade_hand_all",
    "upgrade_hand_random",
    "upgrade_all_combat",
    "discover_card",
    "copy_card",
    # 充能球与姿态 / 真言类
    "channel_orb",
    "evoke_orb",
    "evoke_all_orbs",
    "add_orb_slot",
    "remove_orb_slot",
    "change_stance",
    "gain_mantra",
    # 回合 / 敌人特殊 / 通用扩展类
    "end_turn",
    "skip_enemy_turn",
    "split_enemy",
    "spawn_minion",
    "steal_gold",
    "escape",
    "die",
    "custom",
    # 条件与循环包装指令
    "if_target_has_power",
    "if_stance",
    "if_last_card_type",
    "if_enemy_intends_attack",
    "if_fatal",
    "repeat_x",
}

# Canonical event `op` values (ARCHITECTURE.md §6.3).
CANONICAL_EVENT_OPS: Set[str] = {
    "event_gain_gold",
    "event_lose_gold",
    "event_heal",
    "event_heal_pct",
    "event_lose_hp",
    "event_lose_hp_pct",
    "event_increase_max_hp",
    "event_decrease_max_hp",
    "event_add_card",
    "event_add_curse",
    "event_remove_card_choose",
    "event_upgrade_card_choose",
    "event_upgrade_random",
    "event_transform_card_choose",
    "event_duplicate_card_choose",
    "event_add_relic",
    "event_add_random_relic",
    "event_remove_relic",
    "event_add_potion",
    "event_start_combat",
    "event_custom",
}

# Dictionary keys whose Array values hold effect instruction Dictionaries (`{"op": ...}`).
EFFECT_ARRAY_KEYS: Set[str] = {
    "effects",
    "upgraded_effects",
    "a17_effects",
    "a18_effects",
    "a19_effects",
    "then",
    "else",
    "on_unblocked",
    "on_fatal",
    "per_card_effects",
    # Relic hooks (ARCHITECTURE.md §6.1)
    "on_combat_start",
    "on_combat_start_post_draw",
    "on_player_turn_start",
    "on_player_turn_end",
    "on_enemy_turn_start",
    "on_card_play",
    "on_attack_play",
    "on_skill_play",
    "on_power_play",
    "on_card_exhaust",
    "on_card_discard",
    "on_shuffle",
    "on_attacked",
    "on_hp_loss",
    "on_enemy_death",
    "on_orb_channeled",
    "on_stance_change",
    "on_potion_use",
    "on_victory",
    "on_pickup",
    "on_enter_room",
    "on_rest",
    "on_chest_open",
    "on_shop_enter",
    "on_card_added",
}

# Allowed dynamic placeholder tokens in card/potion description_cn (ARCHITECTURE.md §5.1 & §7).
VALID_BANG_TOKENS: Set[str] = {"!D!", "!B!", "!M!", "!M2!", "!H!", "!X!", "!P!", "!MISC!"}

SKIP_DIRS: Set[str] = {".godot", ".git", ".import", "__pycache__", "node_modules"}
ALL_CATEGORIES: Tuple[str, ...] = (
    "godot3",
    "classname",
    "paths",
    "tscn",
    "shaders",
    "indent",
    "variant",
    "data",
    "worldview",
)

WORLDVIEW_TERMS_RE = re.compile("魔法|法力|地牢|祭坛|恶魔|圣骑士")

CJK_RE = re.compile(r"[\u4e00-\u9fff\u3400-\u4dbf\u3000-\u303f\uff00-\uffef]")
TODO_MARKER_RE = re.compile(r"\b(TODO|FIXME|TBD|XXX)\b")
BANG_TOKEN_RE = re.compile(r"![A-Za-z][A-Za-z0-9_]*!")

# Godot 3 patterns applied to code with strings and comments stripped.
GODOT3_RULES: List[Tuple[str, re.Pattern[str], str, str]] = [
    (
        "godot3-export",
        re.compile(r"^\s*export(?:\s*\(|\s+var\b|\s+[A-Za-z_])"),
        "ERROR",
        "Godot 3 'export' syntax detected; use '@export' in Godot 4",
    ),
    (
        "godot3-onready",
        re.compile(r"^\s*onready\s+var\b"),
        "ERROR",
        "Godot 3 'onready var' syntax detected; use '@onready var' in Godot 4",
    ),
    (
        "godot3-tool",
        re.compile(r"^\s*tool\s*$"),
        "ERROR",
        "Godot 3 'tool' keyword detected; use '@tool' in Godot 4",
    ),
    (
        "godot3-yield",
        re.compile(r"\byield\s*\("),
        "ERROR",
        "Godot 3 'yield(...)' detected; use 'await' in Godot 4",
    ),
    (
        "godot3-rand-range",
        re.compile(r"(?<![.\w])rand_range\s*\("),
        "ERROR",
        "Godot 3 'rand_range(...)' detected; use 'randf_range(...)' or 'randi_range(...)' in Godot 4",
    ),
    (
        "godot3-instance",
        re.compile(r"\.instance\s*\("),
        "ERROR",
        "Godot 3 '.instance()' detected; use '.instantiate()' in Godot 4",
    ),
    (
        "godot3-setget",
        re.compile(r"\bvar\b[^#\n]*\bsetget\b"),
        "ERROR",
        "Godot 3 'setget' syntax detected; use inline 'set(v): / get:' properties in Godot 4",
    ),
    (
        "godot3-pool-array",
        re.compile(r"\bPool(Byte|Int|Real|String|Vector2|Vector3|Color)Array\b"),
        "ERROR",
        "Godot 3 Pool*Array type detected; use Packed*Array in Godot 4",
    ),
    (
        "godot3-os-ticks",
        re.compile(r"\bOS\.get_ticks_(msec|usec)\s*\("),
        "ERROR",
        "Godot 3 'OS.get_ticks_*()' detected; use 'Time.get_ticks_*()' in Godot 4",
    ),
    (
        "godot3-spatial",
        re.compile(r"^\s*extends\s+Spatial\b"),
        "ERROR",
        "Godot 3 'extends Spatial' detected; use 'Node3D' in Godot 4",
    ),
    (
        "godot3-connect-3arg",
        re.compile(r"\.connect\s*\(\s*\"\"[^,)]*,\s*[^,)]+,\s*\"\""),
        "WARN",
        "Possible Godot 3 3-argument connect(signal, target, method); use signal.connect(callable)",
    ),
]

CLASS_NAME_RE = re.compile(r"^\s*class_name\s+([A-Za-z_][A-Za-z0-9_]*)")
PRELOAD_LOAD_RE = re.compile(
    r"""(?<![.\w])(preload|load)\s*\(\s*(['"])(res://[^'"]+)\2\s*\)"""
)
EXISTS_GUARD_RE = re.compile(
    r"""\b(ResourceLoader\.exists|FileAccess\.file_exists|DirAccess\.dir_exists_absolute)\b"""
)
SAFE_CAST_WRAP_RE = re.compile(
    r"^(?:int|float|str|bool|String|StringName|NodePath|Vector2|Vector2i|"
    r"Vector3|Vector3i|Color|Rect2|Rect2i|Array|Dictionary|"
    r"PackedStringArray|PackedInt32Array|PackedFloat32Array|PackedVector2Array|"
    r"PackedByteArray|PackedColorArray)\s*\("
)
SAFE_AS_SUFFIX_RE = re.compile(r"\bas\s+[A-Za-z_][A-Za-z0-9_.]*\s*$")
INFER_ASSIGN_RE = re.compile(r"^\s*(?:var|const)\s+([A-Za-z_][A-Za-z0-9_]*)\s*:=\s*(.+?)\s*$")
FOR_VAR_RE = re.compile(r"^\s*for\s+([A-Za-z_][A-Za-z0-9_]*)\s*:=\s*")

# Variant-returning RHS expressions that commonly fail strict inference in Godot 4.
VARIANT_PATTERNS: List[Tuple[str, re.Pattern[str], str]] = [
    (
        "variant-dict-get",
        re.compile(r"\.get\s*\("),
        "Dictionary/Object.get() returns Variant; declare explicit type instead of ':='",
    ),
    (
        "variant-subscript",
        re.compile(r"^[A-Za-z_][A-Za-z0-9_.]*\s*\["),
        "Subscript indexing may return Variant (untyped Array/Dictionary); prefer explicit type",
    ),
    (
        "variant-array-pop",
        re.compile(r"\.(?:pop_back|pop_front|pop_at|pick_random|front|back|min|max)\s*\("),
        "Array accessor may return Variant; declare explicit type instead of ':='",
    ),
    (
        "variant-json-parse",
        re.compile(r"\bJSON\.parse_string\s*\("),
        "JSON.parse_string() returns Variant; declare explicit type instead of ':='",
    ),
    (
        "variant-load",
        re.compile(r"(?<![.\w])load\s*\("),
        "load() returns Resource (often narrowed with 'as'); use explicit type or 'as T'",
    ),
    (
        "variant-call",
        re.compile(r"\.(?:call|callv|get_meta|get_indexed)\s*\("),
        "Dynamic call/meta accessor returns Variant; declare explicit type instead of ':='",
    ),
    (
        "variant-math-builtin",
        re.compile(r"^(?:min|max|clamp|lerp|abs|sign|wrap|snapped)\s*\("),
        "Builtin math helper returns Variant in GDScript 2.0; use mini/minf/maxi/maxf/clampi/clampf/lerpf or explicit type",
    ),
]

CN_FIELDS_REQUIRED: Set[str] = {"name_cn", "description_cn", "text_cn", "label_cn"}
CN_FIELDS_ALL_PATTERN = (
    "name_cn|description_cn|upgraded_description_cn|flavor_cn|move_name_cn|"
    "text_cn|label_cn|sublabel_cn|disabled_reason_cn"
)
CN_FIELD_ASSIGN_RE = re.compile(
    rf"""(?:\.({CN_FIELDS_ALL_PATTERN})\s*=\s*|['"]({CN_FIELDS_ALL_PATTERN})['"]\s*:\s*)(['"])((?:\\.|(?!\3).)*)\3"""
)
DATA_ID_RE = re.compile(
    r"""^\s*(?:(?:[A-Za-z_][A-Za-z0-9_]*\.)?id\s*=\s*|['"]id['"]\s*:\s*)(['"])([A-Za-z0-9_:\-]+)\1"""
)
LEGACY_TYPE_VAL_RE = re.compile(
    r"""['"]type['"]\s*:\s*(['"])([a-z][A-Za-z0-9_]*)\1"""
)
OP_KEY_VAL_RE = re.compile(
    r"""['"]op['"]\s*:\s*(['"])([a-z][A-Za-z0-9_]*)\1"""
)
# Token used inside simple GDScript dict/array scanner for scripts/data/*.gd.
GD_TOK_RE = re.compile(
    r"""(?P<tstr>\"\"\"[\s\S]*?\"\"\"|'''[\s\S]*?''')"""
    r"""|(?P<str>"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*')"""
    r"""|(?P<comment>#[^\n]*)"""
    r"""|(?P<punct>[\[\]\{\}:,])"""
    r"""|(?P<ident>[A-Za-z_][A-Za-z0-9_]*)"""
    r"""|(?P<nl>\n)"""
)

# Values of `"type"` that belong to non-effect enums/metadata (never flagged outside effect arrays).
NON_EFFECT_TYPE_VALUES: Set[str] = {
    "attack",
    "skill",
    "power",
    "status",
    "curse",
    "buff",
    "debuff",
    "normal",
    "elite",
    "boss",
    "minion",
    "monster",
    "rest",
    "shop",
    "treasure",
    "event",
    "neow",
    "starter",
    "common",
    "uncommon",
    "rare",
    "special",
    "attack_buff",
    "attack_debuff",
    "attack_defend",
    "strong_debuff",
    "defend",
    "defend_buff",
    "defend_debuff",
    "magic",
    "sleep",
    "stun",
    "unknown",
    "flame",
    "lightning",
    "tornado",
    "frost",
    "dark",
    "plasma",
    "calm",
    "wrath",
    "divinity",
    "none",
    "page",
    "choice",
    "leave",
    "combat",
    "reward",
}


@dataclass
class Issue:
    severity: str  # "ERROR" or "WARN"
    category: str
    rule: str
    file: str
    line: int
    message: str


def iter_project_files(root: Path, suffixes: Tuple[str, ...]) -> List[Path]:
    found: List[Path] = []
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
        for name in sorted(filenames):
            if name.endswith(suffixes):
                found.append(Path(dirpath) / name)
    return found


def rel_path(root: Path, path: Path) -> str:
    try:
        return path.relative_to(root).as_posix()
    except ValueError:
        return path.as_posix()


def strip_inline_comment(raw: str) -> str:
    if "#" not in raw:
        return raw
    q: Optional[str] = None
    i = 0
    n = len(raw)
    while i < n:
        ch = raw[i]
        if q is not None:
            if ch == "\\" and i + 1 < n:
                i += 2
                continue
            if ch == q:
                q = None
        else:
            if ch in ('"', "'"):
                q = ch
            elif ch == "#":
                return raw[:i]
        i += 1
    return raw


def strip_gd_strings_and_comments(lines: Sequence[str]) -> Tuple[List[str], List[bool]]:
    """Return code lines with string contents emptied (keeping quotes) and comments removed,
    plus a boolean list indicating whether a line started inside a multiline string literal."""
    stripped: List[str] = []
    in_multiline_start: List[bool] = []
    in_triple: Optional[str] = None

    for raw in lines:
        in_multiline_start.append(in_triple is not None)
        out: List[str] = []
        i = 0
        n = len(raw)
        in_single: Optional[str] = None

        while i < n:
            ch = raw[i]
            if in_triple is not None:
                if raw.startswith(in_triple, i):
                    out.append(in_triple)
                    in_triple = None
                    i += 3
                else:
                    i += 1
                continue

            if in_single is not None:
                if ch == "\\" and i + 1 < n:
                    i += 2
                    continue
                if ch == in_single:
                    out.append(in_single)
                    in_single = None
                i += 1
                continue

            if ch == "#":
                break
            if raw.startswith('"""', i) or raw.startswith("'''", i):
                in_triple = raw[i : i + 3]
                out.append(in_triple)
                i += 3
                continue
            if ch in ('"', "'"):
                in_single = ch
                out.append(ch)
                i += 1
                continue
            out.append(ch)
            i += 1

        stripped.append("".join(out))

    return stripped, in_multiline_start


def parse_project_godot(project_file: Path) -> Tuple[Dict[str, Tuple[str, int]], Optional[Tuple[str, int]]]:
    """Parse [autoload] entries and run/main_scene from project.godot."""
    autoloads: Dict[str, Tuple[str, int]] = {}
    main_scene: Optional[Tuple[str, int]] = None
    if not project_file.is_file():
        return autoloads, main_scene

    section = ""
    autoload_re = re.compile(r'^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*"\*?(res://[^"]+)"')
    main_scene_re = re.compile(r'^\s*run/main_scene\s*=\s*"(res://[^"]+)"')
    for lineno, line in enumerate(project_file.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
        s = line.strip()
        if not s or s.startswith(";"):
            continue
        if s.startswith("[") and s.endswith("]"):
            section = s[1:-1].strip()
            continue
        if section == "autoload":
            m = autoload_re.match(line)
            if m:
                autoloads[m.group(1)] = (m.group(2), lineno)
        elif section == "application":
            m = main_scene_re.match(line)
            if m:
                main_scene = (m.group(1), lineno)
    return autoloads, main_scene


def res_to_fs(root: Path, res_path: str) -> Path:
    return root / res_path[len("res://") :]


def discover_registered_effect_ops(root: Path) -> Tuple[Set[str], List[str]]:
    """Collect canonical `op` names from built-in schema, ARCHITECTURE.md §5.2/§6.3, and scripts/combat/*.gd."""
    known: Set[str] = set(CANONICAL_COMBAT_OPS) | set(CANONICAL_EVENT_OPS)
    sources: List[str] = ["builtin"]

    arch = root / "ARCHITECTURE.md"
    if arch.is_file():
        text = arch.read_text(encoding="utf-8", errors="replace")
        in_op_section = False
        arch_ops: Set[str] = set()
        row_re = re.compile(r"^\|\s*`([a-z][A-Za-z0-9_]*)`\s*\|")
        for line in text.splitlines():
            if line.startswith("### 5.2"):
                in_op_section = True
                continue
            if in_op_section and line.startswith("## "):
                in_op_section = False
            if in_op_section:
                rm = row_re.match(line.strip())
                if rm and rm.group(1) != "op":
                    arch_ops.add(rm.group(1))
            elif line.startswith("事件常用 `op`"):
                for tok in re.findall(r"`(event_[a-z0-9_]+)`", line):
                    arch_ops.add(tok)
        if arch_ops:
            known.update(arch_ops)
            sources.append("ARCHITECTURE.md")

    combat_dir = root / "scripts" / "combat"
    if combat_dir.is_dir():
        case_re = re.compile(r'^\s*["\']([a-z][A-Za-z0-9_]*)["\']\s*(?:,|\s*:)')
        match_op_re = re.compile(r"^\s*match\s+(?:op|eff_op|effect_op|instruction)\b")
        found_any = False
        for gd in sorted(combat_dir.rglob("*.gd")):
            lines = gd.read_text(encoding="utf-8", errors="replace").splitlines()
            in_match_op = False
            match_indent = 0
            for line in lines:
                stripped_line = line.strip()
                if not stripped_line or stripped_line.startswith("#"):
                    continue
                indent = len(line) - len(line.lstrip("\t "))
                if match_op_re.match(line):
                    in_match_op = True
                    match_indent = indent
                    continue
                if in_match_op and indent <= match_indent:
                    in_match_op = False
                if in_match_op and indent == match_indent + 1:
                    if case_re.match(line) and stripped_line.endswith(":"):
                        for tok in re.findall(r'["\']([a-z][A-Za-z0-9_]*)["\']', stripped_line):
                            known.add(tok)
                            found_any = True
        if found_any:
            sources.append("scripts/combat/*.gd")

    return known, sources


def check_godot3(rpath: str, stripped: Sequence[str], issues: List[Issue]) -> None:
    for lineno, line in enumerate(stripped, 1):
        if not line.strip():
            continue
        for rule, pat, sev, msg in GODOT3_RULES:
            if pat.search(line):
                issues.append(Issue(sev, "godot3", rule, rpath, lineno, msg))


def check_indent(
    rpath: str,
    raw_lines: Sequence[str],
    stripped: Sequence[str],
    in_multiline: Sequence[bool],
    issues: List[Issue],
) -> None:
    tab_lines: List[int] = []
    space_lines: List[int] = []
    paren_depth = 0

    for idx, (raw, code) in enumerate(zip(raw_lines, stripped)):
        lineno = idx + 1
        if in_multiline[idx]:
            continue
        if raw.strip() == "" or raw.lstrip().startswith("#"):
            continue

        ws_len = len(raw) - len(raw.lstrip(" \t"))
        ws = raw[:ws_len]
        if "\t" in ws and " " in ws:
            issues.append(
                Issue(
                    "ERROR",
                    "indent",
                    "mixed-indent-line",
                    rpath,
                    lineno,
                    "Mixed tabs and spaces in leading indentation on the same line",
                )
            )
        elif paren_depth == 0 and ws:
            if ws.startswith("\t"):
                tab_lines.append(lineno)
            elif ws.startswith(" "):
                space_lines.append(lineno)

        paren_depth += code.count("(") + code.count("[") + code.count("{")
        paren_depth -= code.count(")") + code.count("]") + code.count("}")
        if paren_depth < 0:
            paren_depth = 0

    if tab_lines and space_lines:
        issues.append(
            Issue(
                "WARN",
                "indent",
                "mixed-indent-file",
                rpath,
                space_lines[0] if len(tab_lines) >= len(space_lines) else tab_lines[0],
                f"File mixes tab-indented lines ({len(tab_lines)}) and space-indented lines ({len(space_lines)}); Godot GDScript convention prefers tabs",
            )
        )


def check_variant_infer(rpath: str, stripped: Sequence[str], issues: List[Issue]) -> None:
    for lineno, line in enumerate(stripped, 1):
        if FOR_VAR_RE.match(line):
            issues.append(
                Issue(
                    "ERROR",
                    "variant",
                    "for-infer",
                    rpath,
                    lineno,
                    "Invalid ':=' syntax in for-loop header; use 'for x: Type in ...' or 'for x in ...'",
                )
            )
            continue
        m = INFER_ASSIGN_RE.match(line)
        if not m:
            continue
        rhs = m.group(2).strip()
        if not rhs:
            continue
        if rhs[0] in ("[", "{", '"', "'"):
            continue
        if SAFE_AS_SUFFIX_RE.search(rhs) or SAFE_CAST_WRAP_RE.match(rhs):
            continue

        for rule, pat, msg in VARIANT_PATTERNS:
            if pat.search(rhs):
                issues.append(Issue("WARN", "variant", rule, rpath, lineno, msg))
                break


def check_preload_cycles(preload_graph: Dict[str, List[Tuple[str, int]]], issues: List[Issue]) -> None:
    state: Dict[str, int] = {}
    stack: List[str] = []
    reported: Set[Tuple[str, ...]] = set()

    def dfs(node: str) -> None:
        state[node] = 1
        stack.append(node)
        for nxt, lineno in preload_graph.get(node, []):
            st = state.get(nxt, 0)
            if st == 1:
                idx = stack.index(nxt)
                cycle = stack[idx:]
                min_i = cycle.index(min(cycle))
                canon = tuple(cycle[min_i:] + cycle[:min_i])
                if canon not in reported:
                    reported.add(canon)
                    chain = " -> ".join(list(cycle) + [nxt])
                    issues.append(
                        Issue(
                            "ERROR",
                            "paths",
                            "preload-cycle",
                            node,
                            lineno,
                            f"Circular preload() dependency: {chain}",
                        )
                    )
            elif st == 0 and nxt in preload_graph:
                dfs(nxt)
        stack.pop()
        state[node] = 2

    for node in sorted(preload_graph.keys()):
        if state.get(node, 0) == 0:
            dfs(node)


def check_tscn_file(root: Path, path: Path, issues: List[Issue]) -> None:
    rpath = rel_path(root, path)
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    ext_ids: Set[str] = set()
    sub_ids: Set[str] = set()
    ext_refs: List[Tuple[str, int]] = []
    sub_refs: List[Tuple[str, int]] = []

    ext_hdr_re = re.compile(r"^\[ext_resource\b(.*)\]\s*$")
    sub_hdr_re = re.compile(r"^\[sub_resource\b(.*)\]\s*$")
    attr_path_re = re.compile(r'\bpath="(res://[^"]+)"')
    attr_id_re = re.compile(r'\bid=(?:"([^"]+)"|([0-9]+))')
    ext_use_re = re.compile(r'\bExtResource\(\s*(?:"([^"]+)"|([0-9]+))\s*\)')
    sub_use_re = re.compile(r'\bSubResource\(\s*(?:"([^"]+)"|([0-9]+))\s*\)')

    for lineno, line in enumerate(lines, 1):
        em = ext_hdr_re.match(line)
        if em:
            attrs = em.group(1)
            pm = attr_path_re.search(attrs)
            if pm:
                res_p = pm.group(1)
                if not res_to_fs(root, res_p).exists():
                    issues.append(
                        Issue(
                            "ERROR",
                            "tscn",
                            "missing-ext-resource",
                            rpath,
                            lineno,
                            f"ext_resource target does not exist: {res_p}",
                        )
                    )
            im = attr_id_re.search(attrs)
            if im:
                eid = im.group(1) or im.group(2)
                if eid in ext_ids:
                    issues.append(
                        Issue(
                            "ERROR",
                            "tscn",
                            "duplicate-ext-id",
                            rpath,
                            lineno,
                            f"Duplicate ext_resource id '{eid}'",
                        )
                    )
                ext_ids.add(eid)
            continue

        sm = sub_hdr_re.match(line)
        if sm:
            attrs = sm.group(1)
            im = attr_id_re.search(attrs)
            if im:
                sid = im.group(1) or im.group(2)
                if sid in sub_ids:
                    issues.append(
                        Issue(
                            "ERROR",
                            "tscn",
                            "duplicate-sub-id",
                            rpath,
                            lineno,
                            f"Duplicate sub_resource id '{sid}'",
                        )
                    )
                sub_ids.add(sid)
            continue

        for m in ext_use_re.finditer(line):
            ext_refs.append((m.group(1) or m.group(2), lineno))
        for m in sub_use_re.finditer(line):
            sub_refs.append((m.group(1) or m.group(2), lineno))

    for eid, lineno in ext_refs:
        if eid not in ext_ids:
            issues.append(
                Issue(
                    "ERROR",
                    "tscn",
                    "dangling-ext-ref",
                    rpath,
                    lineno,
                    f"ExtResource('{eid}') has no matching [ext_resource] declaration",
                )
            )
    for sid, lineno in sub_refs:
        if sid not in sub_ids:
            issues.append(
                Issue(
                    "ERROR",
                    "tscn",
                    "dangling-sub-ref",
                    rpath,
                    lineno,
                    f"SubResource('{sid}') has no matching [sub_resource] declaration",
                )
            )


def _unquote(tok: str) -> str:
    if len(tok) >= 2 and tok[0] == tok[-1] and tok[0] in ('"', "'"):
        return tok[1:-1]
    return tok


def _validate_op_value(
    rpath: str,
    lineno: int,
    op_val: str,
    known_ops: Set[str],
    known_ops_lower: Dict[str, str],
    issues: List[Issue],
) -> None:
    if op_val in known_ops:
        return
    canon = known_ops_lower.get(op_val.lower())
    if canon is not None:
        issues.append(
            Issue(
                "ERROR",
                "data",
                "effect-op-case-mismatch",
                rpath,
                lineno,
                f"Effect op '{op_val}' has wrong casing; canonical name in ARCHITECTURE.md §5 is '{canon}'",
            )
        )
    else:
        issues.append(
            Issue(
                "WARN",
                "data",
                "unregistered-effect-op",
                rpath,
                lineno,
                f"Effect instruction op '{op_val}' is not in ARCHITECTURE.md §5/§6 registered schema",
            )
        )


def _scan_effect_dicts_in_data(
    rpath: str,
    raw_text: str,
    known_ops: Set[str],
    known_ops_lower: Dict[str, str],
    issues: List[Issue],
) -> None:
    """Structural scanner tracking dict/array nesting in scripts/data/*.gd to validate
    canonical `"op"` instructions and catch legacy `"type"` misuse with zero false positives."""
    # Stack items:
    #   {"kind": "dict", "is_effect": bool, "line": int, "pending_key": Optional[str],
    #    "expect_val": bool, "has_op": bool, "op_val": Optional[str], "op_line": int,
    #    "has_type": bool, "type_val": Optional[str], "type_line": int, "key_count": int}
    #   {"kind": "array", "is_effect_array": bool}
    stack: List[Dict[str, object]] = []
    lineno = 1
    reported_type_lines: Set[Tuple[int, str]] = set()
    reported_op_lines: Set[Tuple[int, str]] = set()

    for m in GD_TOK_RE.finditer(raw_text):
        kind = m.lastgroup
        if kind == "nl":
            lineno += 1
            continue
        if kind == "tstr":
            lineno += m.group(0).count("\n")
            if stack and stack[-1]["kind"] == "dict" and stack[-1]["expect_val"]:
                stack[-1]["expect_val"] = False
                stack[-1]["pending_key"] = None
            continue
        if kind == "comment":
            continue

        tok = m.group(0)
        if kind == "punct":
            if tok == "{":
                parent_is_effect_arr = bool(
                    stack and stack[-1]["kind"] == "array" and stack[-1]["is_effect_array"]
                )
                if stack and stack[-1]["kind"] == "dict" and stack[-1]["expect_val"]:
                    stack[-1]["expect_val"] = False
                    stack[-1]["pending_key"] = None
                stack.append(
                    {
                        "kind": "dict",
                        "is_effect": parent_is_effect_arr,
                        "line": lineno,
                        "expect_key": True,
                        "pending_key": None,
                        "expect_val": False,
                        "has_op": False,
                        "op_val": None,
                        "op_line": lineno,
                        "has_type": False,
                        "type_val": None,
                        "type_line": lineno,
                        "key_count": 0,
                    }
                )
            elif tok == "}":
                if stack and stack[-1]["kind"] == "dict":
                    frame = stack.pop()
                    is_eff = bool(frame["is_effect"])
                    has_op = bool(frame["has_op"])
                    op_val = frame["op_val"]
                    op_line = int(frame["op_line"])  # type: ignore[arg-type]
                    has_type = bool(frame["has_type"])
                    type_val = frame["type_val"]
                    type_line = int(frame["type_line"])  # type: ignore[arg-type]
                    key_count = int(frame["key_count"])  # type: ignore[arg-type]

                    if has_op and isinstance(op_val, str):
                        marker = (op_line, op_val)
                        if marker not in reported_op_lines:
                            reported_op_lines.add(marker)
                            _validate_op_value(rpath, op_line, op_val, known_ops, known_ops_lower, issues)

                    if is_eff and key_count > 0 and not has_op:
                        if has_type and isinstance(type_val, str):
                            reported_type_lines.add((type_line, type_val))
                            issues.append(
                                Issue(
                                    "ERROR",
                                    "data",
                                    "legacy-effect-type-key",
                                    rpath,
                                    type_line,
                                    f"Effect dict uses legacy key '\"type\": \"{type_val}\"' instead of canonical '\"op\"' (see ARCHITECTURE.md §5)",
                                )
                            )
                        else:
                            issues.append(
                                Issue(
                                    "ERROR",
                                    "data",
                                    "missing-effect-op-key",
                                    rpath,
                                    int(frame["line"]),  # type: ignore[arg-type]
                                    "Effect dict inside effects array is missing required '\"op\"' key (see ARCHITECTURE.md §5)",
                                )
                            )
                    elif not is_eff and not has_op and has_type and isinstance(type_val, str):
                        # Outside a named effect array (e.g. helper builder), still catch `"type": "<known_op>"`
                        if type_val not in NON_EFFECT_TYPE_VALUES and (
                            type_val in known_ops or type_val.lower() in known_ops_lower
                        ):
                            marker_t = (type_line, type_val)
                            if marker_t not in reported_type_lines:
                                reported_type_lines.add(marker_t)
                                issues.append(
                                    Issue(
                                        "ERROR",
                                        "data",
                                        "legacy-effect-type-key",
                                        rpath,
                                        type_line,
                                        f"Dictionary uses '\"type\": \"{type_val}\"' matching an effect op; use canonical '\"op\"' (see ARCHITECTURE.md §5)",
                                    )
                                )
            elif tok == "[":
                is_eff_arr = False
                if stack and stack[-1]["kind"] == "dict" and stack[-1]["expect_val"]:
                    pkey = stack[-1]["pending_key"]
                    if isinstance(pkey, str) and pkey in EFFECT_ARRAY_KEYS:
                        is_eff_arr = True
                    stack[-1]["expect_val"] = False
                    stack[-1]["pending_key"] = None
                stack.append({"kind": "array", "is_effect_array": is_eff_arr})
            elif tok == "]":
                if stack and stack[-1]["kind"] == "array":
                    stack.pop()
            elif tok == ":":
                if stack and stack[-1]["kind"] == "dict" and stack[-1]["pending_key"] is not None:
                    stack[-1]["expect_key"] = False
                    stack[-1]["expect_val"] = True
                    stack[-1]["key_count"] = int(stack[-1]["key_count"]) + 1  # type: ignore[arg-type]
            elif tok == ",":
                if stack and stack[-1]["kind"] == "dict":
                    stack[-1]["expect_key"] = True
                    stack[-1]["pending_key"] = None
                    stack[-1]["expect_val"] = False
        elif kind == "str":
            val = _unquote(tok)
            if stack and stack[-1]["kind"] == "dict":
                top = stack[-1]
                if top["expect_val"]:
                    pkey = top["pending_key"]
                    if pkey == "op":
                        top["has_op"] = True
                        top["op_val"] = val
                        top["op_line"] = lineno
                    elif pkey == "type":
                        top["has_type"] = True
                        top["type_val"] = val
                        top["type_line"] = lineno
                    top["expect_val"] = False
                    top["pending_key"] = None
                elif top["expect_key"] and top["pending_key"] is None:
                    top["pending_key"] = val
        elif kind == "ident":
            if stack and stack[-1]["kind"] == "dict":
                top = stack[-1]
                if top["expect_val"]:
                    if top["pending_key"] == "op":
                        # Dynamic/constant op expression counts as having an `op` key.
                        top["has_op"] = True
                    top["expect_val"] = False
                    top["pending_key"] = None
                elif top["expect_key"] and top["pending_key"] is None:
                    top["pending_key"] = tok


def check_data_file(
    rpath: str,
    raw_text: str,
    raw_lines: Sequence[str],
    known_ops: Set[str],
    known_ops_lower: Dict[str, str],
    issues: List[Issue],
) -> None:
    seen_ids: Dict[str, int] = {}
    for lineno, line in enumerate(raw_lines, 1):
        code_no_comment = strip_inline_comment(line)
        if not code_no_comment.strip():
            continue

        # Chinese text field checks
        for m in CN_FIELD_ASSIGN_RE.finditer(code_no_comment):
            field = m.group(1) or m.group(2)
            value = m.group(4)
            if field in CN_FIELDS_REQUIRED and value.strip() == "":
                issues.append(
                    Issue(
                        "ERROR",
                        "data",
                        "empty-cn-field",
                        rpath,
                        lineno,
                        f"Required Chinese field '{field}' is empty",
                    )
                )
            elif value.strip():
                if TODO_MARKER_RE.search(value):
                    issues.append(
                        Issue(
                            "WARN",
                            "data",
                            "todo-in-cn-field",
                            rpath,
                            lineno,
                            f"Chinese field '{field}' contains placeholder marker: {value[:48]!r}",
                        )
                    )
                elif field in CN_FIELDS_REQUIRED and not CJK_RE.search(value):
                    if not (field == "description_cn" and re.fullmatch(r"[\s0-9!DBMmHXMISC{}]+", value)):
                        issues.append(
                            Issue(
                                "WARN",
                                "data",
                                "non-cjk-cn-field",
                                rpath,
                                lineno,
                                f"Chinese field '{field}' contains no CJK characters: {value[:48]!r}",
                            )
                        )
                if field in ("description_cn", "upgraded_description_cn"):
                    for btok in BANG_TOKEN_RE.findall(value):
                        if btok not in VALID_BANG_TOKENS:
                            issues.append(
                                Issue(
                                    "WARN",
                                    "data",
                                    "unknown-placeholder-token",
                                    rpath,
                                    lineno,
                                    f"Unknown placeholder token '{btok}' in '{field}' (expected one of {sorted(VALID_BANG_TOKENS)})",
                                )
                            )

        # Duplicate top-level entity ID check within same data file
        idm = DATA_ID_RE.match(code_no_comment)
        if idm:
            if "amount" not in code_no_comment and "target" not in code_no_comment and "op" not in code_no_comment:
                ident = idm.group(2)
                if ident in seen_ids:
                    issues.append(
                        Issue(
                            "WARN",
                            "data",
                            "duplicate-data-id",
                            rpath,
                            lineno,
                            f"Duplicate id '{ident}' in {rpath} (first seen at line {seen_ids[ident]})",
                        )
                    )
                else:
                    seen_ids[ident] = lineno

    _scan_effect_dicts_in_data(rpath, raw_text, known_ops, known_ops_lower, issues)


def run_checks(root: Path, enabled: Set[str]) -> Tuple[List[Issue], Dict[str, object]]:
    issues: List[Issue] = []
    project_file = root / "project.godot"
    autoloads, main_scene = parse_project_godot(project_file)

    gd_files = iter_project_files(root, (".gd",))
    tscn_files = iter_project_files(root, (".tscn", ".tres"))
    shader_files = iter_project_files(root, (".gdshader",))

    if "worldview" in enabled:
        # Project copy lives in scripts and in the playable web preview and its fixtures.
        scripts = [p for p in gd_files if p.is_relative_to(root / "scripts")]
        preview = iter_project_files(root / "preview", (".html", ".js", ".json"))
        assets = iter_project_files(root / "assets", (".json",))
        for source in scripts + tscn_files + preview + assets:
            for line_num, raw in enumerate(source.read_text(encoding="utf-8").splitlines(), 1):
                text = strip_inline_comment(raw) if source.suffix == ".gd" else raw
                if text.lstrip().startswith(("//", "/*", "*", "<!--")):
                    continue
                match = WORLDVIEW_TERMS_RE.search(text)
                if match is not None:
                    issues.append(Issue("ERROR", "worldview", "worldview-term",
                                        rel_path(root, source), line_num,
                                        f"玩家文案含 WORLDVIEW.md 禁用词：{match.group()}"))

    if "paths" in enabled:
        if not project_file.is_file():
            issues.append(
                Issue("ERROR", "paths", "missing-project-godot", "project.godot", 1, "project.godot not found")
            )
        for name, (res_p, lineno) in sorted(autoloads.items()):
            if not res_to_fs(root, res_p).is_file():
                issues.append(
                    Issue(
                        "ERROR",
                        "paths",
                        "missing-autoload",
                        "project.godot",
                        lineno,
                        f"Autoload '{name}' points to missing file: {res_p}",
                    )
                )
        if main_scene is not None:
            m_res, m_line = main_scene
            if not res_to_fs(root, m_res).is_file():
                issues.append(
                    Issue(
                        "WARN",
                        "paths",
                        "missing-main-scene",
                        "project.godot",
                        m_line,
                        f"run/main_scene points to missing scene: {m_res}",
                    )
                )

    class_names: Dict[str, List[Tuple[str, int]]] = defaultdict(list)
    preload_graph: Dict[str, List[Tuple[str, int]]] = {}
    known_ops, effect_sources = discover_registered_effect_ops(root)
    known_ops_lower: Dict[str, str] = {op.lower(): op for op in sorted(known_ops)}

    for gd in gd_files:
        rpath = rel_path(root, gd)
        raw_text = gd.read_text(encoding="utf-8", errors="replace")
        raw_lines = raw_text.splitlines()
        stripped, in_multiline = strip_gd_strings_and_comments(raw_lines)

        if "godot3" in enabled:
            check_godot3(rpath, stripped, issues)

        if "indent" in enabled:
            check_indent(rpath, raw_lines, stripped, in_multiline, issues)

        if "variant" in enabled:
            check_variant_infer(rpath, stripped, issues)

        if "classname" in enabled:
            for lineno, line in enumerate(stripped, 1):
                cm = CLASS_NAME_RE.match(line)
                if cm:
                    cname = cm.group(1)
                    class_names[cname].append((rpath, lineno))
                    if cname in autoloads:
                        issues.append(
                            Issue(
                                "ERROR",
                                "classname",
                                "autoload-classname-conflict",
                                rpath,
                                lineno,
                                f"class_name '{cname}' conflicts with Autoload singleton of the same name in project.godot",
                            )
                        )

        if "paths" in enabled:
            edges: List[Tuple[str, int]] = []
            for idx, raw in enumerate(raw_lines):
                if in_multiline[idx]:
                    continue
                lineno = idx + 1
                line_code = strip_inline_comment(raw)

                for pm in PRELOAD_LOAD_RE.finditer(line_code):
                    kind, _, res_p = pm.group(1), pm.group(2), pm.group(3)
                    target = res_to_fs(root, res_p)
                    if kind == "preload" and res_p.endswith(".gd"):
                        edges.append((res_p[len("res://") :], lineno))
                    if not target.exists():
                        if kind == "preload":
                            issues.append(
                                Issue(
                                    "ERROR",
                                    "paths",
                                    "missing-preload",
                                    rpath,
                                    lineno,
                                    f"preload() target does not exist: {res_p}",
                                )
                            )
                        else:
                            window_start = max(0, idx - 4)
                            window = "\n".join(raw_lines[window_start : idx + 1])
                            if not EXISTS_GUARD_RE.search(window):
                                issues.append(
                                    Issue(
                                        "ERROR",
                                        "paths",
                                        "missing-load",
                                        rpath,
                                        lineno,
                                        f"Unguarded load() target does not exist: {res_p}",
                                    )
                                )
            preload_graph[rpath] = edges

        if "data" in enabled and rpath.startswith("scripts/data/"):
            check_data_file(rpath, raw_text, raw_lines, known_ops, known_ops_lower, issues)

    if "classname" in enabled:
        for cname, locs in sorted(class_names.items()):
            if len(locs) > 1:
                first_file, first_line = locs[0]
                for dup_file, dup_line in locs[1:]:
                    issues.append(
                        Issue(
                            "ERROR",
                            "classname",
                            "duplicate-classname",
                            dup_file,
                            dup_line,
                            f"Duplicate class_name '{cname}' (already declared at {first_file}:{first_line})",
                        )
                    )

    if "paths" in enabled:
        check_preload_cycles(preload_graph, issues)

    if "tscn" in enabled:
        for tf in tscn_files:
            check_tscn_file(root, tf, issues)

    if "shaders" in enabled:
        st_re = re.compile(r"^\s*shader_type\s+(canvas_item|spatial|particles|sky|fog)\s*;", re.MULTILINE)
        for sf in shader_files:
            rpath = rel_path(root, sf)
            txt = sf.read_text(encoding="utf-8", errors="replace")
            if not st_re.search(txt):
                issues.append(
                    Issue(
                        "ERROR",
                        "shaders",
                        "missing-shader-type",
                        rpath,
                        1,
                        "Shader file is missing a valid 'shader_type <type>;' declaration",
                    )
                )

    issues.sort(key=lambda x: (0 if x.severity == "ERROR" else 1, x.file, x.line, x.rule))
    stats: Dict[str, object] = {
        "project": str(root),
        "gd_files": len(gd_files),
        "tscn_tres_files": len(tscn_files),
        "shader_files": len(shader_files),
        "autoloads": len(autoloads),
        "class_names": len(class_names),
        "known_effect_ops": len(known_ops),
        "effect_schema_sources": effect_sources,
        "errors": sum(1 for i in issues if i.severity == "ERROR"),
        "warnings": sum(1 for i in issues if i.severity == "WARN"),
    }
    return issues, stats


def main(argv: Optional[Sequence[str]] = None) -> int:
    default_root = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(description="Godot 4.7 GDScript 2.0 static checker for sljt")
    parser.add_argument("--project", type=Path, default=default_root, help="Path to Godot project root")
    parser.add_argument("--strict", action="store_true", help="Exit non-zero if any warnings are found")
    parser.add_argument("--json", action="store_true", dest="as_json", help="Emit JSON output")
    parser.add_argument(
        "--only",
        type=str,
        default=",".join(ALL_CATEGORIES),
        help=f"Comma-separated check categories ({','.join(ALL_CATEGORIES)})",
    )
    args = parser.parse_args(argv)

    requested = {c.strip() for c in args.only.split(",") if c.strip()}
    unknown = requested - set(ALL_CATEGORIES)
    if unknown:
        print(f"Unknown categories: {', '.join(sorted(unknown))}", file=sys.stderr)
        return 2

    root = args.project.resolve()
    issues, stats = run_checks(root, requested)

    if args.as_json:
        print(json.dumps({"stats": stats, "issues": [asdict(i) for i in issues]}, ensure_ascii=False, indent=2))
    else:
        for issue in issues:
            print(f"{issue.file}:{issue.line}: [{issue.severity}] [{issue.rule}] {issue.message}")
        print(
            f"\n[static_check] scanned {stats['gd_files']} .gd, "
            f"{stats['tscn_tres_files']} .tscn/.tres, {stats['shader_files']} .gdshader "
            f"| autoloads={stats['autoloads']} class_names={stats['class_names']} "
            f"| effect_ops={stats['known_effect_ops']} ({'+'.join(stats['effect_schema_sources'])}) "
            f"| errors={stats['errors']} warnings={stats['warnings']}"
        )

    err_count = int(stats["errors"])  # type: ignore[arg-type]
    warn_count = int(stats["warnings"])  # type: ignore[arg-type]
    if err_count > 0:
        return 1
    if args.strict and warn_count > 0:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
