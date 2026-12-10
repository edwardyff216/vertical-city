/* Local encounter navigation and the read-only boss sizing reference. */
(async () => {
  "use strict";
  await window.VerticalCityBattle.ready;

  if (window.VerticalCityBattleSource) return;
  const samples = new Map([
    ["2", "双敌战斗"],
    ["3", "三敌战斗"],
    ["boss", "首领尺寸"]
  ]);
  const mode = new URL(location.href).searchParams.get("formation");
  const sample = samples.get(mode);

  function link(label, value) {
    const url = new URL(location.href);
    url.searchParams.set("hero", document.getElementById("battle").dataset.hero);
    if (value) url.searchParams.set("formation", value);
    else url.searchParams.delete("formation");
    const anchor = document.createElement("a");
    anchor.href = url.href;
    anchor.textContent = label;
    if (value === mode) anchor.setAttribute("aria-current", "page");
    return anchor;
  }

  // The normal settings handler has created the dialog contents before this listener runs.
  document.querySelector('[data-panel="settings"]').addEventListener("click", () => {
    const body = document.getElementById("dialog-body");
    const nav = document.createElement("nav");
    nav.className = "formation-links";
    nav.setAttribute("aria-label", "战斗编队");
    const heading = document.createElement("strong");
    heading.textContent = "战斗编队";
    nav.append(heading);
    if (sample) nav.append(link("单怪战斗", null));
    for (const [key, label] of samples) nav.append(link(label, key));
    if (mode === "boss") body.querySelector(".dialog-hint")?.remove();
    body.append(nav);
  });

  if (!sample) return;

  if (mode === "boss") {
    function bossPreview(heroId) {
      const source = window.BattlePreviewData.createMock(heroId);
      const initial = source.resync();
      const snapshot = { ...initial, enemy: { ...initial.enemy, rank: "boss" }, phase: "preview",
        previewLabel: "首领尺寸 · 只读预览", legalCards: [], canEnd: false };
      return { open: () => ({ initialState: snapshot, unsubscribe() {} }), resync: () => snapshot,
        submit: () => ({ accepted: false, reason: "只读预览" }),
        inspectPile: (kind, revision) => source.inspectPile(kind, revision), forHero: bossPreview };
    }
    window.VerticalCityBattle.mount(bossPreview(document.getElementById("battle").dataset.hero));
  }
  const turn = document.getElementById("turn-readout");
  const back = link("返回单敌", null);
  back.className = "formation-return";
  turn.parentElement.append(back);
})();
