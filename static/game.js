/* Carol or Chaos — game loop. No framework; the state fits in a stocking. */

const els = {
  verse: document.getElementById("verse"),
  real: document.getElementById("btn-real"),
  chaos: document.getElementById("btn-chaos"),
  reveal: document.getElementById("reveal"),
  verdict: document.getElementById("verdict"),
  attribution: document.getElementById("attribution"),
  next: document.getElementById("btn-next"),
  share: document.getElementById("btn-share"),
  score: document.getElementById("score"),
  streak: document.getElementById("streak"),
  best: document.getElementById("best"),
  error: document.getElementById("error"),
};

const state = {
  round: null,
  score: 0,
  streak: 0,
  best: Number(localStorage.getItem("coc-best") || 0),
};

function renderScore() {
  els.score.textContent = state.score;
  els.streak.textContent = state.streak;
  els.best.textContent = state.best;
}

async function loadRound() {
  els.verse.classList.add("busy");
  els.error.hidden = true;
  try {
    const res = await fetch("/api/verse");
    if (!res.ok) throw new Error(`status ${res.status}`);
    state.round = await res.json();
    els.verse.textContent = state.round.lines.join("\n");
    els.reveal.hidden = true;
    els.real.disabled = false;
    els.chaos.disabled = false;
  } catch (err) {
    els.error.hidden = false;
    els.verse.textContent = "…";
  } finally {
    els.verse.classList.remove("busy");
  }
}

function guess(saidReal) {
  if (!state.round) return;
  const wasReal = state.round.real;
  const correct = saidReal === wasReal;

  if (correct) {
    state.score += 1;
    state.streak += 1;
    if (state.streak > state.best) {
      state.best = state.streak;
      localStorage.setItem("coc-best", String(state.best));
    }
  } else {
    state.streak = 0;
  }
  renderScore();

  els.verdict.textContent = correct ? "Correct." : "Nope.";
  els.verdict.className = `verdict ${correct ? "correct" : "wrong"}`;

  if (wasReal) {
    els.attribution.textContent = `REAL — "${state.round.title}" (${state.round.book}). Every word genuine.`;
  } else {
    els.attribution.textContent = "CHAOS — assembled word by word by a Lisp-fed Markov chain. No human wrote this.";
  }

  els.real.disabled = true;
  els.chaos.disabled = true;
  els.reveal.hidden = false;
}

els.real.addEventListener("click", () => guess(true));
els.chaos.addEventListener("click", () => guess(false));
els.next.addEventListener("click", loadRound);

els.share.addEventListener("click", async () => {
  const text = `I scored ${state.score} (best streak ${state.best}) on Carol or Chaos — can you tell a real carol from a Lisp's fever dream?`;
  try {
    await navigator.clipboard.writeText(text);
    els.share.textContent = "Copied!";
  } catch {
    els.share.textContent = text.length > 4 ? text.slice(0, 3) + "…" : "…";
  }
  setTimeout(() => (els.share.textContent = "Copy brag"), 1600);
});

/* gentle snow, nine flakes, because restraint is festive too */
(function snow() {
  const host = document.querySelector(".snow");
  const flakes = ["❄", "❅", "✦"];
  for (let i = 0; i < 9; i++) {
    const f = document.createElement("span");
    f.className = "snowflake";
    f.textContent = flakes[i % flakes.length];
    f.style.left = `${(i * 11 + 4) % 100}%`;
    f.style.fontSize = `${10 + (i % 3) * 5}px`;
    f.style.opacity = String(0.35 + (i % 4) * 0.15);
    f.style.animationDuration = `${18 + (i % 5) * 6}s`;
    f.style.animationDelay = `${-i * 4}s`;
    host.appendChild(f);
  }
})();

renderScore();
loadRound();
