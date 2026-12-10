(() => {
  "use strict";
  // File previews cannot fetch JSON. These defaults mirror the character manifests.
  // Ink height excludes the transparent margin on the 768px idle canvas.
  const heroes = {
    s_01: {
      code: "S-01", inkHeight: 731, tokens: { primary: "#F1EEFA", secondary: "#FFBF35" },
      attackAnchor: [0.885, 0.22], hitAnchor: [0.5, 0.41], poseAnchors: { attack_heavy: [0.83, 0.263] }
    },
    m_21: {
      code: "M-21", inkHeight: 674, tokens: { primary: "#819BFF", secondary: "#ADE8F4" },
      attackAnchor: [0.845, 0.254], hitAnchor: [0.5, 0.42], poseAnchors: { attack_heavy: [0.821, 0.222] }
    },
    s_07: {
      code: "S-07", inkHeight: 548, tokens: { primary: "#E44355", secondary: "#B6F456" },
      attackAnchor: [0.995, 0.574], hitAnchor: [0.5, 0.55], poseAnchors: { attack_heavy: [0.92, 0.986] }
    }
  };
  for (const [id, profile] of Object.entries(heroes)) {
    profile.id = id;
    profile.assetBase = "../../assets/characters/heroes/" + id + "/";
  }
  function get(id) {
    return Object.hasOwn(heroes, id) ? heroes[id] : heroes.s_01;
  }
  async function load() {
    if (location.protocol === "file:") return;
    await Promise.all(Object.values(heroes).map(async profile => {
      try {
        const response = await fetch(profile.assetBase + "character.json");
        if (!response.ok) return;
        const spec = await response.json();
        if (spec.id !== "characters." + profile.id) return;
        Object.assign(profile, {
          code: spec.displayCode, tokens: spec.palette, attackAnchor: spec.attackAnchor,
          hitAnchor: spec.hitAnchor, poseAnchors: spec.poseAnchors || {}, poses: spec.poses
        });
      } catch { /* The embedded profile also supports offline use. */ }
    }));
  }
  window.BattleHeroRoster = { get, load };
})();
