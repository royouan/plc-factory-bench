/* Renders one public task page from data/tasks.json and its replays. */
(function () {
  const T = PFB.T, id = window.TASK;
  PFB.nav("tasks");
  PFB.data("tasks.json").then(tasks => {
    const t = tasks.find(x => x.id === id);
    document.title = `${t.id} ${t.title} · PLC-Factory Bench`;
    const io = t.io.map(([a, d, ty, m]) => `<tr><td class="num">${a}</td><td>${d === "in" ? T("in", "입력") : T("out", "출력")}</td><td class="num">${ty}</td><td>${m}</td></tr>`).join("");
    const list = a => `<ul class="plain">${a.map(s => `<li>${s}</li>`).join("")}</ul>`;
    document.getElementById("main").innerHTML = `
      <section>
        <div class="eyebrow"><a href="../">./tasks</a> / ${t.id} · ${t.suite} · ${t.difficulty}</div>
        <h1>${t.title}</h1>
        <p class="lede">${t.summary}</p>
        <p class="stat">${t.conditions} ${T("conditions", "조건")} · ${t.programs.map(p => `${p.label} <b>${p.conditions_passed}/${t.conditions}</b>`).join(" · ")}</p>
      </section>
      <section><h2># replays</h2><div id="player"></div>
        <p class="caption">${T("The plant is drawn from the simulator's own state, every 0.2 s of plant time. The program on the right is the file the verifier compiled. Each condition is judged on its goal and on safety; the run passes only if all are green.",
          "설비 그림은 시뮬레이터 상태를 0.2초마다 그린 것입니다. 오른쪽은 채점기가 컴파일한 그 파일입니다. 조건마다 목표와 안전을 판정하고, 모두 초록이어야 통과입니다.")}</p></section>
      <section><h2># brief</h2>
        <p class="muted small">${T("Agents receive this brief (and the PLC dialect notes) as their instructions. Briefs are in English.", "에이전트는 이 설명(과 PLC 문법 안내)을 지시문으로 받습니다. 설명은 영어입니다.")}</p>
        <div class="card"><h4>${T("The cell", "셀 구성")}</h4><ul class="plain">${t.devices.map(([n, d]) => `<li><b>${n}</b>: ${d}</li>`).join("")}</ul></div>
        <div class="tablewrap"><table><thead><tr><th>${T("Address", "주소")}</th><th>${T("Dir", "방향")}</th><th>${T("Type", "형")}</th><th>${T("Meaning", "의미")}</th></tr></thead><tbody>${io}</tbody></table></div>
        <div class="grid3">
          <div class="card"><h4>${T("Operating spec", "운전 사양")}</h4>${list(t.spec)}</div>
          <div class="card"><h4>${T("Completion condition", "완료 조건")}</h4><p class="small">${t.completion}</p></div>
          <div class="card"><h4>${T("Safety rules", "안전 규칙")}</h4>${list(t.safety)}</div>
          <div class="card"><h4>${T("Variation between conditions", "조건 간 변화")}</h4>${list(t.ranges)}</div>
        </div>
        <p class="small"><a href="${PFB.REPO}/tree/main/tasks/nosim/${t.id}">${T("Harbor task folder on GitHub →", "GitHub의 Harbor 과제 폴더 →")}</a></p>
      </section>`;
    const outs = t.io.filter(r => r[1] === "out" && r[0][0] === "Y").map(r => r[0]);
    const progs = t.programs.map(p => ({ ...p, labelHtml: p.key === "empty" ? T("Empty program", "빈 프로그램") : p.key === "reference" ? T("Reference", "참조") : T("Naive: " + p.label, "단순: " + p.label) }));
    const order = { reference: 0, naive: 1, empty: 2 };
    progs.sort((a, b) => order[a.key] - order[b.key]);
    PFB.player(document.getElementById("player"), id, progs, { outputs: outs, autoplay: true });
  });
})();
