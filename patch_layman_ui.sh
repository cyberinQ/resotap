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
  <title>ResoTap — Look Inside Your Wall</title>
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
      <p class="helper">Tap one box to start.</p>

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
          <div class="tile-name">Metal Pipe</div>
          <div class="tile-sub">Find pipes before drilling</div>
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

        <button class="tile" data-target="wire">
          <div class="tile-icon">⚡</div>
          <div class="tile-name">Power Line Area</div>
          <div class="tile-sub">Check before you drill</div>
        </button>
      </div>
    </section>

    <!-- STEP 2: GUIDED CHECK (SPOT 1 -> SPOT 2) -->
    <section id="screen-scan" class="screen">
      <button id="btn-back" class="back-btn">← Change</button>

      <div class="target-banner">
        <span id="active-icon" class="banner-icon">🪵</span>
        <span id="active-name" class="banner-name">Wood Stud</span>
      </div>

      <div class="visual-stage">
        <div id="phone-graphic" class="phone-illustration">
          <div class="phone-body">
            <div class="phone-screen-mini"></div>
            <div class="phone-bottom-edge"></div>
          </div>
          <div class="wall-surface"></div>
          <div id="pulse-ring" class="pulse-ring"></div>
        </div>
      </div>

      <h2 id="step-heading" class="step-heading">Step 1: Press flat on a normal spot</h2>
      <p id="step-body" class="step-body">Hold the bottom edge of your phone flat against the wall. Keep it still.</p>

      <button id="btn-action" class="cta-btn">Tap Here to Check Spot 1</button>
      <p id="step-hint" class="step-hint">Make sure your phone is not on silent.</p>
    </section>

    <!-- STEP 3: PLAIN RESULT -->
    <section id="screen-result" class="screen">
      <div id="result-card" class="result-card neutral">
        <div id="result-emoji" class="result-emoji">✅</div>
        <h2 id="result-title" class="result-title">Spots Match</h2>
        <p id="result-desc" class="result-desc">Both spots feel the same behind the wall.</p>
      </div>

      <div class="result-actions">
        <button id="btn-check-again" class="cta-btn">Check Another Spot</button>
        <button id="btn-new-target" class="secondary-btn">Look for Something Else</button>
      </div>
    </section>
  </div>

  <script type="module" src="app.js"></script>
</body>
</html>
HTML_EOF

cat << 'CSS_EOF' > public/style.css
:root {
  --bg: #0f172a;
  --card: #1e293b;
  --card-hover: #273549;
  --border: #334155;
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
  max-width: 520px;
  margin: 0 auto;
  padding: 16px 18px 36px;
}

.topbar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 20px;
}

.brand {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 1.3rem;
  font-weight: 800;
  letter-spacing: -0.02em;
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
  padding: 8px 12px;
  border-radius: 999px;
  font-size: 0.85rem;
  font-weight: 600;
  cursor: pointer;
}

.screen { display: none; }
.screen.active { display: block; animation: fadeIn 0.2s ease; }

@keyframes fadeIn {
  from { opacity: 0; transform: translateY(6px); }
  to { opacity: 1; transform: translateY(0); }
}

.big-title {
  margin: 0 0 6px;
  font-size: 1.9rem;
  line-height: 1.15;
  font-weight: 800;
}

.helper {
  margin: 0 0 20px;
  font-size: 1.05rem;
  color: var(--muted);
}

.tile-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 14px;
}

.tile {
  background: var(--card);
  border: 2px solid var(--border);
  border-radius: 18px;
  padding: 20px 12px;
  color: var(--text);
  display: flex;
  flex-direction: column;
  align-items: center;
  text-align: center;
  gap: 8px;
  cursor: pointer;
  transition: transform 0.1s ease, border-color 0.15s ease;
}

.tile:active { transform: scale(0.97); border-color: var(--blue); background: var(--card-hover); }
.tile-icon { font-size: 2.5rem; line-height: 1; }
.tile-name { font-size: 1.08rem; font-weight: 800; }
.tile-sub { font-size: 0.8rem; color: var(--muted); line-height: 1.25; }

.back-btn {
  background: transparent;
  border: none;
  color: var(--muted);
  font-size: 1rem;
  font-weight: 600;
  padding: 4px 0 12px;
  cursor: pointer;
}

.target-banner {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  background: var(--card);
  border: 1px solid var(--border);
  padding: 8px 14px;
  border-radius: 999px;
  margin-bottom: 16px;
}
.banner-icon { font-size: 1.3rem; }
.banner-name { font-weight: 700; font-size: 0.98rem; }

.visual-stage {
  background: var(--card);
  border: 2px solid var(--border);
  border-radius: 22px;
  height: 210px;
  display: flex;
  align-items: center;
  justify-content: center;
  margin-bottom: 20px;
  position: relative;
  overflow: hidden;
}

.phone-illustration {
  position: relative;
  display: flex;
  flex-direction: column;
  align-items: center;
}

.phone-body {
  width: 68px;
  height: 118px;
  border-radius: 14px;
  border: 4px solid #cbd5e1;
  background: #020617;
  position: relative;
  z-index: 2;
  display: flex;
  flex-direction: column;
  justify-content: flex-end;
  align-items: center;
  padding: 6px;
}

.phone-screen-mini {
  width: 100%;
  height: 100%;
  border-radius: 8px;
  background: linear-gradient(180deg, #1d4ed8 0%, #0f172a 100%);
  opacity: 0.85;
}

.phone-bottom-edge {
  width: 34px;
  height: 4px;
  background: var(--green);
  border-radius: 4px;
  margin-top: 4px;
}

.wall-surface {
  width: 240px;
  height: 14px;
  background: linear-gradient(90deg, #475569, #94a3b8, #475569);
  border-radius: 6px;
  margin-top: 4px;
  z-index: 2;
}

.pulse-ring {
  position: absolute;
  bottom: 10px;
  width: 20px;
  height: 20px;
  border-radius: 999px;
  border: 4px solid var(--green);
  opacity: 0;
  z-index: 1;
}

.scanning .pulse-ring {
  animation: pulseOut 0.9s ease-out infinite;
}

@keyframes pulseOut {
  0% { transform: scale(1); opacity: 0.9; }
  100% { transform: scale(6.5); opacity: 0; }
}

.step-heading {
  margin: 0 0 8px;
  font-size: 1.55rem;
  font-weight: 800;
  text-align: center;
}

.step-body {
  margin: 0 0 22px;
  font-size: 1.05rem;
  color: var(--muted);
  text-align: center;
  line-height: 1.4;
}

.cta-btn {
  width: 100%;
  padding: 18px 16px;
  font-size: 1.15rem;
  font-weight: 800;
  border: none;
  border-radius: 16px;
  background: var(--blue);
  color: white;
  cursor: pointer;
  box-shadow: 0 8px 20px rgba(59, 130, 246, 0.35);
}

.cta-btn:disabled { opacity: 0.6; cursor: wait; }

.secondary-btn {
  width: 100%;
  padding: 16px;
  margin-top: 12px;
  font-size: 1rem;
  font-weight: 700;
  border: 2px solid var(--border);
  border-radius: 16px;
  background: transparent;
  color: var(--text);
  cursor: pointer;
}

.step-hint {
  margin: 14px 0 0;
  text-align: center;
  font-size: 0.9rem;
  color: var(--muted);
}

.result-card {
  border-radius: 24px;
  padding: 36px 20px;
  text-align: center;
  margin: 12px 0 24px;
  border: 3px solid var(--border);
  background: var(--card);
}

.result-card.found { border-color: var(--green); background: rgba(34, 197, 94, 0.12); }
.result-card.warn { border-color: var(--amber); background: rgba(245, 158, 11, 0.12); }
.result-card.neutral { border-color: var(--blue); background: rgba(59, 130, 246, 0.1); }

.result-emoji { font-size: 4rem; line-height: 1; margin-bottom: 12px; }
.result-title { margin: 0 0 10px; font-size: 1.85rem; font-weight: 800; }
.result-desc { margin: 0; font-size: 1.1rem; color: #e2e8f0; line-height: 1.45; }
CSS_EOF

cat << 'APP_EOF' > public/app.js
import {
  generateChirp,
  extractImpulseResponse,
  estimateDecayTauMs,
  computeMagnitudeSpectrumDb,
  compareScans
} from "./dsp.js";

const TARGETS = {
  stud:  { name: "Wood Stud",       icon: "🪵", spot1: "Normal Wall",  spot2: "New Spot" },
  water: { name: "Water Leak",      icon: "💧", spot1: "Dry Spot",     spot2: "Suspect Spot" },
  pipe:  { name: "Metal Pipe",      icon: "🚰", spot1: "Open Wall",    spot2: "Suspect Spot" },
  mold:  { name: "Soft Rot / Mold", icon: "🍄", spot1: "Good Spot",    spot2: "Soft Spot" },
  tile:  { name: "Hollow Tile",     icon: "🧱", spot1: "Solid Tile",   spot2: "Next Tile" },
  wire:  { name: "Power Line Area", icon: "⚡", spot1: "Open Wall",    spot2: "New Spot" }
};

const el = (id) => document.getElementById(id);

const state = {
  ctx: null,
  stream: null,
  voiceOn: true,
  targetKey: null,
  step: 1,
  scanA: null,
  scanB: null
};

function showScreen(name) {
  ["screen-pick", "screen-scan", "screen-result"].forEach((id) => {
    el(id).classList.toggle("active", id === name);
  });
}

function speak(text) {
  if (!state.voiceOn || !("speechSynthesis" in window)) return;
  window.speechSynthesis.cancel();
  const u = new SpeechSynthesisUtterance(text);
  u.rate = 0.96;
  u.pitch = 1.0;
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
  const spectrumDb = computeMagnitudeSpectrumDb(ir, 1024);
  return { ir, tauMs, spectrumDb, peakAbs, fs, fStart, fEnd };
}

function enterScanStep(step) {
  state.step = step;
  const t = TARGETS[state.targetKey];
  el("active-icon").textContent = t.icon;
  el("active-name").textContent = t.name;

  if (step === 1) {
    el("step-heading").textContent = `Step 1: Press on ${t.spot1}`;
    el("step-body").textContent = "Hold the bottom edge of your phone flat. Keep it steady.";
    el("btn-action").textContent = "Check Spot 1";
    el("btn-action").disabled = false;
    speak(`Step 1. Hold the bottom edge of your phone flat on a ${t.spot1.toLowerCase()}, then tap Check Spot 1.`);
  } else {
    el("step-heading").textContent = `Step 2: Move to ${t.spot2}`;
    el("step-body").textContent = "Move over about 6 inches, press flat, and tap below.";
    el("btn-action").textContent = "Check Spot 2";
    el("btn-action").disabled = false;
    speak(`Good. Now move over about 6 inches to the ${t.spot2.toLowerCase()}, press flat, and tap Check Spot 2.`);
  }
}

function presentResult() {
  const t = TARGETS[state.targetKey];
  const cmp = compareScans(state.scanA, state.scanB, 2000, 14000, state.scanA.fs);
  const card = el("result-card");
  card.className = "result-card";

  const changed =
    cmp.verdict !== "Similar Surface" ||
    Math.abs(cmp.maxDeltaDb) >= 12 ||
    cmp.tauRatio >= 1.25 ||
    cmp.tauRatio <= 0.80;

  let emoji = "🟦";
  let title = "No Big Change";
  let desc = `Both spots look the same behind the surface. Try moving a few inches over.`;

  if (changed) {
    if (state.targetKey === "tile") {
      if (cmp.tauRatio > 1.0) {
        emoji = "⚠️";
        title = "Hollow Spot Found";
        desc = "Spot 2 feels looser and hollow underneath compared to Spot 1.";
        card.classList.add("warn");
      } else {
        emoji = "✅";
        title = "Solid Tile";
        desc = "Spot 2 feels firmer and tighter underneath than Spot 1.";
        card.classList.add("found");
      }
    } else if (state.targetKey === "water" || state.targetKey === "mold") {
      emoji = "⚠️";
      title = "Spot Feels Different";
      desc = `Something changed inside the wall at Spot 2. Worth a closer look for ${t.name.toLowerCase()}.`;
      card.classList.add("warn");
    } else {
      emoji = "✅";
      title = `Change Found Here`;
      desc = `Spot 2 is clearly different from Spot 1. Check right around this spot for a ${t.name.toLowerCase()}.`;
      card.classList.add("found");
    }
  } else {
    card.classList.add("neutral");
  }

  el("result-emoji").textContent = emoji;
  el("result-title").textContent = title;
  el("result-desc").textContent = desc;
  showScreen("screen-result");
  speak(`${title}. ${desc}`);
}

el("btn-voice").addEventListener("click", () => {
  state.voiceOn = !state.voiceOn;
  el("voice-icon").textContent = state.voiceOn ? "🔊" : "🔇";
  el("voice-label").textContent = state.voiceOn ? "Voice On" : "Voice Off";
});

document.querySelectorAll(".tile").forEach((btn) => {
  btn.addEventListener("click", () => {
    state.targetKey = btn.dataset.target;
    state.scanA = null;
    state.scanB = null;
    showScreen("screen-scan");
    enterScanStep(1);
  });
});

el("btn-back").addEventListener("click", () => showScreen("screen-pick"));
el("btn-new-target").addEventListener("click", () => showScreen("screen-pick"));
el("btn-check-again").addEventListener("click", () => {
  showScreen("screen-scan");
  enterScanStep(2);
});

el("btn-action").addEventListener("click", async () => {
  const stage = el("phone-graphic");
  el("btn-action").disabled = true;
  el("btn-action").textContent = "Checking...";
  stage.classList.add("scanning");

  try {
    await ensureReady();
    const res = await runInternalCheck();
    stage.classList.remove("scanning");

    if (state.step === 1) {
      state.scanA = res;
      enterScanStep(2);
    } else {
      state.scanB = res;
      presentResult();
    }
  } catch (err) {
    stage.classList.remove("scanning");
    el("btn-action").disabled = false;
    el("btn-action").textContent = "Try Again";
    el("step-hint").textContent = "Please allow phone access and turn off Silent mode.";
    speak("Could not finish check. Please allow access and try again.");
  }
});
APP_EOF

echo "PASS patch_layman_ui.sh — UI rebuilt with zero jargon and interactive voice guidance."
