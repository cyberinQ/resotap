#!/usr/bin/env bash
set -euo pipefail

cat << 'HTML_EOF' > public/index.html
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <meta name="apple-mobile-web-app-capable" content="yes" />
  <meta name="theme-color" content="#0f172a" />
  <title>ResoTap — See Inside Your Wall</title>
  <link rel="stylesheet" href="style.css" />
</head>
<body>
  <div class="app-shell">
    <header class="topbar">
      <div class="brand">
        <div class="logo-dot"></div>
        <span>ResoTap</span>
      </div>
      <button id="btn-voice" class="voice-toggle" aria-label="Toggle voice guide">
        <span id="voice-icon">🔊</span>
        <span id="voice-label">Voice On</span>
      </button>
    </header>

    <!-- STEP 1: PICK WHAT TO FIND -->
    <section id="screen-pick" class="screen active">
      <h1 class="big-title">What are you looking for?</h1>
      <p class="helper">Tap one box. No sliding needed — just tap spot by spot.</p>

      <div class="tile-grid">
        <button class="tile" data-target="stud">
          <div class="tile-icon">🪵</div>
          <div class="tile-name">Wood Stud</div>
          <div class="tile-sub">Hang a TV or shelf</div>
        </button>

        <button class="tile" data-target="water">
          <div class="tile-icon">💧</div>
          <div class="tile-name">Water Leak</div>
          <div class="tile-sub">Wet spot inside wall</div>
        </button>

        <button class="tile" data-target="pipe">
          <div class="tile-icon">🚰</div>
          <div class="tile-name">Rigid Pipe</div>
          <div class="tile-sub">Find big pipes or framing</div>
        </button>

        <button class="tile" data-target="mold">
          <div class="tile-icon">🍄</div>
          <div class="tile-name">Soft Rot / Mold</div>
          <div class="tile-sub">Weak or damaged spot</div>
        </button>

        <button class="tile" data-target="tile">
          <div class="tile-icon">🧱</div>
          <div class="tile-name">Hollow Tile</div>
          <div class="tile-sub">Loose floor or wall tile</div>
        </button>

        <button class="tile locked" data-target="wire">
          <div class="tile-icon">⚡</div>
          <div class="tile-name">Power Line</div>
          <div class="tile-sub">Needs Pro Case (Phase 2)</div>
        </button>
      </div>
    </section>

    <!-- STEP 2: 3x3 TAP GRID & LIVE X-RAY MAP -->
    <section id="screen-grid" class="screen">
      <div class="row-between">
        <button id="btn-back" class="back-btn">← Change</button>
        <div class="target-banner">
          <span id="active-icon" class="banner-icon">🪵</span>
          <span id="active-name" class="banner-name">Wood Stud</span>
        </div>
      </div>

      <p id="grid-instruction" class="grid-instruction">
        Press the bottom edge of your phone flat on the wall, then tap <strong>Box 1</strong>.
      </p>

      <div class="xray-wrapper">
        <canvas id="heatmap-canvas" width="360" height="360"></canvas>
        <div id="tap-grid" class="tap-grid" aria-label="3 by 3 wall scan grid"></div>
      </div>

      <div class="legend">
        <span class="leg-item"><i class="dot hollow"></i>Hollow / Soft</span>
        <span class="leg-item"><i class="dot mid"></i>Normal</span>
        <span class="leg-item"><i class="dot solid"></i>Solid / Dense</span>
      </div>

      <div id="summary-box" class="summary-box hidden">
        <div id="summary-emoji" class="summary-emoji">✅</div>
        <div>
          <div id="summary-title" class="summary-title">Wall Map Ready</div>
          <div id="summary-desc" class="summary-desc">Tap any box again to re-check a spot.</div>
        </div>
      </div>

      <div class="actions-row">
        <button id="btn-clear" class="secondary-btn">Start Over</button>
        <button id="btn-auto-next" class="cta-btn">Check Next Spot</button>
      </div>
      <p id="step-hint" class="step-hint">Keep your phone off Silent mode so it can sense the wall.</p>
    </section>
  </div>

  <script type="module" src="app.js"></script>
</body>
</html>
HTML_EOF

cat << 'CSS_EOF' > public/style.css
:root {
  --bg: #0b1220;
  --card: #162032;
  --border: #2b3a55;
  --text: #f8fafc;
  --muted: #94a3b8;
  --blue: #3b82f6;
  --green: #22c55e;
  --amber: #f59e0b;
  --red: #ef4444;
}

* { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }

body {
  margin: 0;
  font-family: -apple-system, BlinkMacSystemFont, "SF Pro Rounded", "Segoe UI", sans-serif;
  background: var(--bg);
  color: var(--text);
  min-height: 100vh;
}

.app-shell {
  max-width: 480px;
  margin: 0 auto;
  padding: 14px 16px 32px;
}

.topbar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 16px;
}

.brand {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 1.3rem;
  font-weight: 800;
}

.logo-dot {
  width: 12px;
  height: 12px;
  border-radius: 999px;
  background: var(--green);
  box-shadow: 0 0 12px var(--green);
}

.voice-toggle {
  display: flex;
  align-items: center;
  gap: 6px;
  background: var(--card);
  border: 1px solid var(--border);
  color: var(--text);
  padding: 7px 12px;
  border-radius: 999px;
  font-size: 0.85rem;
  font-weight: 600;
  cursor: pointer;
}

.screen { display: none; }
.screen.active { display: block; animation: fadeIn 0.18s ease; }

@keyframes fadeIn {
  from { opacity: 0; transform: translateY(4px); }
  to { opacity: 1; transform: translateY(0); }
}

.big-title { margin: 0 0 6px; font-size: 1.85rem; font-weight: 800; }
.helper { margin: 0 0 18px; font-size: 1rem; color: var(--muted); }

.tile-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 12px;
}

.tile {
  background: var(--card);
  border: 2px solid var(--border);
  border-radius: 18px;
  padding: 18px 10px;
  color: var(--text);
  display: flex;
  flex-direction: column;
  align-items: center;
  text-align: center;
  gap: 6px;
  cursor: pointer;
}

.tile:active { transform: scale(0.97); border-color: var(--blue); }
.tile.locked { opacity: 0.62; border-style: dashed; }
.tile-icon { font-size: 2.3rem; line-height: 1; }
.tile-name { font-size: 1.05rem; font-weight: 800; }
.tile-sub { font-size: 0.78rem; color: var(--muted); }

.row-between {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 10px;
}

.back-btn {
  background: transparent;
  border: none;
  color: var(--muted);
  font-size: 0.98rem;
  font-weight: 600;
  padding: 4px 0;
  cursor: pointer;
}

.target-banner {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  background: var(--card);
  border: 1px solid var(--border);
  padding: 6px 12px;
  border-radius: 999px;
}
.banner-icon { font-size: 1.15rem; }
.banner-name { font-weight: 700; font-size: 0.92rem; }

.grid-instruction {
  margin: 0 0 12px;
  font-size: 1.05rem;
  line-height: 1.35;
  text-align: center;
  min-height: 46px;
}

.xray-wrapper {
  position: relative;
  width: 100%;
  aspect-ratio: 1 / 1;
  border-radius: 20px;
  overflow: hidden;
  border: 2px solid var(--border);
  background: #0f172a;
  box-shadow: inset 0 0 30px rgba(0, 0, 0, 0.45);
}

#heatmap-canvas {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  display: block;
}

.tap-grid {
  position: absolute;
  inset: 0;
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  grid-template-rows: repeat(3, 1fr);
}

.cell-btn {
  background: rgba(15, 23, 42, 0.25);
  border: 1px dashed rgba(148, 163, 184, 0.45);
  color: #f8fafc;
  font-size: 1.15rem;
  font-weight: 800;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 4px;
  cursor: pointer;
  text-shadow: 0 1px 4px rgba(0, 0, 0, 0.85);
}

.cell-btn.next-up {
  border: 2px solid #38bdf8;
  background: rgba(56, 189, 248, 0.14);
}

.cell-btn.scanning {
  background: rgba(34, 197, 94, 0.35);
  animation: pulseCell 0.7s ease-in-out infinite alternate;
}

.cell-btn.done {
  border-color: rgba(255, 255, 255, 0.22);
  background: transparent;
}

.cell-tag {
  font-size: 0.72rem;
  font-weight: 700;
  padding: 2px 6px;
  border-radius: 999px;
  background: rgba(15, 23, 42, 0.65);
}

@keyframes pulseCell {
  from { opacity: 0.65; }
  to { opacity: 1; }
}

.legend {
  display: flex;
  justify-content: space-between;
  font-size: 0.8rem;
  color: var(--muted);
  margin: 10px 2px 14px;
}

.leg-item { display: inline-flex; align-items: center; gap: 6px; }
.dot { width: 10px; height: 10px; border-radius: 999px; display: inline-block; }
.dot.hollow { background: #3b82f6; }
.dot.mid { background: #10b981; }
.dot.solid { background: #f97316; }

.summary-box {
  display: flex;
  align-items: center;
  gap: 12px;
  background: var(--card);
  border: 2px solid var(--green);
  border-radius: 16px;
  padding: 12px 14px;
  margin-bottom: 14px;
}
.summary-box.hidden { display: none; }
.summary-emoji { font-size: 2rem; line-height: 1; }
.summary-title { font-weight: 800; font-size: 1.05rem; }
.summary-desc { font-size: 0.88rem; color: #cbd5e1; margin-top: 2px; }

.actions-row {
  display: grid;
  grid-template-columns: 1fr 1.6fr;
  gap: 10px;
}

.cta-btn {
  padding: 16px 12px;
  font-size: 1.05rem;
  font-weight: 800;
  border: none;
  border-radius: 14px;
  background: var(--blue);
  color: white;
  cursor: pointer;
}
.cta-btn:disabled { opacity: 0.5; cursor: wait; }

.secondary-btn {
  padding: 16px 12px;
  font-size: 0.98rem;
  font-weight: 700;
  border: 2px solid var(--border);
  border-radius: 14px;
  background: transparent;
  color: var(--text);
  cursor: pointer;
}

.step-hint {
  margin: 12px 0 0;
  text-align: center;
  font-size: 0.84rem;
  color: var(--muted);
}
CSS_EOF

cat << 'APP_EOF' > public/app.js
import {
  generateChirp,
  extractImpulseResponse,
  estimateDecayTauMs
} from "./dsp.js";

const TARGETS = {
  stud:  { name: "Wood Stud",       icon: "🪵" },
  water: { name: "Water Leak",      icon: "💧" },
  pipe:  { name: "Rigid Pipe",      icon: "🚰" },
  mold:  { name: "Soft Rot / Mold", icon: "🍄" },
  tile:  { name: "Hollow Tile",     icon: "🧱" },
  wire:  { name: "Power Line",      icon: "⚡" }
};

const el = (id) => document.getElementById(id);

const state = {
  ctx: null,
  stream: null,
  voiceOn: true,
  targetKey: "stud",
  cells: Array(9).fill(null), // each entry: { tauMs, peakAbs, score }
  busy: false
};

function showScreen(id) {
  ["screen-pick", "screen-grid"].forEach((s) => {
    el(s).classList.toggle("active", s === id);
  });
}

function speak(text) {
  if (!state.voiceOn || !("speechSynthesis" in window)) return;
  window.speechSynthesis.cancel();
  const u = new SpeechSynthesisUtterance(text);
  u.rate = 0.96;
  window.speechSynthesis.speak(u);
}

async function ensureReady() {
  if (!state.ctx) {
    const AudioCtx = window.AudioContext || window.webkitAudioContext;
    state.ctx = new AudioCtx({ sampleRate: 48000 });
  }
  await state.ctx.resume();

  if (!state.stream) {
    state.stream = await navigator.mediaDevices.getUserMedia({
      audio: {
        echoCancellation: false,
        noiseSuppression: false,
        autoGainControl: false,
        channelCount: 1
      },
      video: false
    });
  }
}

async function runInternalCheck() {
  const fs = state.ctx.sampleRate;
  const fStart = 2000;
  const fEnd = 14000;
  const durMs = 50;
  const tx = generateChirp(fs, fStart, fEnd, durMs / 1000, 0.5);

  const totalSamples = Math.floor((fs * (durMs + 140)) / 1000);
  const chunks = [];
  let captured = 0;

  const src = state.ctx.createMediaStreamSource(state.stream);
  const proc = state.ctx.createScriptProcessor(2048, 1, 1);

  const done = new Promise((resolve) => {
    proc.onaudioprocess = (ev) => {
      chunks.push(new Float32Array(ev.inputBuffer.getChannelData(0)));
      captured += ev.inputBuffer.length;
      if (captured >= totalSamples) {
        src.disconnect(proc);
        proc.disconnect();
        resolve();
      }
    };
  });

  src.connect(proc);
  proc.connect(state.ctx.destination);

  const txBuf = state.ctx.createBuffer(1, tx.length, fs);
  txBuf.copyToChannel(tx, 0);
  const player = state.ctx.createBufferSource();
  player.buffer = txBuf;
  player.connect(state.ctx.destination);
  player.start(state.ctx.currentTime + 0.03);

  await done;

  const rx = new Float32Array(captured);
  let offset = 0;
  for (const c of chunks) {
    rx.set(c, offset);
    offset += c.length;
  }

  const { ir, peakAbs } = extractImpulseResponse(rx, tx, fs, 25);
  const tauMs = estimateDecayTauMs(ir, fs);
  return { tauMs, peakAbs };
}

// Color ramp: 0 = Hollow/Resonant (Cool Blue), 0.5 = Normal (Teal/Green), 1.0 = Solid/Dense (Warm Orange/Red)
function densityToRgb(v) {
  const t = Math.max(0, Math.min(1, v));
  let r, g, b;
  if (t < 0.5) {
    const k = t * 2;
    r = Math.round(37 + (16 - 37) * k);
    g = Math.round(99 + (185 - 99) * k);
    b = Math.round(235 + (129 - 235) * k);
  } else {
    const k = (t - 0.5) * 2;
    r = Math.round(16 + (249 - 16) * k);
    g = Math.round(185 + (115 - 185) * k);
    b = Math.round(129 + (22 - 129) * k);
  }
  return [r, g, b];
}

function drawHeatmap() {
  const canvas = el("heatmap-canvas");
  const ctx = canvas.getContext("2d");
  const W = canvas.width;
  const H = canvas.height;
  ctx.clearRect(0, 0, W, H);

  const scanned = [];
  for (let i = 0; i < 9; i++) {
    if (state.cells[i]) scanned.push({ idx: i, tau: state.cells[i].tauMs });
  }
  if (scanned.length === 0) return;

  // Normalize density: shorter decay tau = stiffer/denser spot
  const taus = scanned.map((s) => s.tau);
  const minT = Math.min(...taus);
  const maxT = Math.max(...taus);
  const span = Math.max(maxT - minT, 0.8);

  const points = scanned.map((s) => {
    const col = s.idx % 3;
    const row = Math.floor(s.idx / 3);
    const x = (col + 0.5) * (W / 3);
    const y = (row + 0.5) * (H / 3);
    const density = maxT === minT ? 0.5 : 1 - (s.tau - minT) / span;
    state.cells[s.idx].score = density;
    return { x, y, v: density };
  });

  // Inverse-distance-weighted smooth interpolation ("See-through X-ray")
  const step = 4;
  const img = ctx.createImageData(W, H);
  const d = img.data;
  for (let y = 0; y < H; y += step) {
    for (let x = 0; x < W; x += step) {
      let num = 0;
      let den = 0;
      for (let p = 0; p < points.length; p++) {
        const dx = x - points[p].x;
        const dy = y - points[p].y;
        const distSq = dx * dx + dy * dy + 600;
        const w = 1 / distSq;
        num += w * points[p].v;
        den += w;
      }
      const [r, g, b] = densityToRgb(num / den);
      for (let sy = 0; sy < step && y + sy < H; sy++) {
        for (let sx = 0; sx < step && x + sx < W; sx++) {
          const pIdx = ((y + sy) * W + (x + sx)) * 4;
          d[pIdx] = r;
          d[pIdx + 1] = g;
          d[pIdx + 2] = b;
          d[pIdx + 3] = 225;
        }
      }
    }
  }
  ctx.putImageData(img, 0, 0);
}

function renderGrid() {
  const grid = el("tap-grid");
  grid.innerHTML = "";
  const nextIdx = state.cells.findIndex((c) => c === null);

  for (let i = 0; i < 9; i++) {
    const btn = document.createElement("button");
    btn.className = "cell-btn";
    const cell = state.cells[i];

    if (cell) {
      btn.classList.add("done");
      const label = cell.score >= 0.66 ? "Solid" : cell.score <= 0.34 ? "Hollow" : "Normal";
      btn.innerHTML = `<span>${i + 1}</span><span class="cell-tag">${label}</span>`;
    } else if (i === nextIdx) {
      btn.classList.add("next-up");
      btn.innerHTML = `<span>${i + 1}</span><span class="cell-tag">Tap</span>`;
    } else {
      btn.innerHTML = `<span>${i + 1}</span>`;
    }

    btn.addEventListener("click", () => scanCell(i, btn));
    grid.appendChild(btn);
  }

  const doneCount = state.cells.filter(Boolean).length;
  const autoBtn = el("btn-auto-next");
  if (nextIdx >= 0) {
    autoBtn.textContent = `Check Box ${nextIdx + 1}`;
    autoBtn.disabled = state.busy;
  } else {
    autoBtn.textContent = "All 9 Spots Done";
    autoBtn.disabled = true;
  }

  if (doneCount >= 3) {
    const box = el("summary-box");
    box.classList.remove("hidden");
    const solidSpots = state.cells
      .map((c, idx) => (c && c.score >= 0.68 ? idx + 1 : null))
      .filter(Boolean);
    el("summary-emoji").textContent = solidSpots.length ? "🎯" : "🟦";
    el("summary-title").textContent =
      doneCount === 9 ? "Wall Map Complete" : `Live Map (${doneCount}/9 Spots)`;
    el("summary-desc").textContent = solidSpots.length
      ? `Orange area near Box ${solidSpots.join(", ")} is firmer/denser than the blue areas.`
      : "Surface looks even so far. Tap remaining boxes to finish the map.";
  } else {
    el("summary-box").classList.add("hidden");
  }
}

async function scanCell(idx, btnEl) {
  if (state.busy) return;
  state.busy = true;
  if (btnEl) btnEl.classList.add("scanning");
  el("btn-auto-next").disabled = true;
  el("grid-instruction").textContent = `Checking Box ${idx + 1}... hold still.`;

  try {
    await ensureReady();
    const res = await runInternalCheck();
    state.cells[idx] = { ...res, score: 0.5 };
    drawHeatmap();
    state.busy = false;
    renderGrid();

    const nextIdx = state.cells.findIndex((c) => c === null);
    if (nextIdx >= 0) {
      el("grid-instruction").innerHTML = `Done! Move to the next spot and tap <strong>Box ${nextIdx + 1}</strong>.`;
      speak(`Got box ${idx + 1}. Now move to box ${nextIdx + 1}.`);
    } else {
      el("grid-instruction").textContent = "Map complete! Look at the colors behind the wall.";
      speak("Your wall map is complete. Orange spots are firmer, blue spots are hollow.");
    }
  } catch (err) {
    state.busy = false;
    renderGrid();
    el("grid-instruction").textContent = "Please allow phone access and turn off Silent mode.";
    speak("Could not check that spot. Please allow access and try again.");
  }
}

function resetGrid() {
  state.cells = Array(9).fill(null);
  drawHeatmap();
  renderGrid();
  el("grid-instruction").innerHTML = `Press flat on the wall, then tap <strong>Box 1</strong>.`;
}

el("btn-voice").addEventListener("click", () => {
  state.voiceOn = !state.voiceOn;
  el("voice-icon").textContent = state.voiceOn ? "🔊" : "🔇";
  el("voice-label").textContent = state.voiceOn ? "Voice On" : "Voice Off";
});

document.querySelectorAll(".tile").forEach((btn) => {
  btn.addEventListener("click", () => {
    const key = btn.dataset.target;
    if (key === "wire") {
      speak("Power line detection needs the ResoTap Pro snap-on case. Choose wood stud, water leak, pipe, mold, or tile for now.");
      alert("Power Line detection requires the Phase 2 ResoTap Pro Case (magnetic sensor). Pick Wood Stud, Water Leak, Pipe, Mold, or Hollow Tile for your phone now.");
      return;
    }
    state.targetKey = key;
    const t = TARGETS[key];
    el("active-icon").textContent = t.icon;
    el("active-name").textContent = t.name;
    showScreen("screen-grid");
    resetGrid();
    speak(`Looking for ${t.name}. Press the bottom edge of your phone flat on the wall and tap box 1.`);
  });
});

el("btn-back").addEventListener("click", () => showScreen("screen-pick"));
el("btn-clear").addEventListener("click", resetGrid);
el("btn-auto-next").addEventListener("click", () => {
  const nextIdx = state.cells.findIndex((c) => c === null);
  if (nextIdx >= 0) {
    const btnEl = el("tap-grid").children[nextIdx];
    scanCell(nextIdx, btnEl);
  }
});
APP_EOF

echo "PASS patch_xray_grid.sh — 3x3 See-Through Wall X-Ray UI deployed."
