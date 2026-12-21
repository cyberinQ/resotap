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
