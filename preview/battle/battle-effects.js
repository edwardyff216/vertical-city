(() => {
  "use strict";
  const root = "../../assets/characters/";
  const heroPoses = ["idle", "attack_light", "attack_heavy", "skill", "hurt"];
  const foeAnchors = { attack: [.215, .61], hit: [.43, .49] };
  const easeOut = t => 1 - (1 - t) ** 3;
  const limit = n => Math.max(0, Math.min(1, n));
  const mixPoint = (a, b, t) => ({ x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t });
  const pale = "#f4f5ed";
  const ice = "#cee0e6";

  class BattleEffects {
    constructor() {
      this.surface = document.querySelector("#performance");
      this.canvas = document.querySelector("#effects");
      this.ctx = this.canvas.getContext("2d");
      this.units = { P1: document.querySelector("#hero"), E1: document.querySelector("#enemy") };
      this.reducedMotion = matchMedia("(prefers-reduced-motion: reduce)");
      this.settings = { shake: !this.reducedMotion.matches, flash: !this.reducedMotion.matches };
      this.frameId = 0;
      this.version = 0;
      this.textures = new Map();
      this.images = { E1: Object.fromEntries(["idle", "attack", "hurt"].map(
        pose => [pose, root + "enemies/normal/pump_sentinel/" + pose + ".png"])) };
      this.resize();
      new ResizeObserver(() => this.resize()).observe(this.canvas);
      this.enemyFrames = this.images.E1;
      this.preload(this.enemyFrames);
      this.setHero(window.BattleHeroRoster.get("s_01"));
    }
    preload(poses) {
      for (const path of Object.values(poses)) {
        if (this.textures.has(path)) continue;
        const img = new Image();
        img.src = path;
        this.textures.set(path, img);
      }
    }
    bindEnemies(slots) {
      this.units = { P1: this.units.P1 };
      this.images = { P1: this.images.P1 };
      for (const { id, sprite } of slots) {
        this.units[id] = sprite.querySelector("img");
        this.images[id] = this.enemyFrames;
      }
    }
    setHero(profile) {
      this.hero = profile;
      this.images.P1 = Object.fromEntries(heroPoses.map(pose => {
        const frame = profile.poses?.[pose]?.frames[0] || pose + "_1.png";
        return [pose, profile.assetBase + frame];
      }));
      this.preload(this.images.P1);
      this.droneFloat?.cancel();
      this.drone?.remove();
      this.drone = null;
      this.droneFloat = null;
      this.clear();
      if (profile.id === "m_21") this.mountDrone();
    }
    mountDrone() {
      // The companion and its muzzle share a local coordinate system at every viewport size.
      const drone = document.createElementNS("http://www.w3.org/2000/svg", "svg");
      drone.id = "hero-drone";
      drone.setAttribute("viewBox", "0 0 200 80");
      drone.setAttribute("aria-hidden", "true");
      drone.style.cssText = "position:absolute;left:60%;top:3%;width:55%;height:auto;overflow:visible;pointer-events:none";
      drone.innerHTML = '<image data-craft x="32" width="168" height="51"/><image data-sensor y="44" width="24" height="24"/><rect data-emitter x="198" y="34" width="2" height="2" fill="none"/>';
      drone.querySelector("[data-craft]").setAttribute("href", this.hero.assetBase + "drone.png");
      drone.querySelector("[data-sensor]").setAttribute("href", this.hero.assetBase + "sensor.png");
      this.units.P1.parentElement.append(drone);
      this.drone = drone;
      this.emitter = drone.querySelector("[data-emitter]");
      if (!this.reducedMotion.matches) {
        this.droneFloat = drone.animate([{ transform: "translateY(0)" }, { transform: "translateY(-3px)" }],
          { duration: 920, easing: "ease-in-out", direction: "alternate", iterations: Infinity });
      }
    }
    resize() {
      const box = this.canvas.getBoundingClientRect();
      this.width = box.width;
      this.height = box.height;
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      this.canvas.width = Math.max(1, Math.round(box.width * dpr));
      this.canvas.height = Math.max(1, Math.round(box.height * dpr));
      this.ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    }
    pose(id, pose) {
      const img = this.units[id];
      const path = this.images[id][pose] || this.images[id].idle;
      if (img.getAttribute("src") !== path) img.src = path;
    }
    location(element, uv) {
      const box = element.getBoundingClientRect();
      const surface = this.canvas.getBoundingClientRect();
      return { x: box.left - surface.left + uv[0] * box.width, y: box.top - surface.top + uv[1] * box.height };
    }
    point(id, name, pose) {
      let anchor;
      if (id === "P1") {
        anchor = name === "hit" ? this.hero.hitAnchor : this.hero.poseAnchors?.[pose] || this.hero.attackAnchor;
      } else anchor = foeAnchors[name];
      return this.location(this.units[id], anchor);
    }
    move(id, x) {
      const transform = x ? "translateX(" + x + "px)" : "";
      const image = this.units[id];
      image.style.transform = transform;
      image.parentElement.querySelector(".contact-shadow").style.transform = transform;
    }
    clear() {
      this.version++;
      cancelAnimationFrame(this.frameId);
      this.surface.style.transform = "";
      this.surface.classList.remove("impact-white", "impact-black");
      this.ctx.clearRect(0, 0, this.width, this.height);
      for (const [id, image] of Object.entries(this.units)) {
        this.move(id, 0);
        image.parentElement.classList.remove("is-hit", "is-lunging");
        this.pose(id, "idle");
      }
      this.droneFloat?.play();
    }
    band(a, b, startWidth, endWidth, color) {
      const ctx = this.ctx;
      const dx = b.x - a.x, dy = b.y - a.y, length = Math.hypot(dx, dy) || 1;
      const nx = -dy / length, ny = dx / length;
      ctx.fillStyle = color;
      ctx.beginPath();
      ctx.moveTo(a.x + nx * startWidth, a.y + ny * startWidth);
      ctx.lineTo(b.x + nx * endWidth, b.y + ny * endWidth);
      ctx.lineTo(b.x - nx * endWidth, b.y - ny * endWidth);
      ctx.lineTo(a.x - nx * startWidth, a.y - ny * startWidth);
      ctx.closePath(); ctx.fill();
    }
    impact(p, t, scale, color = pale) {
      const radius = (16 + 38 * easeOut(limit(t))) * scale;
      for (const [x, y, size] of [[1,-.55,1], [.42,-1,.87], [1,.28,.68], [-.25,.8,.6]]) {
        const gap = radius * (.15 + .5*t);
        this.band({ x:p.x+x*gap, y:p.y+y*gap }, { x:p.x+x*radius*size, y:p.y+y*radius*size },
          2.5*scale*(1-t), 0, color);
      }
    }
    shield(p, t, scale, color = ice) {
      const ctx = this.ctx, w=(24+12*t)*scale;
      ctx.strokeStyle = color; ctx.lineWidth = Math.max(1,3*scale*(1-t));
      ctx.beginPath();
      ctx.moveTo(p.x-w,p.y-w*.9); ctx.lineTo(p.x+w,p.y-w*.9);
      ctx.lineTo(p.x+w*.8,p.y+w*.28); ctx.lineTo(p.x,p.y+w);
      ctx.lineTo(p.x-w*.8,p.y+w*.28); ctx.closePath(); ctx.stroke();
    }
    laser(muzzle, hit, t, heavy, scale) {
      const end = mixPoint(muzzle, hit, easeOut(t));
      const width = (heavy ? 7 : 3.4) * scale;
      this.band(muzzle, end, width, width*.55, this.hero.tokens.primary);
      this.band(muzzle, end, width*.32, width*.17, this.hero.tokens.secondary);
      if (heavy) {
        for (const side of [-1, 1]) {
          const edge = { x: muzzle.x, y: muzzle.y + side * width * 1.65 };
          this.band(muzzle, mixPoint(edge, end, .15), scale, scale, this.hero.tokens.primary);
          this.band(mixPoint(edge, end, .24), end, scale, 0, this.hero.tokens.primary);
        }
      }
    }
    slash(blade, hit, t, heavy, scale) {
      const ctx = this.ctx;
      const radius = (heavy ? 86 : 61) * scale;
      const side = heavy ? -1 : 1;
      const start = blade;
      const tip = { x: hit.x + radius*.67, y: hit.y - side*radius*.85 };
      // The curve starts at the moving blade tip and passes through the torso at its midpoint.
      const control = { x: 2*hit.x - (start.x+tip.x)*.5, y: 2*hit.y - (start.y+tip.y)*.5 };
      const front = mixPoint(start, control, t);
      const end = mixPoint(front, mixPoint(control, tip, t), t);
      // Two brush edges share the tip. Their unequal curvature gives the cut a sharp belly.
      ctx.fillStyle = this.hero.tokens.primary;
      ctx.beginPath(); ctx.moveTo(start.x, start.y);
      ctx.quadraticCurveTo(front.x, front.y, end.x, end.y);
      ctx.quadraticCurveTo(front.x + radius*.25*t, front.y + side*radius*.35*t, start.x, start.y);
      ctx.fill();
      ctx.strokeStyle = this.hero.tokens.secondary; ctx.lineWidth = Math.max(1, 2*scale);
      ctx.beginPath(); ctx.moveTo(start.x, start.y); ctx.quadraticCurveTo(front.x, front.y, end.x, end.y); ctx.stroke();
      if (heavy) this.band({x:hit.x-radius*.66,y:hit.y+side*radius*.38},end,3*scale,0,pale);
    }
    number(p, label, age, scale, damage) {
      const ctx = this.ctx, progress = limit(age/430);
      const large = (damage ? 79 : 31)*scale;
      ctx.save();
      ctx.globalAlpha = Math.min(1,(1-progress)*5);
      ctx.fillStyle = damage ? "#fafbf0" : "#cfdfeb";
      ctx.textAlign = "center"; ctx.textBaseline="bottom";
      ctx.font = "italic 900 " + Math.round(large) + "px Helvetica Neue, Arial, sans-serif";
      const x = p.x + 39*scale, y = p.y - (20 + 45*easeOut(progress))*scale;
      if (damage) {
        ctx.strokeStyle = "#17191b";
        ctx.lineWidth = 2.4*scale;
        ctx.strokeText(label, x, y);
      }
      ctx.fillText(label, x, y);
      ctx.restore();
    }
    play(batch, presentation, contact, done) {
      this.clear();
      const version = this.version;
      const event = batch.cues.find(c => c.kind === "CardPlayed" || c.kind === "EnemyAttack");
      if (!event) { contact(); done(); return; }
      const hostile = event.kind === "EnemyAttack";
      const caster = event.actorId, target = event.targetId;
      const cast = hostile ? { casterPose:"attack", motionType:"lunge", vfxId:"pressure_ram" } : presentation;
      const result = batch.cues.find(c => ["Damage","Block","Draw"].includes(c.kind));
      const damage = result?.kind === "Damage";
      const heavy = cast.casterPose === "attack_heavy";
      const isLaser = this.drone && ["drone_laser", "drone_laser_heavy"].includes(cast.vfxId);
      const isSlash = ["slash_arc", "heavy_cleave"].includes(cast.vfxId);
      if (isSlash) this.units[caster].parentElement.classList.add("is-lunging");
      const scale = Math.max(.65, Math.min(1.65,this.height/850));
      const direction = caster === "P1" ? 1 : -1;
      this.pose(caster,cast.casterPose);
      const shot = this.point(caster, "attack", cast.casterPose);
      const hit = this.point(target, "hit");
      const accent = this.hero.id === "s_01" ? this.hero.tokens.secondary : this.hero.tokens.primary;
      // Place the slash's blade at the target while the feet stay on their sealed ground line.
      let distance = isSlash ? Math.max(0, hit.x - shot.x - 13*scale) : 40*scale;
      if (this.reducedMotion.matches) distance = Math.min(distance, 18*scale);
      const at = isSlash ? (heavy ? 225 : 180) : isLaser ? (heavy ? 208 : 156) : 116;
      const hold = damage ? 80 : 0, start = performance.now();
      let applied = false, impactFrames = 0;
      if (isLaser) this.droneFloat?.pause();
      const tick = now => {
        if (version !== this.version) return;
        const time = now-start, age=time-at;
        const movementTime = time - Math.min(hold, Math.max(0, age));
        const ctx = this.ctx;
        ctx.clearRect(0,0,this.width,this.height);
        let offset = 0;
        if (cast.motionType === "recoil") {
          offset = -15*scale*direction*limit((movementTime-40)/26)*(1-easeOut(limit((movementTime-70)/170)));
        } else if (cast.motionType === "lunge") {
          const anticipation = isSlash ? 52 : 0;
          const forward = limit((movementTime-anticipation)/(at-anticipation));
          const advance = isSlash ? forward*forward*(3-2*forward) : easeOut(forward);
          offset = distance*direction*advance*(1-easeOut(limit((movementTime-at)/(isSlash ? 240 : 150))));
        }
        this.move(caster, offset);
        if (age >= 0 && !applied) {
          applied = true;
          if (damage) { this.pose(target,"hurt"); this.units[target].parentElement.classList.add("is-hit"); }
          contact();
          if (version !== this.version) return;
        }
        if (heavy && this.settings.flash && applied && impactFrames < 2) {
          this.surface.classList.toggle("impact-white", impactFrames === 0);
          this.surface.classList.toggle("impact-black", impactFrames === 1);
          impactFrames++;
        } else {
          this.surface.classList.remove("impact-white","impact-black");
        }
        if (damage && time < at+hold+60) {
          const blade = {x:shot.x+offset, y:shot.y};
          if (isLaser) {
            const muzzle = this.location(this.emitter, [.5,.5]);
            if (time < at - 43) {
              const t = limit(time/(at-43));
              const tip = mixPoint(shot, muzzle, t);
              this.band(shot, tip, scale, 0, accent);
              this.impact(muzzle, 1-t, scale*.42, accent);
            } else this.laser(muzzle, hit, limit((age+43)/43), heavy, scale);
          } else if (isSlash) {
            if (age > -66) this.slash(blade, hit, easeOut(limit((age+66)/78)), heavy, scale);
          } else if (time > 40) {
            const muzzle = {x: shot.x + offset, y: shot.y};
            const end = mixPoint(muzzle, hit, limit((time-40)/(at-40)));
            this.band(muzzle,end,(heavy?8:3)*scale,.45*scale,hostile?"#c6ccce":accent);
            if (!hostile && this.hero.id === "s_01") this.band(muzzle, mixPoint(muzzle, end, .28), 1.2*scale, .5*scale, this.hero.tokens.primary);
            if (heavy) this.band({x:muzzle.x,y:muzzle.y-7*scale},{x:end.x,y:end.y-3*scale},2*scale,0,pale);
          }
        }
        if (applied && result) {
          const afterHold = Math.max(0,age-hold);
          if (damage && afterHold < 155) this.impact(hit,limit(afterHold/155),scale);
          if (damage && age > hold) {
            this.units[target].parentElement.classList.remove("is-hit");
            const recoil = this.settings.shake ? Math.sin(Math.min(1,afterHold/170)*Math.PI)*12 : 0;
            this.move(target, direction*scale*recoil);
            const shake = this.settings.shake && afterHold<100
              ? Math.sin(afterHold*.16)*(1-afterHold/100)*(heavy?3.5:1.6) : 0;
            this.surface.style.transform = "translateX("+shake*scale+"px)";
          }
          if ((result.kind === "Block" || result.blocked > 0) && age < 240) {
            const tint = result.kind === "Block" && this.hero.id !== "s_01" ? accent : ice;
            this.shield(hit,age/240,scale,tint);
          }
          if (result.kind === "Draw" && age < 190) {
            for (let i=0;i<3;i++) {
              const x=hit.x+(i*9-9)*scale;
              this.band({x,y:hit.y+10*scale},{x:x+12*scale,y:hit.y-14*scale},3*scale,3*scale,accent);
            }
          }
          const numeric = damage && result.hpLoss>0;
          const label = numeric ? "−"+result.hpLoss : damage ? "格挡 "+result.blocked :
            result.kind==="Block" ? "+"+result.amount+" 护盾" : "+"+result.amount+" 手牌";
          this.number(hit,label,afterHold,scale,numeric);
        }
        if (time < at+hold+430) { this.frameId=requestAnimationFrame(tick); return; }
        this.clear(); done();
      };
      this.frameId=requestAnimationFrame(tick);
    }
  }
  window.BattleEffects = BattleEffects;
})();
