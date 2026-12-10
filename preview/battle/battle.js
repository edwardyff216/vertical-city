(() => {
  "use strict";
  const $ = id => document.getElementById(id);
  const data = window.BattlePreviewData;
  const roster = window.BattleHeroRoster;
  const effects = new window.BattleEffects();
  let casts = { ...data.presentations };
  if (/^https?:$/.test(location.protocol)) {
    fetch("../../assets/cards/presentations.json")
      .then(r => r.ok ? r.json() : null).then(table => { if (table?.cards) casts = table.cards; })
      .catch(() => {});
  }
  let source, unsubscribe, latest, shown, armed = null, busy = false, request = 0;
  let returnFocus = null, handKey = "", hoveredSlot = null;
  let ended = false;
  const pad = number => String(number).padStart(2, "0");
  const set = (id, text) => { const el = $(id); if (el) el.textContent = text; };
  const message = text => set("status-line", text);
  const illustrations = {
    shot: "s_01", shield: "s_01", reload: "s_01", pulse: "s_01",
    drone: "m_21", screen: "m_21", relay: "m_21", beam: "m_21",
    blade: "s_07", parry: "s_07", step: "s_07", cleave: "s_07"
  };

  function cardSlot(card, index) {
    const button = $("card-template").content.firstElementChild.cloneNode(true);
    button.dataset.uid = card.cardUid;
    button.dataset.def = card.defId;
    button.querySelector("[data-card-name]").textContent = card.name;
    button.querySelector("[data-card-cost]").textContent = card.cost;
    button.querySelector("[data-card-kind]").textContent = card.type;
    button.querySelector("[data-card-description]").textContent = card.rules;
    if (card.flavor) {
      button.title = card.rules + "\n\n" + card.flavor;
      button.setAttribute("aria-description", card.flavor);
    }
    const illustration = illustrations[card.art];
    if (illustration) {
      const panel = document.createElement("img");
      panel.className = "card-art";
      panel.alt = "";
      panel.draggable = false;
      panel.src = "card-thumbnails/" + illustration + "-" + card.art + ".webp";
      button.querySelector(".card-art").replaceWith(panel);
    } else {
      button.querySelector("[data-card-art]").setAttribute("href", "#art-"+card.art);
    }
    const key = button.querySelector("[data-card-code]");
    if (key) key.textContent = pad(index+1);
    button.classList.toggle("upgraded", !!card.upgraded);
    button.setAttribute("aria-label", card.name+"，"+card.cost+" 能量。"+card.rules);
    button.draggable = true;
    const slot = document.createElement("div");
    slot.className = "hand-slot";
    slot.append(button);
    return slot;
  }
  function arrangeHand() {
    const hand = $("hand");
    const selected = hand.querySelector('.card[aria-pressed="true"]');
    const focused = hand.querySelector('.card:focus-visible:not([aria-disabled="true"])');
    const active = hoveredSlot?.isConnected && hoveredSlot.firstElementChild.getAttribute("aria-disabled") !== "true"
      ? hoveredSlot
      : (selected || focused)?.parentElement;
    for (const slot of hand.children) slot.classList.toggle("raised", slot === active);
  }
  const enemySlots = [];
  const spriteBase = $("enemy-slot"), hudBase = document.querySelector(".enemy-hud");
  function duplicateSlot(base, index) {
    const copy = base.cloneNode(true);
    copy.removeAttribute("id");
    copy.querySelectorAll("[id]").forEach(node => node.removeAttribute("id"));
    copy.dataset.enemySlot = index + 1;
    base.parentElement.insertBefore(copy, base.parentElement.querySelector("#effects, #status-line"));
    return copy;
  }
  function renderEnemies(state) {
    const enemies = state.enemies || [state.enemy];
    $("battle").dataset.enemyCount = enemies.length;
    spriteBase.hidden = !enemies.length;
    hudBase.hidden = !enemies.length;
    while (enemySlots.length > enemies.length) {
      const {sprite, hud} = enemySlots.pop();
      if (sprite !== spriteBase) { sprite.remove(); hud.remove(); }
    }
    enemies.forEach((unit, i) => {
      if (!enemySlots[i]) {
        const sprite = i ? duplicateSlot(spriteBase, i) : spriteBase;
        const hud = i ? duplicateSlot(hudBase, i) : hudBase;
        enemySlots.push({ sprite, hud, button: hud.querySelector(".target-enemy") });
      }
      const slot = enemySlots[i], {sprite, hud, button} = slot;
      const name = unit.name || "泵站巡检机";
      slot.id = unit.id;
      sprite.dataset.rank = unit.rank || "normal";
      sprite.classList.toggle("is-down", unit.hp <= 0 && !sprite.classList.contains("is-hit"));
      hud.hidden = unit.hp <= 0;
      button.dataset.target = unit.id;
      button.setAttribute("aria-label", "指定目标：" + name);
      hud.querySelector(".vitals-line span").textContent = name;
      hud.querySelector(".vitals-line b").textContent = unit.hp + "/" + unit.maxHp;
      hud.querySelector(".meter-track i").style.width = 100 * unit.hp / unit.maxHp + "%";
      hud.querySelector(".intent span").textContent = unit.intent;
      const block = hud.querySelector(".block-value");
      block.hidden = !unit.block;
      block.textContent = "格挡 " + unit.block;
    });
    effects.bindEnemies(enemySlots);
  }
  function inputs() {
    const playable = !busy && latest.phase==="player";
    $("end-turn").disabled = !playable || !latest.canEnd;
    for (const {button, hud} of enemySlots) button.disabled = !playable || !armed || hud.hidden;
    $("hud").classList.toggle("targeting", !!armed && playable);
    for (const button of $("hand").querySelectorAll("[data-uid]")) {
      const uid = button.dataset.uid;
      button.setAttribute("aria-disabled",String(!playable || !latest.legalCards.includes(uid)));
      button.setAttribute("aria-pressed",String(uid===armed));
      button.classList.toggle("selected",uid===armed);
      button.disabled = latest.phase === "preview";
      button.draggable = playable && latest.legalCards.includes(uid);
    }
    arrangeHand();
  }
  function render(state) {
    shown = state;
    const p = state.player;
    set("top-hp", p.hp+"/"+p.maxHp);
    set("top-credits",String(state.credits).padStart(3,"0"));
    set("player-hp", p.hp+"/"+p.maxHp);
    $("player-meter").style.width = 100*p.hp/p.maxHp+"%";
    $("player-block").hidden = !p.block;
    set("player-block", "格挡 " + p.block);
    renderEnemies(state);
    set("energy-current",pad(state.energy));
    set("energy-max",pad(state.maxEnergy));
    const cells = Array.from({length:state.maxEnergy},(_,i) => {
      const cell=document.createElement("i"); cell.classList.toggle("filled",i<state.energy); return cell;
    });
    $("energy-cells").replaceChildren(...cells);
    set("draw-count",pad(state.drawCount)); set("discard-count",pad(state.discardCount));
    set("turn-readout",state.previewLabel || "回合 "+pad(state.turn));
    const key = state.battleId+"/"+state.revision;
    if (key!==handKey) {
      const focused = document.activeElement?.closest("#hand [data-uid]")?.dataset.uid;
      hoveredSlot = null;
      $("hand").replaceChildren(...state.hand.map(cardSlot));
      handKey=key;
      if (focused) {
        const cards=Array.from($("hand").querySelectorAll("[data-uid]"));
        (cards.find(btn=>btn.dataset.uid===focused) || cards[0])?.focus({preventScroll:true});
      }
    }
    inputs();
  }
  function mount(nextSource) {
    unsubscribe?.();
    enemySlots.forEach(slot => slot.hud.classList.remove("acting"));
    effects.clear();
    armed=null; busy=false; ended=false; handKey="";
    if ($("dialog").open) $("dialog").close();
    source=nextSource;
    const connection=source.open(receive);
    unsubscribe=connection.unsubscribe;
    latest=connection.initialState;
    const hero = roster.get(latest.player.unitAssetId?.replace(/^characters\./, ""));
    const stage = $("battle");
    stage.dataset.hero = hero.id;
    stage.style.setProperty("--unit-primary", hero.tokens.primary);
    stage.style.setProperty("--unit-secondary", hero.tokens.secondary);
    stage.style.setProperty("--hero-ink-height", hero.inkHeight);
    $("hero-select").value = hero.id;
    $("hero-select").disabled = typeof source.forHero !== "function";
    set("hero-code", hero.code);
    set("player-name", hero.code);
    effects.setHero(hero);
    stage.inert = false;
    render(latest); message("");
  }
  $("hero-select").addEventListener("change", event => {
    if (typeof source?.forHero !== "function") return;
    const id = event.target.value;
    mount(source.forHero(id));
    const url = new URL(location.href);
    url.searchParams.set("hero", id);
    // Some browsers restrict history changes for local files. Switching still works offline.
    try { history.replaceState(null, "", url); } catch { /* file origin */ }
    const back = document.querySelector(".formation-return");
    if (back) { url.searchParams.delete("formation"); back.href = url.href; }
  });
  function receive(batch) {
    if (batch.battleId!==latest.battleId || batch.stateAfter.revision<=latest.revision) return;
    if (batch.fromRevision!==latest.revision || busy) {
      enemySlots.forEach(slot => slot.hud.classList.remove("acting"));
      effects.clear(); armed=null; busy=false;
      latest=source.resync(); render(latest); finish(); return;
    }
    latest=batch.stateAfter; armed=null; busy=true; inputs();
    const beats = [];
    for (const cue of batch.cues) {
      if (cue.kind === "CardPlayed" || cue.kind === "EnemyAttack") beats.push([]);
      beats.at(-1)?.push(cue);
    }
    function playBeat(index) {
      if (index === beats.length) {
        busy=false; render(latest); message(""); finish(); return;
      }
      const cues = beats[index], action = cues[0];
      const slot = enemySlots.find(slot => slot.id === action.actorId);
      slot?.hud.classList.add("acting");
      message(action.kind === "EnemyAttack" ? (slot?.hud.querySelector(".vitals-line span").textContent || "敌方") + " · 攻击" : data.catalog[action.defId]?.name || "");
      effects.play({ cues }, casts[action.defId] || { casterPose:"skill", motionType:"none", vfxId:"" }, () => {
        if (index === beats.length - 1) { render(latest); return; }
        const damage = cues.find(cue => cue.kind === "Damage" && cue.targetId === shown.player.id);
        if (damage) render({ ...shown, player: { ...shown.player, hp: shown.player.hp - damage.hpLoss, block: shown.player.block - damage.blocked } });
      }, () => {
        slot?.hud.classList.remove("acting");
        playBeat(index + 1);
      });
    }
    playBeat(0);
  }
  function finish() {
    if (ended || latest.phase==="player") return;
    ended=true; panel("result");
  }
  function send(kind,args={}) {
    if (busy || latest.phase!=="player") return;
    const response=source.submit({battleId:latest.battleId,expectedRevision:latest.revision,
      requestId:"ui-"+(++request),kind,args});
    if (!response.accepted) { armed=null; inputs(); message(response.reason); }
  }
  function choose(uid) {
    if (busy || latest.phase!=="player") return;
    const card=latest.hand.find(c=>c.cardUid===uid);
    if (!card) return;
    if (!latest.legalCards.includes(uid)) { message("能量不足"); return; }
    if (card.target==="self") { send("PlayCard",{cardUid:uid,targetId:"P1"}); return; }
    armed=armed===uid?null:uid;
    message(armed?card.name+"　·　请选择敌方目标":""); inputs();
  }
  const resolveTarget = targetId => { if (armed && targetId) send("PlayCard", {cardUid:armed, targetId}); };
  const hand = $("hand");
  hand.addEventListener("pointermove", event => {
    if (event.pointerType === "touch") return;
    const slot = event.target.closest(".hand-slot");
    if (slot !== hoveredSlot) { hoveredSlot = slot; arrangeHand(); }
  });
  hand.addEventListener("pointerleave", () => { hoveredSlot = null; arrangeHand(); });
  hand.addEventListener("focusin", arrangeHand);
  hand.addEventListener("focusout", () => queueMicrotask(arrangeHand));
  $("hand").addEventListener("click",event=>{
    const button = event.target.closest(".hand-slot")?.firstElementChild;
    if (button) choose(button.dataset.uid);
  });
  $("hand").addEventListener("dragstart",event=>{
    const button=event.target.closest("[data-uid]");
    const card=latest.hand.find(c=>c.cardUid===button?.dataset.uid);
    if (!card || busy || card.target!=="enemy" || !latest.legalCards.includes(card.cardUid)) {
      event.preventDefault(); return;
    }
    armed=card.cardUid; inputs(); message(card.name+"　·　请选择敌方目标");
    event.dataTransfer.setData("text/plain",card.cardUid); event.dataTransfer.effectAllowed="move";
  });
  const targetButton = event => event.target.closest(".target-enemy:not(:disabled)");
  $("hud").addEventListener("dragover", event => { if (targetButton(event)) event.preventDefault(); });
  $("hud").addEventListener("drop", event => {
    const target = targetButton(event);
    if (target) { event.preventDefault(); resolveTarget(target.dataset.target); }
  });
  $("hud").addEventListener("click", event => resolveTarget(targetButton(event)?.dataset.target));
  $("hand").addEventListener("dragend",()=>{if (armed) {armed=null;inputs();message("");}});
  $("end-turn").addEventListener("click",()=>send("EndTurn"));

  function el(tag,content,className) {
    const node=document.createElement(tag);
    if (content!==undefined) node.textContent=content;
    if (className) node.className=className;
    return node;
  }
  function panel(which) {
    const dialog=$("dialog"), body=$("dialog-body");
    const titles={map:"塔体剖面",deck:"牌组",draw:"抽牌堆",discard:"弃牌堆",settings:"战斗设置",result:""};
    if (!(which in titles)) return;
    if (!dialog.open) returnFocus=document.activeElement;
    body.replaceChildren();
    let title=titles[which];
    if (which==="settings") {
      for (const [key,caption] of [["shake","受击位移反馈"],["flash","强击双帧反色"]]) {
        const label=el("label",undefined,"setting-row");
        const box=el("input"); box.type="checkbox"; box.checked=effects.settings[key];
        box.addEventListener("change",()=>{effects.settings[key]=box.checked;});
        label.append(el("span",caption),box); body.append(label);
      }
      const hint=el("p","1–5 选择手牌　 ← → 切换目标　 Enter 确认目标　 Esc 取消　 E 结束回合","dialog-hint");
      body.append(hint);
    } else if (which==="map") {
      const map=el("ol",undefined,"floor-list");
      for (const label of ["F01 → F04　底层上行 · 柴油、蒸汽、赛博、特斯拉","F05 → F07　中层上行 · NASA / 磁带、原子、装饰艺术","F08 → F12　高层上行 · 钟表 / 发条、生物、纳米、太阳、宗教"]) map.append(el("li",label));
      map.firstChild.className="current-floor"; body.append(map,el("p","当前位置　F01 柴油泵站。安全供油时数仍在增长。共工的停工通知贴在表下，旁边是检修班六个月的空工资栏。","dialog-hint"));
    } else if (which==="result") {
      title=latest.phase==="won"?"战斗胜利":latest.phase==="lost"?"战斗失败":"回放结束";
      body.append(el("p",latest.phase==="won"?"泵站巡检机已停机。":latest.phase==="lost"?"合成体已停止行动。":"两回合的泵站战斗预览已完成。"));
    } else {
      const cards=source.inspectPile(which,latest.revision);
      const counts=new Map();
      for (const card of cards) {
        const entry=counts.get(card.name);
        if (entry) entry.count++;
        else counts.set(card.name,{card,count:1});
      }
      const list=el("ul",undefined,"pile-list");
      for (const {card,count} of counts.values()) {
        const row=el("li"); row.append(el("span",card.name),el("b","× "+count)); list.append(row);
        if (card.flavor) row.title=card.rules+"\n\n"+card.flavor;
      }
      body.append(cards.length?list:el("p","此牌堆为空。"));
    }
    if ((which==="settings" || which==="result") && typeof source.restart==="function") {
      const replay=el("button","重新开始演示","dialog-action"); replay.type="button";
      replay.addEventListener("click",()=>mount(source.restart())); body.append(replay);
    }
    set("dialog-title",title);
    if (!dialog.open) dialog.showModal();
  }
  for (const btn of document.querySelectorAll("[data-panel]")) {
    btn.addEventListener("click",()=>panel(btn.dataset.panel));
  }
  $("dialog-close").addEventListener("click",()=>$("dialog").close());
  $("dialog").addEventListener("click",e=>{if(e.target===$("dialog")) {
    const box=$("dialog").getBoundingClientRect();
    if(e.clientX<box.left||e.clientX>box.right||e.clientY<box.top||e.clientY>box.bottom) $("dialog").close();
  }});
  $("dialog").addEventListener("close",()=>{if (returnFocus?.isConnected) returnFocus.focus({preventScroll:true});});
  document.addEventListener("keydown",event=>{
    if (!source || $("dialog").open || event.altKey || event.metaKey || event.ctrlKey || event.repeat) return;
    if (event.target.closest("select") && !/^[1-9eE]$/.test(event.key)) return;
    if (hoveredSlot) { hoveredSlot = null; arrangeHand(); }
    if (event.key==="Escape") { armed=null; inputs(); message(""); return; }
    if (/^[1-9]$/.test(event.key)) {
      const card=shown.hand[Number(event.key)-1];
      if(card) {
        event.preventDefault();
        Array.from($("hand").querySelectorAll("[data-uid]")).find(button=>button.dataset.uid===card.cardUid)?.focus({preventScroll:true});
        choose(card.cardUid);
      }
      return;
    }
    const confirmHere = !document.activeElement?.closest("button") ||
      document.activeElement?.matches(".target-enemy") || document.activeElement?.dataset.uid===armed;
    if (armed) {
      const targets = enemySlots.map(slot => slot.button).filter(button => !button.disabled);
      if (targets.length && ["ArrowLeft","ArrowRight"].includes(event.key)) {
        event.preventDefault();
        const i = targets.indexOf(document.activeElement);
        const step = event.key === "ArrowRight" ? 1 : -1;
        const origin = i < 0 && step < 0 ? 0 : i;
        const next = (origin + step + targets.length) % targets.length;
        targets[next].focus();
        return;
      }
      if (event.key==="Enter" && confirmHere) {
        event.preventDefault();
        resolveTarget(document.activeElement.dataset.target || targets[0]?.dataset.target);
        return;
      }
    }
    if (event.key.toLowerCase()==="e") { event.preventDefault(); send("EndTurn"); return; }
    if (["ArrowLeft","ArrowRight"].includes(event.key)) {
      const cards=Array.from($("hand").querySelectorAll("[data-uid]"));
      if (!cards.length) return;
      const index=cards.indexOf(document.activeElement),step=event.key==="ArrowLeft"?-1:1;
      cards[(index+step+cards.length)%cards.length].focus(); event.preventDefault();
    }
  });
  const initialHero = (new URL(location.href).searchParams.get("hero") || "s_01").toLowerCase().replace("-", "_");
  const ready = roster.load().then(() => {
    const count = Number(new URL(location.href).searchParams.get("formation"));
    if (!source) mount(window.VerticalCityBattleSource || ([2, 3].includes(count) ? data.createFormation(initialHero, count) : data.createMock(initialHero)));
  });
  window.VerticalCityBattle = { mount, ready, resync:()=>source?.resync() };
})();
