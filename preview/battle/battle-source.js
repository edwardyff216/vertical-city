/* The preview consumes snapshots and ordered presentation cues. A Godot bridge can
   provide the same open / submit / inspectPile / resync port used by the local tape. */
(() => {
  "use strict";

  const catalog = {
    aimed_shot:      { name: "单发点射", type: "攻击", cost: 1, art: "shot", rules: "造成 6 点伤害。", target: "enemy" },
    aimed_shot_plus: { name: "单发点射 +", type: "攻击", cost: 1, art: "shot", rules: "造成 8 点伤害。", target: "enemy", upgraded: true },
    barrier:         { name: "隔板防御", type: "技能", cost: 1, art: "shield", rules: "获得 5 点格挡。", target: "self" },
    reload:          { name: "快速装填", type: "技能", cost: 0, art: "reload", rules: "从抽牌堆抽取 1 张牌。", target: "self" },
    pulse:           { name: "脉冲弹", type: "攻击", cost: 2, art: "pulse", rules: "造成 10 点伤害。", target: "enemy" }
  };

  // The three decks share the recorded outcomes. Each card keeps its own
  // definition ID all the way from a pile inspection to a CardPlayed cue.
  const loadouts = { s_01: {}, m_21: {}, s_07: {} };
  const variants = [
    ["m_21", "aimed_shot", "command_drone", "无人机激光", "drone"],
    ["m_21", "aimed_shot_plus", "command_drone_plus", "无人机激光 +", "drone"],
    ["m_21", "pulse", "overdrive_beam", "过载光束", "beam"],
    ["m_21", "barrier", "drone_screen", "护盾指令", "screen"],
    ["m_21", "reload", "relay_sync", "同步回路", "relay"],
    ["s_07", "aimed_shot", "lunge_cut", "突进斩击", "blade"],
    ["s_07", "aimed_shot_plus", "lunge_cut_plus", "突进斩击 +", "blade"],
    ["s_07", "pulse", "heavy_cleave", "重劈", "cleave"],
    ["s_07", "barrier", "blade_parry", "刀背格挡", "parry"],
    ["s_07", "reload", "reset_step", "换步", "step"]
  ];
  for (const [hero, base, id, name, art] of variants) {
    loadouts[hero][base] = id;
    catalog[id] = { ...catalog[base], name, art };
  }
  const flavor = {
    aimed_shot: "连发模式是白银时代留下的奢侈品。在这里，每一颗铜壳都比你值钱。",
    barrier: "一块从三号电梯井拆下来的防爆钢板，上面还留着某位外包工用粉笔算到一半的工时。",
    reload: "你拇指底下那圈黄铜已经磨白。按领用簿上的日期，这只弹匣明天才会出厂。",
    pulse: "脉冲过去，你看见管壁的漆浮起一串小泡。下面那层红漆还认得出“工人食堂”四个字。",
    command_drone: "你在墙上找到它留下的红点。旁边搁着一摞没交齐的工牌，盘库员用同一色铅笔在空位上点过。",
    overdrive_beam: "你关掉光束，暗斑还留在视野中央。检修表把这段时间算作灯具余辉。",
    drone_screen: "你站进巡检机投下的方框。它认得你胸前的资产条码，朝那一侧多偏了半寸。",
    relay_sync: "你把两声答复听成一声的瞬间，继电器吸合了。隔壁班还在等同一条开工铃。",
    lunge_cut: "你跨过地面那条白线。刀尖已经进了里间，门岗的计时钟才开始走。",
    heavy_cleave: "你握柄的地方有两道深窝。上一双手比你的小，小指只够到封蜡。",
    blade_parry: "你用指腹摸过刀背，缺口里卡着半枚铜扣。扣眼里的线是制服才配发的深蓝。",
    reset_step: "你收回左脚，鞋钉刚好落进别人留下的坑里。原地等班的人比过路的多。"
  };
  for (const [id, card] of Object.entries(catalog)) {
    card.flavor = flavor[id.replace(/_plus$/, "")];
  }

  // Embedded copy for offline file:// previews. HTTP previews load the asset catalog.
  const presentations = {
    aimed_shot:      { casterPose: "attack_light", motionType: "recoil", vfxId: "bullet_tracer" },
    aimed_shot_plus: { casterPose: "attack_light", motionType: "recoil", vfxId: "bullet_tracer" },
    barrier:         { casterPose: "skill", motionType: "none", vfxId: "shield_hex" },
    reload:          { casterPose: "skill", motionType: "none", vfxId: "reload_slide" },
    pulse:           { casterPose: "attack_heavy", motionType: "recoil", vfxId: "pulse_band" },
    command_drone:   { casterPose: "attack_light", motionType: "none", vfxId: "drone_laser" },
    command_drone_plus: { casterPose: "attack_light", motionType: "none", vfxId: "drone_laser" },
    overdrive_beam:  { casterPose: "attack_heavy", motionType: "none", vfxId: "drone_laser_heavy" },
    drone_screen:    { casterPose: "skill", motionType: "none", vfxId: "drone_guard" },
    relay_sync:      { casterPose: "skill", motionType: "none", vfxId: "drone_sync" },
    lunge_cut:       { casterPose: "attack_light", motionType: "lunge", vfxId: "slash_arc" },
    lunge_cut_plus:  { casterPose: "attack_light", motionType: "lunge", vfxId: "slash_arc" },
    heavy_cleave:    { casterPose: "attack_heavy", motionType: "lunge", vfxId: "heavy_cleave" },
    blade_parry:     { casterPose: "skill", motionType: "none", vfxId: "blade_guard" },
    reset_step:      { casterPose: "skill", motionType: "none", vfxId: "blade_ready" }
  };

  let battleSerial = 0;
  class MockSource {
    constructor(tape, heroId = "s_01") {
      this.tape = tape;
      this.heroId = Object.hasOwn(loadouts, heroId) ? heroId : "s_01";
      this.frame = tape.frames[tape.start];
      this.revision = 0;
      this.battleId = "f01-" + Date.now().toString(36) + "-" + (++battleSerial);
      this.observers = new Set();
    }
    definition(uid) {
      const base = this.tape.instances[uid];
      return loadouts[this.heroId][base] || base;
    }
    cards(ids) {
      return Array.from(ids, cardUid => {
        const defId = this.definition(cardUid);
        return { cardUid, defId, ...catalog[defId] };
      });
    }
    resync() {
      const f = this.frame;
      return {
        battleId: this.battleId, revision: this.revision, turn: f.turn, phase: f.phase,
        floorId: "F01", credits: 99, energy: f.energy, maxEnergy: 3,
        player: { id: "P1", unitAssetId: "characters." + this.heroId, hp: f.hp, maxHp: 48, block: f.block },
        enemy: { id: "E1", hp: f.foeHp, maxHp: 18, block: f.foeBlock, intent: 5 },
        hand: this.cards(f.hand), drawCount: f.draw.length, discardCount: f.discard.length,
        legalCards: Object.keys(f.go).filter(key => key !== "end"), canEnd: !!f.go.end
      };
    }
    open(observer) {
      this.observers.add(observer);
      return { initialState: this.resync(), unsubscribe: () => this.observers.delete(observer) };
    }
    forHero(heroId) { return new MockSource(this.tape, heroId); }
    restart() { return this.forHero(this.heroId); }
    inspectPile(kind, revision) {
      if (revision !== this.revision) return [];
      const ids = kind === "deck" ? Object.keys(this.tape.instances).join("") : this.frame[kind] || "";
      return this.cards(ids).sort((a, b) => a.name.localeCompare(b.name, "zh-CN"));
    }
    submit(command) {
      const stale = command.battleId !== this.battleId || command.expectedRevision !== this.revision;
      if (stale) return { accepted: false, reason: "局面已更新，请重新选择。" };
      const cardUid = command.args?.cardUid;
      if (command.kind !== "EndTurn" && (command.kind !== "PlayCard" || typeof cardUid !== "string" || cardUid.length!==1 || !this.frame.hand.includes(cardUid))) {
        return { accepted: false, reason: "此操作不属于当前手牌。" };
      }
      const key = command.kind === "EndTurn" ? "end" : cardUid;
      const defId = this.definition(key);
      if (!this.frame.go[key] || (command.kind !== "EndTurn" && command.kind !== "PlayCard")) {
        return { accepted: false, reason: "当前无法执行这项操作。" };
      }
      if (key !== "end" && catalog[defId].target === "enemy" && command.args.targetId !== "E1") {
        return { accepted: false, reason: "请指定巡检机为目标。" };
      }
      if (key !== "end" && catalog[defId].target === "self" && command.args.targetId && command.args.targetId !== "P1") {
        return { accepted: false, reason: "此牌只能对自己使用。" };
      }
      const before = this.resync();
      this.frame = this.tape.frames[this.frame.go[key]];
      this.revision++;
      const after = this.resync();
      const cues = [];
      if (key === "end") {
        cues.push({ kind: "EnemyAttack", actorId: "E1", targetId: "P1" });
        cues.push({ kind: "Damage", targetId: "P1", hpLoss: before.player.hp - after.player.hp,
          blocked: Math.min(before.enemy.intent, before.player.block) });
      } else {
        const targetId = catalog[defId].target === "enemy" ? "E1" : "P1";
        cues.push({ kind: "CardPlayed", actorId: "P1", targetId, cardUid: key, defId });
        if (targetId === "E1") cues.push({ kind: "Damage", targetId,
          hpLoss: before.enemy.hp - after.enemy.hp, blocked: before.enemy.block - after.enemy.block });
        if (after.player.block > before.player.block) cues.push({ kind: "Block", targetId,
          amount: after.player.block - before.player.block });
        if (after.drawCount < before.drawCount) cues.push({ kind: "Draw", targetId, amount: before.drawCount - after.drawCount });
      }
      cues.forEach((cue, i) => { cue.eventId = this.battleId + "/" + this.revision + "/" + i; });
      const batch = { battleId: this.battleId, fromRevision: before.revision,
        stateAfter: after, cues, causedByRequestId: command.requestId };
      this.observers.forEach(observer => observer(batch));
      return { accepted: true, appliedRevision: this.revision, requestId: command.requestId };
    }
  }

  // Deterministic local encounter for exercising target selection and ordered cues.
  class FormationMock extends MockSource {
    constructor(tape, heroId, count) {
      super(tape, heroId);
      this.count = count;
      this.frame = { ...this.frame };
      this.enemies = [
        { name: "前卫 01", hp: 10, block: 2, intent: 4 },
        { name: "侧卫 02", hp: 8, block: 0, intent: 3 },
        { name: "后卫 03", hp: 6, block: 0, intent: 2 }
      ].slice(0, count).map((unit, i) => ({ ...unit, maxHp: unit.hp, id: "E" + (i + 1) }));
    }
    forHero(id) { return new FormationMock(this.tape, id, this.count); }
    resync() {
      const state = super.resync();
      const enemies = this.enemies.map(unit => ({ ...unit }));
      return { ...state, enemies, enemy: enemies[0], canEnd: state.phase === "player",
        legalCards: state.hand.filter(card => state.phase === "player" && card.cost <= state.energy).map(card => card.cardUid) };
    }
    draw(amount) {
      const f = this.frame;
      for (let i = 0; i < amount; i++) {
        if (!f.draw.length) { f.draw = f.discard; f.discard = ""; }
        if (!f.draw.length) return i;
        f.hand += f.draw[0];
        f.draw = f.draw.slice(1);
      }
      return amount;
    }
    submit(command) {
      const state = this.resync(), f = this.frame, cues = [];
      const reject = () => ({ accepted: false, reason: "当前无法执行这项操作。" });
      if (command.battleId !== this.battleId || command.expectedRevision !== this.revision || !state.canEnd) return reject();
      if (command.kind === "PlayCard") {
        const card = state.hand.find(entry => entry.cardUid === command.args?.cardUid);
        if (!card || !state.legalCards.includes(card.cardUid)) return reject();
        const targetId = command.args.targetId;
        const enemy = this.enemies.find(unit => unit.id === targetId && unit.hp > 0);
        if (card.target === "enemy" ? !enemy : targetId !== "P1") return reject();
        cues.push({ kind: "CardPlayed", actorId: "P1", targetId, defId: card.defId, cardUid: card.cardUid });
        f.hand = f.hand.replace(card.cardUid, "");
        f.energy -= card.cost;
        if (enemy) {
          const strength = { aimed_shot: 6, aimed_shot_plus: 8, pulse: 10 }[this.tape.instances[card.cardUid]];
          const blocked = Math.min(enemy.block, strength), hpLoss = Math.min(enemy.hp, strength - blocked);
          enemy.block -= blocked;
          enemy.hp -= hpLoss;
          cues.push({ kind: "Damage", targetId, blocked, hpLoss });
        } else if (this.tape.instances[card.cardUid] === "barrier") {
          f.block += 5;
          cues.push({ kind: "Block", targetId, amount: 5 });
        } else cues.push({ kind: "Draw", targetId, amount: this.draw(1) });
        f.discard += card.cardUid;
        if (this.enemies.every(unit => !unit.hp)) f.phase = "won";
      } else if (command.kind === "EndTurn") {
        for (const unit of this.enemies.filter(unit => unit.hp > 0)) {
          const blocked = Math.min(f.block, unit.intent), hpLoss = Math.min(f.hp, unit.intent - blocked);
          f.block -= blocked;
          f.hp -= hpLoss;
          cues.push({ kind: "EnemyAttack", actorId: unit.id, targetId: "P1" },
            { kind: "Damage", targetId: "P1", blocked, hpLoss });
          if (!f.hp) { f.phase = "lost"; break; }
        }
        if (f.hp) {
          f.turn++;
          f.block = 0;
          f.energy = 3;
          f.discard += f.hand;
          f.hand = "";
          this.draw(4);
        }
      } else return reject();
      this.revision++;
      cues.forEach((cue, i) => { cue.eventId = this.battleId + "/" + this.revision + "/" + i; });
      const batch = { battleId: this.battleId, fromRevision: state.revision, stateAfter: this.resync(),
        cues, causedByRequestId: command.requestId };
      this.observers.forEach(observer => observer(batch));
      return { accepted: true, appliedRevision: this.revision, requestId: command.requestId };
    }
  }

  window.BattlePreviewData = { catalog, presentations,
    createMock: heroId => new MockSource(window.PUMP_STATION_FIXTURE, heroId),
    createFormation: (heroId, count) => new FormationMock(window.PUMP_STATION_FIXTURE, heroId, count)
  };
})();
