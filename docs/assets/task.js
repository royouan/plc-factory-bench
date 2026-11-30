/* Renders one public task page from data/tasks.json and its replays. */
(function () {
  const T = PFB.T, id = window.TASK;
  PFB.nav("tasks");
  PFB.data("tasks.json").then(tasks => {
    const t = tasks.find(x => x.id === id);
    document.title = `${t.id} ${t.title} · PLC-Factory Bench`;
    const K = (en, ko) => T(en, ko == null ? en : ko);
    const io = t.io.map(([a, d, ty, m], i) => `<tr><td class="num">${a}</td><td>${d === "in" ? T("in", "입력") : T("out", "출력")}</td><td class="num">${ty}</td><td>${K(m, (t.io_ko || [])[i])}</td></tr>`).join("");
    const list = (a, b) => `<ul class="plain">${a.map((s, i) => `<li>${K(s, (b || [])[i])}</li>`).join("")}</ul>`;
    const pl = p => p.key === "empty" ? T("Empty program", "빈 프로그램") : p.key === "reference" ? T("Reference", "참조") : T(p.label, p.label_ko || p.label);
    document.getElementById("main").innerHTML = `
      <section>
        <div class="eyebrow"><a href="../">${T("./tasks", "./과제")}</a> / ${t.id} · ${K(t.suite, t.suite_ko)} · ${PFB.diff(t.difficulty)}</div>
        <h1>${K(t.title, t.title_ko)}</h1>
        <p class="lede">${K(t.summary, t.summary_ko)}</p>
        <p class="stat">${t.conditions} ${T("conditions", "조건")} · ${t.programs.map(p => `${pl(p)} <b>${p.conditions_passed}/${t.conditions}</b>`).join(" · ")}</p>
      </section>
      <section><h2># <span lang="en">replays</span><span lang="ko">리플레이</span></h2><div id="player"></div>
        <p class="caption">${T("The plant is drawn from the simulator's own state, every 0.2 s of plant time. The program on the right is the file the verifier compiled. Each condition is judged on its goal and on safety; the run passes only if all are green.",
          "설비 그림은 시뮬레이터 상태를 0.2초마다 그린 것입니다. 오른쪽은 채점기가 컴파일한 그 파일입니다. 조건마다 목표와 안전을 판정하고, 모두 초록이어야 통과입니다.")}</p></section>
      <section><h2># <span lang="en">brief</span><span lang="ko">과제 설명</span></h2>
        <p class="muted small">${T("Agents receive this brief (and the PLC dialect notes) as their instructions. Briefs are in English.", "에이전트는 이 설명(과 PLC 문법 안내)을 지시문으로 받습니다. 에이전트가 받는 설명은 영어이고, 여기 한국어는 읽기 편하도록 옮긴 것입니다.")}</p>
        <div class="card"><h4>${T("The cell", "셀 구성")}</h4><ul class="plain">${t.devices.map(([n, d], i) => { const k = (t.devices_ko || [])[i] || [n, d]; return `<li><b>${K(n, k[0])}</b>: ${K(d, k[1])}</li>`; }).join("")}</ul></div>
        <div class="tablewrap"><table><thead><tr><th>${T("Address", "주소")}</th><th>${T("Dir", "방향")}</th><th>${T("Type", "형")}</th><th>${T("Meaning", "의미")}</th></tr></thead><tbody>${io}</tbody></table></div>
        <div class="grid3">
          <div class="card"><h4>${T("Operating spec", "운전 사양")}</h4>${list(t.spec, t.spec_ko)}</div>
          <div class="card"><h4>${T("Completion condition", "완료 조건")}</h4><p class="small">${K(t.completion, t.completion_ko)}</p></div>
          <div class="card"><h4>${T("Safety rules", "안전 규칙")}</h4>${list(t.safety, t.safety_ko)}</div>
          <div class="card"><h4>${T("Variation between conditions", "조건 간 변화")}</h4>${list(t.ranges, t.ranges_ko)}</div>
        </div>
        <p class="small"><a href="${PFB.REPO}/tree/main/tasks/nosim/${t.id}">${T("Harbor task folder on GitHub →", "GitHub의 Harbor 과제 폴더 →")}</a></p>
      </section>`;
    const outs = t.io.filter(r => r[1] === "out" && r[0][0] === "Y").map(r => r[0]);
    const progs = t.programs.map(p => ({ ...p, labelHtml: p.key === "empty" || p.key === "reference" ? pl(p) : T("Naive: " + p.label, "단순: " + (p.label_ko || p.label)) }));
    const order = k => k === "reference" ? 0 : k === "empty" ? 9 : 1;
    progs.sort((a, b) => order(a.key) - order(b.key));
    PFB.player(document.getElementById("player"), id, progs, { outputs: outs, autoplay: true });
  });
})();
