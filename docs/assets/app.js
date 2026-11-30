/* PLC-Factory Bench site: shared nav, language switch, data loading and the replay player. */
(function () {
  const BASE = window.BASE === undefined ? "" : window.BASE;
  const REPO = "https://github.com/royouan/plc-factory-bench";

  // ---------- language ----------
  function getLang() {
    try { const s = localStorage.getItem("pfb-lang"); if (s === "en" || s === "ko") return s; } catch (e) {}
    return (navigator.language || "en").toLowerCase().startsWith("ko") ? "ko" : "en";
  }
  function setLang(l) {
    document.documentElement.dataset.lang = l;
    document.documentElement.lang = l;
    try { localStorage.setItem("pfb-lang", l); } catch (e) {}
    document.querySelectorAll(".langs button").forEach(b => b.setAttribute("aria-pressed", b.dataset.l === l));
  }
  const T = (en, ko) => `<span lang="en">${en}</span><span lang="ko">${ko}</span>`;
  window.T = T;

  // ---------- nav / footer ----------
  function nav(active) {
    const link = (href, label, key) => `<a class="nav" href="${BASE}${href}"${active === key ? ' aria-current="page"' : ""}>${label}</a>`;
    const el = document.createElement("nav");
    el.className = "top";
    el.innerHTML = `<a class="brand" href="${BASE}./">PLC-Factory<span>Bench</span></a>
      ${link("leaderboard/", "./leaderboard", "leaderboard")}${link("tasks/", "./tasks", "tasks")}${link("contribute/", "./contribute", "contribute")}${link("viewer/", "▶ replays", "viewer")}
      <span class="langs" role="group" aria-label="Language"><button type="button" data-l="en">EN</button><button type="button" data-l="ko">KO</button></span>`;
    document.body.prepend(el);
    el.querySelectorAll(".langs button").forEach(b => b.onclick = () => setLang(b.dataset.l));
    const f = document.createElement("footer");
    f.className = "site";
    f.innerHTML = `<span>${T("An open reproduction of the AutoFactory-Bench protocol. Simulated plants; no real equipment.",
      "AutoFactory-Bench 프로토콜의 공개 재현입니다. 설비는 모두 시뮬레이션입니다.")}</span>
      <span><a href="${REPO}">GitHub</a> · <a href="https://autofactorybench.com">AutoFactory-Bench</a></span>`;
    document.body.append(f);
    setLang(getLang());
  }
  function langOnly() {
    const el = document.createElement("div");
    el.style.cssText = "display:flex;justify-content:flex-end;max-width:1040px;margin:0 auto;padding-block:14px 0";
    el.innerHTML = `<span class="langs" role="group" aria-label="Language"><button type="button" data-l="en">EN</button><button type="button" data-l="ko">KO</button></span>`;
    document.body.prepend(el);
    el.querySelectorAll(".langs button").forEach(b => b.onclick = () => setLang(b.dataset.l));
    setLang(getLang());
  }
  window.PFB = { nav, langOnly, BASE, REPO, T, data: p => fetch(BASE + "data/" + p).then(r => r.json()) };

  // ---------- Structured Text highlighting ----------
  const KW = /\b(PROGRAM|END_PROGRAM|VAR|END_VAR|IF|THEN|ELSIF|ELSE|END_IF|CASE|OF|END_CASE|FOR|TO|BY|DO|END_FOR|WHILE|END_WHILE|REPEAT|UNTIL|END_REPEAT|AND|OR|XOR|NOT|MOD|TRUE|FALSE|ARRAY|EXIT|RETURN|INT|DINT|BOOL|REAL|TIME|TON|TOF|TP|R_TRIG|F_TRIG|CTU)\b/g;
  function highlight(src) {
    const esc = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;");
    return src.replace(/\n$/, "").split("\n").map((line, i) => {
      let html = "", rest = line;
      const ci = rest.indexOf("(*");
      let comment = "";
      if (ci >= 0) { comment = rest.slice(ci); rest = rest.slice(0, ci); }
      html = esc(rest).replace(KW, '<span class="kw">$1</span>').replace(/\b([XYMD]\d+)\b/g, '<span class="dv">$1</span>')
        .replace(/\b(T#[0-9a-z]+)\b/gi, '<span class="nm">$1</span>');
      if (comment) html += `<span class="cm">${esc(comment)}</span>`;
      return `<div class="ln"><i>${i + 1}</i><span>${html || " "}</span></div>`;
    }).join("");
  }
  window.PFB.highlight = highlight;

  // ---------- renderers ----------
  const C = { bg: "#0f0f12", line: "#3a3940", dim: "#6f6a62", ink: "#e9e6e1", hot: "#f07a3a", a: "#6fb2d2", b: "#e4a83a", ok: "#5fbf85", bad: "#ef6b60" };
  function txt(ctx, s, x, y, col, size, align) { ctx.fillStyle = col || C.ink; ctx.font = `${size || 12}px "IBM Plex Mono", monospace`; ctx.textAlign = align || "left"; ctx.fillText(s, x, y); }

  const RENDER = {
    "MOT-H01": {
      h: 300,
      draw(ctx, W, s) {
        const X = m => 40 + (m + 0.3) / 8.6 * (W - 80);
        const yr = 230;
        ctx.strokeStyle = C.line; ctx.lineWidth = 3; ctx.beginPath(); ctx.moveTo(X(-0.3), yr + 14); ctx.lineTo(X(8.3), yr + 14); ctx.stroke();
        [["HOME", 0], ["P1", 2], ["P2", 5], ["OUT", 8]].forEach(([n, m]) => { ctx.fillStyle = C.line; ctx.fillRect(X(m) - 1, yr + 10, 2, 10); txt(ctx, n, X(m), yr + 36, C.dim, 11, "center"); });
        // hoists
        [[2, 0], [5, 1]].forEach(([m, i]) => {
          const top = 30, bottom = yr - 22, gy = top + 20 + s.h[i] * (bottom - top - 20);
          ctx.strokeStyle = "#55535a"; ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(X(m), top); ctx.lineTo(X(m), gy); ctx.stroke();
          ctx.fillStyle = "#2a2930"; ctx.fillRect(X(m) - 34, top - 14, 68, 14);
          txt(ctx, `HOIST ${i + 1}`, X(m), top - 3, C.dim, 10, "center");
          ctx.strokeStyle = s.h[i] > 0.3 ? C.hot : C.ink; ctx.lineWidth = 2;
          ctx.beginPath(); ctx.moveTo(X(m) - 14, gy); ctx.lineTo(X(m) - 14, gy + 10); ctx.moveTo(X(m) + 14, gy); ctx.lineTo(X(m) + 14, gy + 10); ctx.moveTo(X(m) - 14, gy); ctx.lineTo(X(m) + 14, gy); ctx.stroke();
          if (s.hold[i] != null) { ctx.fillStyle = C.a; ctx.fillRect(X(m) - 10, gy + 2, 20, 12); txt(ctx, String(s.hold[i]), X(m), gy + 12, "#111", 10, "center"); }
        });
        // shuttle
        const sx = X(s.x);
        ctx.fillStyle = "#3a3a44"; ctx.fillRect(sx - 26, yr - 6, 52, 16);
        ctx.strokeStyle = C.ink; ctx.lineWidth = 1.5; ctx.strokeRect(sx - 26, yr - 6, 52, 16);
        if (s.cargo != null) { ctx.fillStyle = C.a; ctx.fillRect(sx - 10, yr - 20, 20, 14); txt(ctx, String(s.cargo), sx, yr - 9, "#111", 10, "center"); }
        txt(ctx, `${T0("delivered", "배송")} ${s.out}`, W - 14, 22, C.ink, 12, "right");
        if (s.unl > 0) txt(ctx, T0("unloading", "하역 중"), X(8), yr - 34, C.hot, 11, "center");
      },
    },
    "MAT-H01": {
      h: 300,
      draw(ctx, W, s) {
        const names = ["HOME", "IN", "MA", "MB", "INSP", "WAIT", "OUT"];
        const X = k => 50 + k * (W - 100) / 6;
        const ty = 220;
        ctx.strokeStyle = C.line; ctx.lineWidth = 3; ctx.beginPath(); ctx.moveTo(X(0) - 20, ty); ctx.lineTo(X(6) + 20, ty); ctx.stroke();
        const part = (p, x, y) => {
          if (!p) return;
          ctx.fillStyle = p[1] === 1 ? C.a : C.b; ctx.fillRect(x - 12, y - 12, 24, 24);
          txt(ctx, (p[1] === 1 ? "A" : "B") + p[0], x, y + 4, "#111", 10, "center");
          if (p[2]) { ctx.fillStyle = C.ok; ctx.fillRect(x - 12, y + 14, 11, 4); }
          if (p[3]) { ctx.fillStyle = C.ok; ctx.fillRect(x + 1, y + 14, 11, 4); }
        };
        const box = (k, label, timer) => {
          const x = X(k), y = 70;
          ctx.fillStyle = "#1b1b20"; ctx.fillRect(x - 34, y - 34, 68, 68);
          ctx.strokeStyle = timer > 0 ? C.hot : "#3e3d45"; ctx.lineWidth = timer > 0 ? 2 : 1; ctx.strokeRect(x - 34, y - 34, 68, 68);
          txt(ctx, label, x, y - 40, C.dim, 11, "center");
          if (timer > 0) txt(ctx, timer.toFixed(1) + "s", x, y + 30, C.hot, 10, "center");
        };
        names.forEach((n, k) => { if (k > 0) box(k, n, k === 2 ? s.ma[1] : k === 3 ? s.mb[1] : k === 4 ? s.insp[1] : 0); else txt(ctx, n, X(0), 30, C.dim, 11, "center"); });
        part(s.in, X(1), 70); part(s.ma[0], X(2), 70); part(s.mb[0], X(3), 70); part(s.insp[0], X(4), 70); part(s.wait, X(5), 70);
        let rk = s.pos;
        if (s.mv) rk = s.mv[0] + (s.mv[1] - s.mv[0]) * s.mv[2];
        const rx = X(rk);
        ctx.fillStyle = "#3a3a44"; ctx.fillRect(rx - 20, ty - 12, 40, 24); ctx.strokeStyle = C.ink; ctx.strokeRect(rx - 20, ty - 12, 40, 24);
        ctx.strokeStyle = C.ink; ctx.beginPath(); ctx.moveTo(rx, ty - 12); ctx.lineTo(rx, 125); ctx.stroke();
        const gap = 10 * (1 - s.grip);
        ctx.beginPath(); ctx.moveTo(rx - 6 - gap, 125); ctx.lineTo(rx - 6 - gap, 112); ctx.moveTo(rx + 6 + gap, 125); ctx.lineTo(rx + 6 + gap, 112); ctx.stroke();
        part(s.held, rx, 140);
        txt(ctx, `OUT ${s.out}`, W - 14, 22, C.ink, 12, "right");
        txt(ctx, T0("■ machined  ■ inspected (green marks)", "■ 가공  ■ 검사 (초록 표시)"), 14, H0 - 12, C.dim, 10);
      },
    },
    "MAT-E01": {
      h: 220,
      draw(ctx, W, s) {
        const X = m => 30 + m / 3.0 * (W - 60);
        const by = 140;
        ctx.fillStyle = "#24232a"; ctx.fillRect(X(0), by, X(3) - X(0), 18);
        [[0.2, "IN"], [1.55, ""], [1.61, ""], [2.8, "OUT"]].forEach(([m, n]) => { ctx.fillStyle = "#4a4952"; ctx.fillRect(X(m) - 1, by + 22, 2, 8); if (n) txt(ctx, n, X(m), by + 44, C.dim, 10, "center"); });
        // station
        ctx.strokeStyle = s.busy > 0 ? C.hot : "#3e3d45"; ctx.lineWidth = s.busy > 0 ? 2 : 1; ctx.strokeRect(X(1.4) - 6, 40, X(1.6) - X(1.4) + 12, 60);
        txt(ctx, T0("STATION", "스테이션"), X(1.5), 34, C.dim, 10, "center");
        if (s.busy > 0) txt(ctx, s.busy.toFixed(1) + "s", X(1.5), 76, C.hot, 11, "center");
        // stopper
        const sh = 26 * s.stopper;
        ctx.fillStyle = s.stopper > 0.5 ? C.ink : C.dim; ctx.fillRect(X(1.6), by - sh + 4, 4, sh);
        s.parts.forEach(([id, x, done]) => {
          const x0 = X(x - 0.2), x1 = X(x);
          ctx.fillStyle = done ? C.ok : C.a; ctx.fillRect(x0, by - 20, x1 - x0 - 1, 20);
          txt(ctx, String(id), (x0 + x1) / 2, by - 6, "#111", 10, "center");
        });
        txt(ctx, `${T0("delivered", "배출")} ${s.out}`, W - 14, 22, C.ink, 12, "right");
      },
    },
    "THM-H01": {
      h: 300,
      draw(ctx, W, s) {
        const NH = 11, NC = 4, ZL = 4.55 / NH, L = ZL * (NH + NC), X = m => 40 + (m + 0.3) / (L + 0.65) * (W - 70);
        const heat = T => { const f = Math.max(0, Math.min(1, (T - 25) / 250));
          const r = Math.round(40 + 215 * Math.min(1, f * 1.6)), g = Math.round(30 + 160 * Math.max(0, f - 0.45) * 1.8), b = Math.round(60 * (1 - f));
          return `rgb(${r},${Math.min(255, g)},${b})`; };
        const oy = 92, oh = 110;
        for (let k = 0; k < NH + NC; k++) {
          const x0 = X(k * ZL), x1 = X((k + 1) * ZL), cool = k >= NH;
          ctx.fillStyle = cool ? "#1e3a4a" : heat(s.zt[k]); ctx.globalAlpha = 0.6; ctx.fillRect(x0, oy, x1 - x0 - 1, oh); ctx.globalAlpha = 1;
          if (!cool) {
            const off = Math.abs(s.zt[k] - s.sp[k]) > 3 && s.sp[k] > 0;
            txt(ctx, `${k + 1}`, (x0 + x1) / 2, oy - 44, C.dim, 10, "center");
            txt(ctx, `${s.zt[k].toFixed(0)}`, (x0 + x1) / 2, oy - 28, C.ink, 11, "center");
            txt(ctx, `${s.sp[k]}`, (x0 + x1) / 2, oy - 12, off ? C.hot : C.dim, 10, "center");
          }
        }
        txt(ctx, T0("zone", "구역"), 14, oy - 44, C.dim, 10); txt(ctx, T0("air °C", "공기"), 14, oy - 28, C.dim, 10); txt(ctx, T0("set", "설정"), 14, oy - 12, C.dim, 10);
        txt(ctx, T0("cooling", "냉각"), (X(NH * ZL) + X(L)) / 2, oy - 12, C.dim, 10, "center");
        const by = oy + oh - 26;
        ctx.fillStyle = "#2a2930"; ctx.fillRect(X(-0.3), by + 18, X(L + 0.3) - X(-0.3), 5);
        const board = (id, kind, x, T, y, okFlag) => {
          const x0 = X(x - 0.1), x1 = X(x);
          ctx.fillStyle = kind === 1 ? C.a : C.b; ctx.fillRect(x0, y, Math.max(6, x1 - x0), 16);
          if (okFlag === 0) { ctx.strokeStyle = C.bad; ctx.lineWidth = 2; ctx.strokeRect(x0, y, Math.max(6, x1 - x0), 16); }
          txt(ctx, `${"AB"[kind - 1]}${id}`, (x0 + x1) / 2, y - 6, C.ink, 10, "center");
          if (T != null) txt(ctx, `${T.toFixed(0)}°`, (x0 + x1) / 2, y + 32, C.ink, 10, "center");
        };
        s.b.forEach(([id, kind, x, T]) => board(id, kind, x, T, by));
        if (s.ex) board(s.ex[0], s.ex[1], L + 0.25, null, by, s.ex[2]);
        if (s.wait) { txt(ctx, T0("next:", "대기:"), 14, by + 50, C.dim, 10); ctx.fillStyle = s.wait === 1 ? C.a : C.b; ctx.fillRect(52, by + 40, 20, 12); }
        if (s.ds !== undefined) {
          ctx.fillStyle = s.ds ? C.ok : C.bad; ctx.beginPath(); ctx.arc(W - 24, by + 50, 6, 0, 7); ctx.fill();
          txt(ctx, T0("downstream", "하류"), W - 34, by + 54, C.dim, 10, "right");
        }
        txt(ctx, `${s.v.toFixed(0)} mm/min`, 14, 22, C.ink, 12);
        txt(ctx, `${T0("delivered", "배출")} ${s.out}${s.bad ? ` (${s.bad} ${T0("out of window", "공정 창 이탈")})` : ""}`, W - 14, 22, s.bad ? C.bad : C.ink, 12, "right");
        txt(ctx, T0("A = Durafuse LT, B = SAC305 · oven calibrated on measured Rehm VXP+ profiles (FAU FAPS)", "A = Durafuse LT, B = SAC305 · 오븐은 Rehm VXP+ 실측 프로파일로 보정 (FAU FAPS)"), 14, H0 - 12, C.dim, 10);
      },
    },
  };
  RENDER["THM-C01"] = {
    h: 240,
    draw(ctx, W, s) {
      const n = s.T.length, x0 = 60, w = W - 120, y0 = 60, hh = 120;
      const col = T => { const f = Math.max(0, Math.min(1, (T - 25) / 180)); return `rgb(${Math.round(40 + 215 * f)},${Math.round(60 + 120 * Math.max(0, f - 0.6))},${Math.round(90 * (1 - f))})`; };
      ctx.fillStyle = "#2a2930"; ctx.fillRect(x0 - 8, y0 - 8, w + 16, hh + 16);
      for (let i = 0; i < n; i++) {
        const y = y0 + i * hh / n;
        ctx.fillStyle = col(s.T[i]); ctx.fillRect(x0, y, w, hh / n - 1);
        txt(ctx, `${s.T[i].toFixed(0)} °C · ${T0("cure", "경화도")} ${(s.a[i] * 100).toFixed(0)}%`, x0 + w / 2, y + hh / n / 2 + 4, "#fff", 10, "center");
      }
      txt(ctx, `${T0("air", "공기")} ${s.air.toFixed(1)} °C`, 14, 24, C.ink, 13);
      txt(ctx, `${T0("step", "단계")} ${s.step}`, W / 2, 24, C.ink, 13, "center");
      txt(ctx, `${T0("part peak", "부품 최고")} ${s.pk.toFixed(0)} °C`, W - 14, 24, s.pk > 200 ? C.bad : C.ink, 13, "right");
      txt(ctx, T0("through-thickness layers (surface, mid-plane, surface)", "두께 방향 층 (표면, 중앙, 표면)"), W / 2, y0 + hh + 30, C.dim, 10, "center");
    },
  };
  RENDER["THM-O01"] = {
    h: 250,
    draw(ctx, W, s) {
      const ox = 40, oy = 60, sw = 70;
      ctx.fillStyle = s.door ? "#7a3a1a" : "#5a2a1a"; ctx.fillRect(ox - 10, oy - 10, sw * 4 + 30, 120);
      txt(ctx, `${T0("oven air", "오븐 공기")} ${s.air.toFixed(1)} °C${s.door ? T0(" · door open", " · 문 열림") : ""}`, ox, 36, s.door ? C.hot : C.ink, 12);
      s.slots.forEach((p, k) => {
        const x = ox + k * (sw + 2);
        ctx.strokeStyle = C.dim; ctx.strokeRect(x, oy, sw - 4, 96);
        if (p) { ctx.fillStyle = [C.a, C.b, C.ok][p[1] - 1]; ctx.fillRect(x + 6, oy + 30, sw - 16, 40);
          txt(ctx, `#${p[0]}`, x + sw / 2 - 2, oy + 22, C.ink, 10, "center");
          txt(ctx, `${p[2].toFixed(0)}°`, x + sw / 2 - 2, oy + 54, "#111", 11, "center");
          txt(ctx, `${p[3]}s`, x + sw / 2 - 2, oy + 88, p[3] > 210 ? C.bad : p[3] >= 120 ? C.ok : C.dim, 10, "center"); }
      });
      const rx = ox + sw * 4 + 60;
      txt(ctx, T0("cooling rack", "냉각대"), rx, 36, C.dim, 10);
      s.rack.forEach((p, r) => {
        const x = rx + (r % 3) * 62, y = oy + Math.floor(r / 3) * 52;
        ctx.strokeStyle = C.dim; ctx.strokeRect(x, y, 56, 44);
        if (p) { ctx.fillStyle = [C.a, C.b, C.ok][p[1] - 1]; ctx.fillRect(x + 4, y + 4, 48, 20);
          txt(ctx, `#${p[0]} ${p[2].toFixed(0)}°`, x + 28, y + 38, p[2] <= 50 ? C.ok : C.ink, 10, "center"); }
      });
      txt(ctx, `${T0("waiting", "대기")} ${s.q} · ${T0("sent", "배출")} ${s.out}`, W - 14, 22, C.ink, 12, "right");
      txt(ctx, T0("slot: part # · true part temperature · seconds at 180 °C or more", "칸: 부품 번호 · 실제 부품 온도 · 180 °C 이상 누적 초"), ox, oy + 140, C.dim, 10);
    },
  };
  RENDER["THM-O02"] = RENDER["THM-O01"];
  RENDER["THM-P01"] = RENDER["THM-H01"];
  RENDER["THM-Q01"] = {
    h: 260,
    draw(ctx, W, s) {
      const X = k => 90 + k * (W - 180) / 2, gy = 200;
      // furnace
      ctx.fillStyle = "#5a2a1a"; ctx.fillRect(X(0) - 60, 70, 120, 110);
      ctx.fillStyle = "#2a2930"; ctx.fillRect(X(0) + 56, 70 + 110 * s.door, 8, 110 * (1 - s.door));
      txt(ctx, T0("furnace", "가열로"), X(0), 60, C.dim, 10, "center");
      txt(ctx, `${s.tf.toFixed(1)} °C`, X(0), 100, C.ink, 13, "center");
      txt(ctx, `${T0("set", "설정")} ${s.sp}`, X(0), 118, C.dim, 10, "center");
      if (s.fb) { ctx.fillStyle = C.a; ctx.fillRect(X(0) - 25, 140, 50, 26); txt(ctx, `#${s.fb[0]} ${s.fb[1]}/${s.fb[2]} s`, X(0), 158, "#111", 10, "center"); }
      // tank
      ctx.fillStyle = "#1e3a4a"; ctx.fillRect(X(1) - 55, 120, 110, 60 * s.lvl / 100);
      ctx.strokeStyle = C.dim; ctx.strokeRect(X(1) - 55, 110, 110, 70);
      txt(ctx, T0("quench tank", "냉각조"), X(1), 60, C.dim, 10, "center");
      txt(ctx, `${s.tt.toFixed(1)} °C`, X(1), 100, s.tt > 40 ? C.bad : C.ink, 13, "center");
      txt(ctx, s.circ ? T0("circulating", "순환 중") : T0("circulation off", "순환 꺼짐"), X(1), 196, C.dim, 10, "center");
      // exit
      ctx.strokeStyle = C.dim; ctx.strokeRect(X(2) - 40, 150, 80, 30);
      txt(ctx, T0("exit", "배출"), X(2), 60, C.dim, 10, "center");
      if (s.ex) { ctx.fillStyle = C.ok; ctx.fillRect(X(2) - 25, 152, 50, 26); txt(ctx, `#${s.ex}`, X(2), 169, "#111", 10, "center"); }
      // arm
      const ax = 90 + s.arm * (W - 180) / 2;
      ctx.fillStyle = C.ink; ctx.fillRect(ax - 3, 24, 6, 20 + 90 * s.low);
      ctx.fillRect(90, 22, W - 180, 3);
      if (s.held) { ctx.fillStyle = C.b; ctx.fillRect(ax - 22, 44 + 90 * s.low, 44, 20); txt(ctx, `#${s.held}`, ax, 58 + 90 * s.low, "#111", 10, "center"); }
      txt(ctx, `${T0("delivered", "배출")} ${s.out} · ${T0("waiting", "대기")} ${s.q}`, W - 14, 16, C.ink, 12, "right");
    },
  };
  let H0 = 300;
  const T0 = (en, ko) => (document.documentElement.dataset.lang === "ko" ? ko : en);

  // ---------- replay player ----------
  window.PFB.player = async function (root, taskId, programs, opts = {}) {
    const R = RENDER[taskId];
    const cache = {};
    let prog = programs[0].key, ci = opts.condition || 0, idx = 0, timer = null, data = null;
    root.innerHTML = `
      <div class="chips" data-r="progs"><span class="lab">${T("Program", "프로그램")}</span></div>
      <div class="split">
        <div class="stack">
          <div class="plant">
            <div class="hud"><span data-r="cond"></span><span><b data-r="t">t = 0.0 s</b></span></div>
            <canvas data-r="cv" width="760" height="${R.h}"></canvas>
            <div class="outs" data-r="outs"></div>
            <div class="transport"><button class="play" type="button" data-r="play">${T("Play", "재생")}</button>
              <input type="range" min="0" max="0" value="0" data-r="scrub" aria-label="Replay time"></div>
          </div>
          <div class="card"><h4>${T("Conditions: goal and safety", "조건별 목표와 안전")}<span data-r="pill"></span></h4>
            <div class="verdict-grid" data-r="grid"></div>
            <ul class="plain small" data-r="viol"></ul></div>
        </div>
        <div class="stack">
          <div class="card" style="padding:0;border:0;background:none"><div class="code" data-r="code"></div></div>
          <div class="card"><h4>${T("Plant events", "설비 이벤트")}</h4><ul class="events" data-r="ev"></ul></div>
        </div>
      </div>`;
    const $ = k => root.querySelector(`[data-r="${k}"]`);
    const cv = $("cv"), ctx = cv.getContext("2d");
    const progRow = $("progs");
    programs.forEach(p => {
      const b = document.createElement("button"); b.type = "button"; b.className = "chip"; b.dataset.k = p.key;
      b.innerHTML = `<span class="dot ${p.passed ? "pass" : "fail"}"></span>${p.labelHtml || p.label}`;
      b.onclick = () => { prog = p.key; load(); };
      progRow.appendChild(b);
    });
    async function load() {
      progRow.querySelectorAll("button").forEach(b => b.setAttribute("aria-pressed", b.dataset.k === prog));
      if (!cache[prog]) cache[prog] = await PFB.data(`replays/${taskId}-${prog}.json`);
      data = cache[prog];
      $("code").innerHTML = highlight(data.source);
      grid();
      pick(Math.min(ci, data.runs.length - 1));
    }
    function grid() {
      const g = $("grid"); g.innerHTML = "";
      data.runs.forEach((r, i) => {
        const b = document.createElement("button"); b.type = "button"; b.className = "vcell";
        b.innerHTML = `<span class="c">${r.condition.name.split(" ")[0]}</span><span>${r.condition.name.split(" ").slice(1).join(" ")}</span>
          <span class="marks"><span class="${r.result.goal_met ? "ok" : "no"}">${T("goal", "목표")} ${r.result.goal_met ? "✓" : "✗"}</span>
          <span class="${r.result.safe ? "ok" : "no"}">${T("safety", "안전")} ${r.result.safe ? "✓" : "✗"}</span></span>`;
        b.onclick = () => pick(i);
        g.appendChild(b);
      });
      const passed = data.runs.every(r => r.result.passed);
      $("pill").innerHTML = `<span class="pill ${passed ? "pass" : "fail"}">${passed ? T("Run passes", "통과") : T("Run fails", "실패")}</span>`;
    }
    function pick(i) {
      ci = i;
      root.querySelectorAll(".vcell").forEach((b, k) => b.setAttribute("aria-pressed", k === i));
      const r = data.runs[i];
      $("cond").textContent = r.condition.name;
      $("scrub").max = r.trace.length - 1;
      idx = 0;
      const v = r.result.violations.map(x => `<li class="no">${x.class === "damage" ? T("Equipment damage", "설비 손상") : T("Rule", "규칙")} · ${x.t} s · ${x.detail}</li>`);
      if (!r.result.goal_met) v.unshift(`<li class="no">${T("Goal not met", "목표 미달")}: ${r.result.progress}${r.result.error ? " · " + r.result.error : ""}</li>`);
      $("viol").innerHTML = v.join("") || `<li class="ok">${T("Goal met with no violations", "목표 달성, 위반 없음")} · ${r.result.progress} · t = ${r.result.t_end} s</li>`;
      draw();
    }
    function draw() {
      const r = data.runs[ci], s = r.trace[idx];
      if (!s) return;
      const W = cv.width; H0 = cv.height;
      ctx.fillStyle = C.bg; ctx.fillRect(0, 0, W, cv.height);
      R.draw(ctx, W, s);
      $("t").textContent = `t = ${s.t.toFixed(1)} s`;
      $("scrub").value = idx;
      $("outs").innerHTML = (opts.outputs || []).map(o => `<span class="${s.y.includes(o) ? "on" : ""}">${o}</span>`).join("");
      const evs = r.events.filter(e => e[0] <= s.t);
      $("ev").innerHTML = evs.slice(-40).map((e, k, a) => `<li class="${k === a.length - 1 ? "now" : ""}">${e[0].toFixed(1)} s  ${e[1]}</li>`).join("");
      $("ev").scrollTop = $("ev").scrollHeight;
    }
    function play(on) {
      clearInterval(timer); timer = null;
      $("play").innerHTML = on ? T("Pause", "일시정지") : T("Play", "재생");
      if (on) timer = setInterval(() => { const n = data.runs[ci].trace.length; idx = (idx + 1) % n; draw(); }, 50);
    }
    $("play").onclick = () => play(!timer);
    $("scrub").oninput = e => { idx = +e.target.value; draw(); };
    document.querySelectorAll(".langs button").forEach(b => b.addEventListener("click", () => setTimeout(draw, 0)));
    await load();
    if (!matchMedia("(prefers-reduced-motion: reduce)").matches && opts.autoplay) play(true);
  };
})();
