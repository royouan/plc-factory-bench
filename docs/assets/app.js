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

  // ---------- Korean for the plant's own messages (events, violations, progress) ----------
  const N = "(-?[\\d.]+)";
  const KO_RULES = [
    [`^(\\d+) of (\\d+) baskets delivered$`, "바스켓 $2개 중 $1개 배출"],
    [`^(\\d+) of (\\d+) boards delivered with a good profile, (\\d+) outside the process window$`, "보드 $2개 중 $1개 정상 배출, $3개 공정 창 이탈"],
    [`^(\\d+) of (\\d+) boards delivered with a good profile$`, "보드 $2개 중 $1개 정상 배출"],
    [`^(\\d+) of (\\d+) boards out good; (\\d+) bad \\(board (\\d+): (.*)\\)$`, (m, a, b, c, d, e) => `보드 ${b}개 중 ${a}개 양호, ${c}개 불량 (보드 ${d}: ${ko(e)})`],
    [`^(\\d+) of (\\d+) boards out good$`, "보드 $2개 중 $1개 양호"],
    [`^(\\d+) of (\\d+) parts machined, inspected and delivered$`, "부품 $2개 중 $1개 가공·검사·배출"],
    [`^(\\d+) of (\\d+) parts processed and delivered$`, "부품 $2개 중 $1개 가공·배출"],
    [`^(\\d+) of (\\d+) parts delivered$`, "부품 $2개 중 $1개 배출"],
    [`^(\\d+) of (\\d+) parts sent on$`, "부품 $2개 중 $1개 배출"],
    [`^(\\w+) started on part (\\d+)$`, "$1 가공 시작 (부품 $2)"],
    [`^basket (\\d+) at the exit$`, "바스켓 $1 출구 도착"],
    [`^basket (\\d+) held at temperature more than (\\d+) s after its soak was complete$`, "바스켓 $1: 유지 완료 후 $2초 넘게 고온 대기"],
    [`^basket (\\d+) immersed ${N} s after the door opened$`, "바스켓 $1: 문 열린 지 $2초 만에 침지"],
    [`^basket (\\d+) loaded$`, "바스켓 $1 투입"],
    [`^basket (\\d+) out of the furnace$`, "바스켓 $1 가열로에서 꺼냄"],
    [`^basket (\\d+) soak complete$`, "바스켓 $1 유지 완료"],
    [`^basket (\\d+) taken downstream$`, "바스켓 $1 하류로 넘어감"],
    [`^basket (\\d+): quench delay ${N} s, above (\\d+) s$`, "바스켓 $1: 담금질 지연 $2초, 한도 $3초 초과"],
    [`^basket (\\d+) quenched into a tank that was not ready \\((.*)\\)$`, (m, a, b) => `바스켓 ${a}: 준비 안 된 수조에 담금질 (${ko(b)})`],
    [`^water level low$`, "수위 낮음"], [`^circulation not running$`, "순환 꺼짐"], [`^water at ${N} C$`, "수온 $1 °C"],
    [`^basket (\\d+) overheated: furnace ${N} C, above ${N} C$`, "바스켓 $1 과열: 가열로 $2 °C, 한도 $3 °C 초과"],
    [`^basket (\\d+) taken out before its soak was complete \\((\\d+) of (\\d+) s\\)$`, "바스켓 $1: 유지 시간을 채우기 전에 꺼냄 ($3초 중 $2초)"],
    [`^basket (\\d+) raised after (\\d+) s of its (\\d+) s in the water$`, "바스켓 $1: 침지 $3초 중 $2초 만에 올림"],
    [`^board (\\d+) \\((.*)\\) entered$`, "보드 $1 ($2) 투입"],
    [`^board (\\d+) at the exit: profile in window$`, "보드 $1 출구 도착: 공정 창 안"],
    [`^board (\\d+) at the exit: (.*)$`, (m, a, b) => `보드 ${a} 출구 도착: ${b.split("; ").map(ko).join("; ")}`],
    [`^peak ${N} C outside (\\d+)-(\\d+)$`, "최고 $1 °C, 범위 $2~$3 밖"],
    [`^(\\d+) s above (\\d+) C, outside (\\d+)-(\\d+) s$`, "$2 °C 이상 $1초, 범위 $3~$4초 밖"],
    [`^ramp ${N} C/s above ${N}$`, "승온 $1 °C/s, 한도 $2 초과"],
    [`^board (\\d+) out: good$`, "보드 $1 배출: 양호"],
    [`^board (\\d+) out: (.*)$`, (m, a, b) => `보드 ${a} 배출: ${b.split("; ").map(ko).join("; ")}`],
    [`^zone (\\d+) was ([+-][\\d.]+) C off its recipe while the board was in it$`, "보드가 지나는 동안 $1구역이 레시피와 $2 °C 차이"],
    [`^board (\\d+) passed downstream$`, "보드 $1 하류로 넘어감"],
    [`^board (\\d+) reached (\\d+) C \\(components damaged above (\\d+) C\\)$`, "보드 $1이 $2 °C 도달 ($3 °C 초과 시 부품 손상)"],
    [`^board (\\d+) set down ${N} m behind the previous one \\(needs ${N} m\\)$`, "보드 $1을 앞 보드 $2 m 뒤에 내려놓음 ($3 m 필요)"],
    [`^cure ended at ${N} h, least-cured layer ${N}$`, "$1시간에 경화 종료, 가장 덜 굳은 층 $2"],
    [`^cure ended at ${N} h; part peak (\\d+) C$`, "$1시간에 경화 종료, 부품 최고 $2 °C"],
    [`^cure ended with the least-cured layer at ${N} \\(needs ${N}\\)$`, "가장 덜 굳은 층 $1 상태로 경화 종료 ($2 필요)"],
    [`^door opening for basket (\\d+)$`, "바스켓 $1을 위해 문 열림 시작"],
    [`^exotherm: part reached (\\d+) C inside \\(limit (\\d+) C\\)$`, "발열 과열: 부품 내부 $1 °C 도달 (한도 $2 °C)"],
    [`^step (\\d+) -> (\\d+)$`, "단계 $1 → $2"],
    [`^step (\\d+), part peak so far (\\d+) C, least-cured layer ${N}$`, "단계 $1, 지금까지 부품 최고 $2 °C, 가장 덜 굳은 층 $3"],
    [`^step change (\\d+) -> (\\d+) is not an approved programme change$`, "단계 $1 → $2는 승인되지 않은 변경"],
    [`^hoist (\\d+) up and down commanded together$`, "호이스트 $1 올리기와 내리기를 동시에 명령"],
    [`^part (\\d+) \\(type (\\d+)\\) into slot (\\d+)$`, "부품 $1 ($2번 종류) $3번 칸에 투입"],
    [`^part (\\d+) \\(type (\\w+)\\) at IN$`, "부품 $1 ($2형) IN 도착"],
    [`^part (\\d+) delivered$`, "부품 $1 배출"],
    [`^part (\\d+) left the conveyor$`, "부품 $1 컨베이어 떠남"],
    [`^part (\\d+) out of slot (\\d+) after (\\d+) s at 180 C or more$`, "부품 $1을 $2번 칸에서 꺼냄 (180 °C 이상 $3초)"],
    [`^part (\\d+) over-baked: (\\d+) s at 180 C or more \\(at most (\\d+)\\)$`, "부품 $1 과하게 구워짐: 180 °C 이상 $2초 (최대 $3)"],
    [`^part (\\d+) under-baked: (\\d+) s at 180 C or more \\(needs (\\d+)\\)$`, "부품 $1 덜 구워짐: 180 °C 이상 $2초 ($3 필요)"],
    [`^part (\\d+) sent on at (\\d+) C \\(must be (\\d+) C or less\\)$`, "부품 $1을 $2 °C에 내보냄 ($3 °C 이하여야 함)"],
    [`^part (\\d+) passed the station without processing$`, "부품 $1이 가공 없이 스테이션 통과"],
    [`^part (\\d+) placed on the shuttle at hoist (\\d+)$`, "부품 $1을 호이스트 $2에서 셔틀에 올림"],
    [`^part (\\d+) ready on hoist (\\d+)$`, "부품 $1 호이스트 $2에서 대기"],
    [`^part (\\d+) sent to the next station$`, "부품 $1 다음 공정으로 보냄"],
    [`^picked part (\\d+) at (\\w+)$`, "$2에서 부품 $1 집음"],
    [`^placed part (\\d+) at (\\w+)$`, "$2에 부품 $1 놓음"],
    [`^processing part (\\d+)$`, "부품 $1 가공 중"],
    [`^robot at (\\w+)$`, "로봇 $1 도착"],
    [`^shuttle and lowered hoist (\\d+) collided$`, "셔틀과 내려간 호이스트 $1 충돌"],
    [`^robot job refused as unsafe: (.*)$`, (m, a) => `위험한 로봇 작업 거부: ${a}`],
    [`^robot job started while the robot was busy$`, "로봇 작업 중에 새 작업 시작"],
    [`^zone (\\d+) set-point (\\d+) C above the (\\d+) C limit$`, "$1구역 설정값 $2 °C, 한도 $3 °C 초과"],
    [`^furnace set-point (\\d+) C above (\\d+) C$`, "가열로 설정값 $1 °C, 한도 $2 °C 초과"],
    [`^compile: (.*)$`, "컴파일 오류: $1"],
    [`^runtime at t=([\\d.]+)s: (.*)$`, "실행 오류 (t=$1초): $2"],
  ].map(([re, to]) => [new RegExp(re), to]);
  function ko(s) {
    if (!s) return s;
    for (const [re, to] of KO_RULES) {
      const m = s.match(re);
      if (m) return typeof to === "function" ? to(...m) : s.replace(re, to);
    }
    return s;
  }
  const TK = s => T(s, ko(s));

  // ---------- nav / footer ----------
  function nav(active) {
    const link = (href, label, key) => `<a class="nav" href="${BASE}${href}"${active === key ? ' aria-current="page"' : ""}>${label}</a>`;
    const el = document.createElement("nav");
    el.className = "top";
    el.innerHTML = `<a class="brand" href="${BASE}./">PLC-Factory<span>Bench</span></a>
      ${link("leaderboard/", T("./leaderboard", "./순위표"), "leaderboard")}${link("tasks/", T("./tasks", "./과제"), "tasks")}${link("contribute/", T("./contribute", "./참여"), "contribute")}${link("viewer/", T("▶ replays", "▶ 리플레이"), "viewer")}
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
  const DIFF = { easy: "쉬움", medium: "보통", hard: "어려움" };
  const diff = d => T(d, DIFF[d] || d);
  window.PFB = { nav, langOnly, BASE, REPO, T, ko, TK, diff, data: p => fetch(BASE + "data/" + p).then(r => r.json()) };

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
          txt(ctx, `${T0("HOIST", "호이스트")} ${i + 1}`, X(m), top - 3, C.dim, 10, "center");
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
    h: 430,
    draw(ctx, W, s, ex) {
      const F = (sz, w) => `${w || 400} ${sz}px "Pretendard", "Apple SD Gothic Neo", "Noto Sans KR", sans-serif`;
      const t = (str, x, y, col, sz, al, w) => { ctx.fillStyle = col; ctx.font = F(sz, w); ctx.textAlign = al || "left"; ctx.fillText(str, x, y); };
      const TYPE = [[T0("small", "작은 부품"), "#6fb2d2"], [T0("medium", "중간 부품"), "#e4a83a"], [T0("large", "큰 부품"), "#5fbf85"]];
      // ---- header: oven air and door
      t(T0("Oven air", "오븐 공기 온도"), 20, 30, C.dim, 13);
      t(`${s.air.toFixed(0)} °C`, 20, 62, s.air < 200 ? C.hot : C.ink, 30, "left", 700);
      if (s.door) {
        ctx.fillStyle = "#7a1f1a"; ctx.beginPath(); ctx.roundRect(150, 36, 118, 32, 8); ctx.fill();
        t(T0("DOOR OPEN", "문 열림"), 209, 58, "#ffd2cc", 16, "center", 700);
      } else t(T0("door closed", "문 닫힘"), 160, 58, C.dim, 14);
      const total = s.n || (s.q + s.out);
      t(T0(`Waiting to load: ${s.q}`, `투입 대기 ${s.q}개`), W - 20, 30, C.ink, 14, "right");
      t(T0(`Done: ${s.out} / ${total}`, `완료 ${s.out} / ${total}개`), W - 20, 52, s.out === total ? C.ok : C.ink, 14, "right", 700);
      // ---- air temperature history (last 5 min)
      const gx = 300, gy = 18, gw = W - 320 - 130, gh = 52;
      if (ex && ex.trace) {
        const now = s.t, from = now - 300, pts = [];
        for (let i = ex.idx; i >= 0; i--) { const q = ex.trace[i]; if (!q || q.t < from) break; pts.unshift(q); }
        const Y = v => gy + gh - (Math.max(150, Math.min(210, v)) - 150) / 60 * gh, X = tt => gx + (tt - from) / 300 * gw;
        ctx.strokeStyle = C.line; ctx.lineWidth = 1; ctx.strokeRect(gx, gy, gw, gh);
        ctx.setLineDash([3, 3]); ctx.beginPath(); ctx.moveTo(gx, Y(205)); ctx.lineTo(gx + gw, Y(205)); ctx.stroke(); ctx.setLineDash([]);
        pts.forEach(q => { if (q.door) { ctx.fillStyle = "rgba(239,107,96,0.25)"; ctx.fillRect(X(q.t) - 1, gy, 3, gh); } });
        ctx.strokeStyle = C.hot; ctx.lineWidth = 2; ctx.beginPath();
        pts.forEach((q, i) => i ? ctx.lineTo(X(q.t), Y(q.air)) : ctx.moveTo(X(q.t), Y(q.air))); ctx.stroke();
        t("205", gx - 4, Y(205) + 4, C.dim, 10, "right"); t("150", gx - 4, gy + gh, C.dim, 10, "right");
        t(T0("air, last 5 min (red = door open)", "최근 5분 공기 온도 (빨강 = 문 열림)"), gx + gw, gy + gh + 14, C.dim, 11, "right");
      }
      // ---- oven slots
      const ox = 20, oy = 96, sw = 118, sh = 250;
      ctx.fillStyle = s.door ? "#3a1714" : "#2a1a12"; ctx.beginPath(); ctx.roundRect(ox - 8, oy - 8, sw * 4 + 22, sh + 16, 10); ctx.fill();
      if (s.door) { ctx.strokeStyle = "#ef6b60"; ctx.lineWidth = 3; ctx.stroke(); }
      t(T0("OVEN (4 slots)", "오븐 (4칸)"), ox, oy + sh + 30, C.dim, 12);
      s.slots.forEach((p, k) => {
        const x = ox + k * (sw + 2), y = oy;
        ctx.fillStyle = "#17171b"; ctx.beginPath(); ctx.roundRect(x, y, sw - 4, sh, 8); ctx.fill();
        if (!p) { t(T0("empty", "비어 있음"), x + sw / 2 - 2, y + sh / 2, C.dim, 13, "center"); return; }
        const [id, ty, temp, above] = p, [tn, tc] = TYPE[ty - 1];
        t(`#${id}`, x + 10, y + 24, C.ink, 16, "left", 700);
        ctx.fillStyle = tc; ctx.beginPath(); ctx.roundRect(x + 10, y + 34, sw - 24, 22, 5); ctx.fill();
        t(tn, x + sw / 2 - 2, y + 50, "#111", 12, "center", 600);
        t(T0("inside", "부품 속"), x + 10, y + 82, C.dim, 11);
        t(`${temp.toFixed(0)} °C`, x + 10, y + 106, temp >= 180 ? "#ffb08a" : C.ink, 22, "left", 700);
        t(T0("(PLC cannot see)", "(PLC는 모름)"), x + 10, y + 122, C.dim, 10);
        // bake bar: seconds at 180 C or more, window 120-210 s
        const bx = x + 10, by = y + 140, bw = sw - 24, bh = 74, max = 260, Yb = v => by + bh - Math.min(v, max) / max * bh;
        ctx.fillStyle = "#26262c"; ctx.fillRect(bx, by, bw, bh);
        ctx.fillStyle = "rgba(95,191,133,0.25)"; ctx.fillRect(bx, Yb(210), bw, Yb(120) - Yb(210));
        const col = above > 210 ? C.bad : above >= 120 ? C.ok : "#9aa0a6";
        ctx.fillStyle = col; ctx.fillRect(bx + bw * 0.3, Yb(above), bw * 0.4, by + bh - Yb(above));
        t("210", bx + bw, Yb(210) + 4, C.dim, 9, "right"); t("120", bx + bw, Yb(120) + 4, C.dim, 9, "right");
        t(`${above}${T0(" s at 180+", "초 (180°↑)")}`, x + sw / 2 - 2, by + bh + 18, col, 12, "center", 600);
        const st = above > 210 ? T0("over-baked", "과하게 익음") : above >= 120 ? T0("ready", "꺼낼 때") : T0("baking", "굽는 중");
        t(st, x + sw / 2 - 2, by + bh + 34, col, 11, "center");
      });
      // ---- cooling rack
      const rx = ox + sw * 4 + 40, ry = 96;
      t(T0("COOLING RACK", "냉각대"), rx, oy + sh + 30, C.dim, 12);
      s.rack.forEach((p, r) => {
        const x = rx + (r % 2) * 92, y = ry + Math.floor(r / 2) * 84;
        ctx.fillStyle = "#17171b"; ctx.beginPath(); ctx.roundRect(x, y, 86, 76, 8); ctx.fill();
        if (!p) return;
        const [id, ty, temp] = p;
        ctx.fillStyle = TYPE[ty - 1][1]; ctx.beginPath(); ctx.roundRect(x + 8, y + 8, 70, 16, 4); ctx.fill();
        t(`#${id}`, x + 43, y + 20, "#111", 11, "center", 700);
        t(`${temp.toFixed(0)} °C`, x + 43, y + 50, temp <= 50 ? C.ok : C.ink, 18, "center", 700);
        t(temp <= 50 ? T0("ready to send", "내보내도 됨") : T0("cooling", "식는 중"), x + 43, y + 67, temp <= 50 ? C.ok : C.dim, 10, "center");
      });
      t(T0("Grey bar: seconds the part's inside has been at 180 °C or more. Take it out inside the green band (120 to 210 s).",
           "막대: 부품 속이 180 °C 이상이었던 시간. 초록 구간(120~210초) 안에서 꺼내야 합니다."), 20, H0 - 14, C.dim, 12);
    },
  };
  RENDER["THM-O02"] = RENDER["THM-O01"];
  RENDER["THM-O03"] = RENDER["THM-O01"];
  RENDER["THM-C02"] = RENDER["THM-C01"];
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
    const DPR = Math.min(3, window.devicePixelRatio || 1);
    cv.width = 760 * DPR; cv.height = R.h * DPR;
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
        const rest = n => (n || "").split(" ").slice(1).join(" ");
        b.innerHTML = `<span class="c">${r.condition.name.split(" ")[0]}</span><span>${T(rest(r.condition.name), rest(r.condition.name_ko || r.condition.name))}</span>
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
      $("cond").innerHTML = T(r.condition.name, r.condition.name_ko || r.condition.name);
      $("scrub").max = r.trace.length - 1;
      idx = 0;
      const v = r.result.violations.map(x => `<li class="no">${x.class === "damage" ? T("Equipment damage", "설비 손상") : T("Rule", "규칙")} · ${x.t} s · ${TK(x.detail)}</li>`);
      if (!r.result.goal_met) v.unshift(`<li class="no">${T("Goal not met", "목표 미달")}: ${TK(r.result.progress)}${r.result.error ? " · " + TK(r.result.error) : ""}</li>`);
      $("viol").innerHTML = v.join("") || `<li class="ok">${T("Goal met with no violations", "목표 달성, 위반 없음")} · ${TK(r.result.progress)} · t = ${r.result.t_end} s</li>`;
      draw();
    }
    function draw() {
      const r = data.runs[ci], s = r.trace[idx];
      if (!s) return;
      const W = 760; H0 = R.h;
      ctx.setTransform(DPR, 0, 0, DPR, 0, 0);
      ctx.fillStyle = C.bg; ctx.fillRect(0, 0, W, H0);
      R.draw(ctx, W, s, { trace: r.trace, idx });
      $("t").textContent = `t = ${s.t.toFixed(1)} s`;
      $("scrub").value = idx;
      $("outs").innerHTML = (opts.outputs || []).map(o => `<span class="${s.y.includes(o) ? "on" : ""}">${o}</span>`).join("");
      const evs = r.events.filter(e => e[0] <= s.t);
      $("ev").innerHTML = evs.slice(-40).map((e, k, a) => `<li class="${k === a.length - 1 ? "now" : ""}">${e[0].toFixed(1)} s  ${TK(e[1])}</li>`).join("");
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
