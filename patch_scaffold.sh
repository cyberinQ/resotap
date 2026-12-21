#!/usr/bin/env bash
set -euo pipefail

mkdir -p public scripts tests

cat << 'HTML_EOF' > public/index.html
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <meta name="apple-mobile-web-app-capable" content="yes" />
  <title>ResoTap — Acoustic Impulse & Resonance Scanner</title>
  <link rel="stylesheet" href="style.css" />
</head>
<body>
  <header>
    <div>
      <h1>ResoTap <span class="badge">Phase 1</span></h1>
      <p class="subtitle">Contact Acoustic-Vibrometry &amp; Differential Damping</p>
    </div>
    <span id="status-pill" class="pill idle">Idle</span>
  </header>

  <main>
    <section class="panel controls">
      <div class="row">
        <label>Chirp Range (Hz):
          <input id="f-start" type="number" value="2000" min="500" max="8000" step="100" /> to
          <input id="f-end" type="number" value="14000" min="4000" max="20000" step="500" />
        </label>
        <label>Duration (ms):
          <input id="dur-ms" type="number" value="50" min="20" max="200" step="10" />
        </label>
        <label>Gain:
          <input id="tx-gain" type="number" value="0.5" min="0.1" max="0.95" step="0.05" />
        </label>
      </div>

      <div class="btn-grid">
        <button id="btn-init" class="btn secondary">1. Unlock Mic &amp; Audio</button>
        <button id="btn-scan-a" class="btn primary" disabled>2. Capture Point A (Ref)</button>
        <button id="btn-scan-b" class="btn accent" disabled>3. Capture Point B (Test)</button>
      </div>
      <p id="diag-line" class="diag">Press bottom edge of phone flat against surface before scanning.</p>
    </section>

    <section class="panel metrics">
      <div class="metric-card">
        <span class="label">Point A (Ref) Decay τ</span>
        <span id="m-tau-a" class="value">—</span>
      </div>
      <div class="metric-card">
        <span class="label">Point B (Test) Decay τ</span>
        <span id="m-tau-b" class="value">—</span>
      </div>
      <div class="metric-card">
        <span class="label">Peak Shift (dB)</span>
        <span id="m-delta-db" class="value">—</span>
      </div>
      <div class="metric-card">
        <span class="label">Surface Verdict</span>
        <span id="m-verdict" class="value verdict">Awaiting Scans</span>
      </div>
    </section>

    <section class="panel viz">
      <h2>Deconvolved Impulse Response |h(t)| (dB)</h2>
      <canvas id="canvas-ir" width="800" height="220"></canvas>
      <h2>Spectral Delta H_B(f) − H_A(f)</h2>
      <canvas id="canvas-fft" width="800" height="220"></canvas>
    </section>

    <section class="panel log">
      <div class="log-head">
        <h2>Session Trace</h2>
        <button id="btn-export" class="btn small">Export JSON</button>
      </div>
      <pre id="trace-log"></pre>
    </section>
  </main>

  <script type="module" src="app.js"></script>
</body>
</html>
HTML_EOF

cat << 'CSS_EOF' > public/style.css
:root {
  --bg: #0b0e14;
  --panel: #141923;
  --border: #252c3b;
  --text: #e6edf3;
  --muted: #8b949e;
  --primary: #2f81f7;
  --accent: #3fb950;
  --warn: #d29922;
  --danger: #f85149;
}

* { box-sizing: border-box; }
body {
  margin: 0;
  padding: 16px;
  font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", "Segoe UI", sans-serif;
  background: var(--bg);
  color: var(--text);
  max-width: 900px;
  margin-inline: auto;
}

header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 16px;
  border-bottom: 1px solid var(--border);
  padding-bottom: 12px;
}

h1 { margin: 0; font-size: 1.4rem; }
h2 { margin: 0 0 8px 0; font-size: 0.95rem; color: var(--muted); font-weight: 600; }
.subtitle { margin: 4px 0 0 0; font-size: 0.85rem; color: var(--muted); }
.badge {
  font-size: 0.7rem;
  background: #1f6feb33;
  color: #58a6ff;
  border: 1px solid #1f6feb;
  padding: 2px 6px;
  border-radius: 4px;
  vertical-align: middle;
}

.pill {
  font-size: 0.75rem;
  padding: 4px 10px;
  border-radius: 999px;
  border: 1px solid var(--border);
  font-weight: 600;
}
.pill.idle { color: var(--muted); }
.pill.ready { color: var(--accent); border-color: var(--accent); }
.pill.busy { color: var(--warn); border-color: var(--warn); }

.panel {
  background: var(--panel);
  border: 1px solid var(--border);
  border-radius: 10px;
  padding: 14px;
  margin-bottom: 14px;
}

.row {
  display: flex;
  flex-wrap: wrap;
  gap: 12px;
  margin-bottom: 12px;
  font-size: 0.85rem;
  color: var(--muted);
}
input[type="number"] {
  width: 72px;
  background: var(--bg);
  color: var(--text);
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 4px 6px;
}

.btn-grid {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(180px, 1fr));
  gap: 10px;
}

.btn {
  padding: 12px 14px;
  border: 1px solid var(--border);
  border-radius: 8px;
  font-size: 0.9rem;
  font-weight: 600;
  cursor: pointer;
  color: var(--text);
  background: #1f2633;
}
.btn:disabled { opacity: 0.4; cursor: not-allowed; }
.btn.primary { background: var(--primary); border-color: var(--primary); }
.btn.accent { background: #238636; border-color: #2ea043; }
.btn.small { padding: 4px 10px; font-size: 0.75rem; }

.diag { margin: 10px 0 0 0; font-size: 0.82rem; color: var(--muted); }

.metrics {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(160px, 1fr));
  gap: 10px;
}
.metric-card {
  background: var(--bg);
  border: 1px solid var(--border);
  border-radius: 8px;
  padding: 10px;
  display: flex;
  flex-direction: column;
  gap: 4px;
}
.metric-card .label { font-size: 0.75rem; color: var(--muted); }
.metric-card .value { font-size: 1.15rem; font-weight: 700; }
.metric-card .value.verdict { font-size: 0.95rem; color: #58a6ff; }

canvas {
  width: 100%;
  height: auto;
  background: var(--bg);
  border: 1px solid var(--border);
  border-radius: 6px;
  margin-bottom: 12px;
}

.log-head { display: flex; justify-content: space-between; align-items: center; }
pre {
  margin: 8px 0 0 0;
  padding: 10px;
  background: var(--bg);
  border: 1px solid var(--border);
  border-radius: 6px;
  max-height: 180px;
  overflow: auto;
  font-size: 0.75rem;
  color: #a5d6ff;
}
CSS_EOF

cat << 'DSP_EOF' > public/dsp.js
/**
 * Pure DSP module for ResoTap (browser ES module + Node.js unit-test compatible).
 * Implements linear/exponential chirp synthesis, Hann tapering,
 * matched-filter cross-correlation (impulse response extraction),
 * decay-time (tau) estimation, and radix-2 Cooley-Tukey FFT.
 */

export function nextPow2(n) {
  let p = 1;
  while (p < n) p <<= 1;
  return p;
}

export function generateChirp(sampleRate, fStart, fEnd, durationSec, gain = 0.5) {
  const n = Math.max(16, Math.floor(sampleRate * durationSec));
  const out = new Float32Array(n);
  const k = (fEnd - fStart) / durationSec;
  const fadeSamples = Math.min(Math.floor(n * 0.08), Math.floor(sampleRate * 0.004));

  for (let i = 0; i < n; i++) {
    const t = i / sampleRate;
    const phase = 2 * Math.PI * (fStart * t + 0.5 * k * t * t);
    let env = 1.0;
    if (i < fadeSamples) {
      env = 0.5 * (1 - Math.cos((Math.PI * i) / fadeSamples));
    } else if (i >= n - fadeSamples) {
      const idx = n - 1 - i;
      env = 0.5 * (1 - Math.cos((Math.PI * idx) / fadeSamples));
    }
    out[i] = Math.sin(phase) * env * gain;
  }
  return out;
}

export function fftRadix2(re, im, inverse = false) {
  const n = re.length;
  if ((n & (n - 1)) !== 0) throw new Error(`FFT length must be power of 2, got ${n}`);

  for (let i = 1, j = 0; i < n; i++) {
    let bit = n >> 1;
    for (; j & bit; bit >>= 1) j ^= bit;
    j ^= bit;
    if (i < j) {
      [re[i], re[j]] = [re[j], re[i]];
      [im[i], im[j]] = [im[j], im[i]];
    }
  }

  for (let len = 2; len <= n; len <<= 1) {
    const ang = ((inverse ? 2 : -2) * Math.PI) / len;
    const wlenRe = Math.cos(ang);
    const wlenIm = Math.sin(ang);
    for (let i = 0; i < n; i += len) {
      let wRe = 1;
      let wIm = 0;
      const half = len >> 1;
      for (let j = 0; j < half; j++) {
        const uRe = re[i + j];
        const uIm = im[i + j];
        const vRe = re[i + j + half] * wRe - im[i + j + half] * wIm;
        const vIm = re[i + j + half] * wIm + im[i + j + half] * wRe;
        re[i + j] = uRe + vRe;
        im[i + j] = uIm + vIm;
        re[i + j + half] = uRe - vRe;
        im[i + j + half] = uIm - vIm;
        const nextWRe = wRe * wlenRe - wIm * wlenIm;
        wIm = wRe * wlenIm + wIm * wlenRe;
        wRe = nextWRe;
      }
    }
  }

  if (inverse) {
    for (let i = 0; i < n; i++) {
      re[i] /= n;
      im[i] /= n;
    }
  }
}

/**
 * Computes matched-filter cross-correlation between recorded rx and transmitted tx chirp.
 * Uses FFT convolution with conjugate spectrum of tx.
 */
export function extractImpulseResponse(rx, tx, sampleRate, postWindowMs = 25) {
  const nFFT = nextPow2(rx.length + tx.length);
  const rxRe = new Float64Array(nFFT);
  const rxIm = new Float64Array(nFFT);
  const txRe = new Float64Array(nFFT);
  const txIm = new Float64Array(nFFT);

  for (let i = 0; i < rx.length; i++) rxRe[i] = rx[i];
  for (let i = 0; i < tx.length; i++) txRe[i] = tx[i];

  fftRadix2(rxRe, rxIm, false);
  fftRadix2(txRe, txIm, false);

  for (let i = 0; i < nFFT; i++) {
    // rx * conj(tx)
    const r = rxRe[i] * txRe[i] + rxIm[i] * txIm[i];
    const im = rxIm[i] * txRe[i] - rxRe[i] * txIm[i];
    rxRe[i] = r;
    rxIm[i] = im;
  }

  fftRadix2(rxRe, rxIm, true);

  // Locate direct-path peak
  let peakIdx = 0;
  let peakAbs = 0;
  for (let i = 0; i < rx.length; i++) {
    const a = Math.abs(rxRe[i]);
    if (a > peakAbs) {
      peakAbs = a;
      peakIdx = i;
    }
  }

  const winLen = Math.min(nFFT - peakIdx, Math.floor((sampleRate * postWindowMs) / 1000));
  const ir = new Float32Array(winLen);
  const norm = peakAbs > 1e-12 ? peakAbs : 1.0;
  for (let i = 0; i < winLen; i++) {
    ir[i] = rxRe[peakIdx + i] / norm;
  }

  return { ir, peakIdx, peakAbs };
}

/**
 * Estimates exponential decay constant tau (ms) from post-peak impulse envelope.
 */
export function estimateDecayTauMs(ir, sampleRate) {
  const start = Math.floor(sampleRate * 0.0005); // skip first 0.5 ms direct spike
  const end = ir.length;
  if (end <= start + 8) return 0;

  // Energy decay curve (Schroeder backward integration proxy)
  let totalEnergy = 0;
  for (let i = start; i < end; i++) totalEnergy += ir[i] * ir[i];
  if (totalEnergy < 1e-12) return 0;

  let rem = totalEnergy;
  let t10 = -1;
  let t30 = -1;
  for (let i = start; i < end; i++) {
    rem -= ir[i] * ir[i];
    const relDb = 10 * Math.log10(Math.max(rem / totalEnergy, 1e-12));
    if (t10 < 0 && relDb <= -10) t10 = ((i - start) / sampleRate) * 1000;
    if (t30 < 0 && relDb <= -30) {
      t30 = ((i - start) / sampleRate) * 1000;
      break;
    }
  }

  if (t30 > t10 && t10 >= 0) {
    // For exp(-t/tau), power decays by exp(-2t/tau): 20 dB = 2.30258 * 2 -> tau = dt / 2.30258
    return (t30 - t10) / 2.302585;
  }
  return t10 > 0 ? t10 / 1.15129 : 0;
}

export function computeMagnitudeSpectrumDb(signal, fftSize = 1024) {
  const n = nextPow2(Math.max(fftSize, signal.length));
  const re = new Float64Array(n);
  const im = new Float64Array(n);
  for (let i = 0; i < signal.length; i++) {
    const w = 0.5 * (1 - Math.cos((2 * Math.PI * i) / Math.max(1, signal.length - 1)));
    re[i] = signal[i] * w;
  }
  fftRadix2(re, im, false);
  const half = n >> 1;
  const db = new Float32Array(half);
  for (let i = 0; i < half; i++) {
    const mag = Math.hypot(re[i], im[i]);
    db[i] = 20 * Math.log10(Math.max(mag, 1e-9));
  }
  return db;
}

export function compareScans(scanA, scanB) {
  const len = Math.min(scanA.spectrumDb.length, scanB.spectrumDb.length);
  let maxDeltaDb = 0;
  let sumSq = 0;
  for (let i = 0; i < len; i++) {
    const d = scanB.spectrumDb[i] - scanA.spectrumDb[i];
    if (Math.abs(d) > Math.abs(maxDeltaDb)) maxDeltaDb = d;
    sumSq += d * d;
  }
  const rmsDeltaDb = Math.sqrt(sumSq / Math.max(1, len));
  const tauRatio = scanA.tauMs > 0.05 ? scanB.tauMs / scanA.tauMs : 1.0;

  let verdict = "Similar Surface";
  if (Math.abs(maxDeltaDb) >= 10 || tauRatio >= 1.35 || tauRatio <= 0.72) {
    verdict = tauRatio > 1.25 ? "More Resonant / Hollow" : "More Damped / Dense";
  }
  return { maxDeltaDb, rmsDeltaDb, tauRatio, verdict };
}
DSP_EOF

cat << 'APP_EOF' > public/app.js
import {
  generateChirp,
  extractImpulseResponse,
  estimateDecayTauMs,
  computeMagnitudeSpectrumDb,
  compareScans
} from "./dsp.js";

const el = (id) => document.getElementById(id);
const state = {
  ctx: null,
  stream: null,
  scanA: null,
  scanB: null,
  history: []
};

function setStatus(text, cls) {
  const pill = el("status-pill");
  pill.textContent = text;
  pill.className = `pill ${cls}`;
}

function log(msg) {
  const line = `[${new Date().toISOString().slice(11, 23)}] ${msg}`;
  state.history.push(line);
  el("trace-log").textContent = state.history.slice(-18).join("\n");
}

async function initAudio() {
  try {
    setStatus("Unlocking...", "busy");
    const AudioCtx = window.AudioContext || window.webkitAudioContext;
    state.ctx = new AudioCtx({ sampleRate: 48000 });
    await state.ctx.resume();

    state.stream = await navigator.mediaDevices.getUserMedia({
      audio: {
        echoCancellation: false,
        noiseSuppression: false,
        autoGainControl: false,
        channelCount: 1
      },
      video: false
    });

    const settings = state.stream.getAudioTracks()[0].getSettings();
    el("diag-line").textContent =
      `Ready · fs=${state.ctx.sampleRate} Hz · AEC=${settings.echoCancellation} · AGC=${settings.autoGainControl} · NS=${settings.noiseSuppression}`;
    el("btn-scan-a").disabled = false;
    el("btn-scan-b").disabled = false;
    setStatus("Ready", "ready");
    log(`Audio unlocked: fs=${state.ctx.sampleRate}, AEC=${settings.echoCancellation}, AGC=${settings.autoGainControl}`);
  } catch (err) {
    setStatus("Error", "idle");
    el("diag-line").textContent = `Audio init failed: ${err.message}`;
    log(`ERROR: ${err.message}`);
  }
}

async function captureScan(slot) {
  if (!state.ctx || !state.stream) return;
  const fStart = Number(el("f-start").value) || 2000;
  const fEnd = Number(el("f-end").value) || 14000;
  const durMs = Number(el("dur-ms").value) || 50;
  const gain = Number(el("tx-gain").value) || 0.5;
  const fs = state.ctx.sampleRate;

  setStatus(`Scanning ${slot}...`, "busy");
  const tx = generateChirp(fs, fStart, fEnd, durMs / 1000, gain);

  // Capture raw PCM via ScriptProcessor fallback (broad iOS Safari compatibility)
  const totalRecordMs = durMs + 140;
  const targetSamples = Math.floor((fs * totalRecordMs) / 1000);
  const chunks = [];
  let captured = 0;

  const src = state.ctx.createMediaStreamSource(state.stream);
  const proc = state.ctx.createScriptProcessor(2048, 1, 1);

  const done = new Promise((resolve) => {
    proc.onaudioprocess = (ev) => {
      const data = ev.inputBuffer.getChannelData(0);
      chunks.push(new Float32Array(data));
      captured += data.length;
      if (captured >= targetSamples) {
        src.disconnect(proc);
        proc.disconnect();
        resolve();
      }
    };
  });

  src.connect(proc);
  proc.connect(state.ctx.destination);

  // Play chirp after 30 ms lead-in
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

  const { ir, peakIdx, peakAbs } = extractImpulseResponse(rx, tx, fs, 25);
  const tauMs = estimateDecayTauMs(ir, fs);
  const spectrumDb = computeMagnitudeSpectrumDb(ir, 1024);

  const result = { ir, tauMs, spectrumDb, peakIdx, peakAbs, fs, fStart, fEnd, durMs };
  if (slot === "A") {
    state.scanA = result;
    el("m-tau-a").textContent = `${tauMs.toFixed(2)} ms`;
  } else {
    state.scanB = result;
    el("m-tau-b").textContent = `${tauMs.toFixed(2)} ms`;
  }

  drawIr();
  if (state.scanA && state.scanB) {
    const cmp = compareScans(state.scanA, state.scanB);
    el("m-delta-db").textContent = `${cmp.maxDeltaDb >= 0 ? "+" : ""}${cmp.maxDeltaDb.toFixed(1)} dB`;
    el("m-verdict").textContent = cmp.verdict;
    drawSpectrumDelta();
    log(`Scan ${slot}: tau=${tauMs.toFixed(2)} ms | peak=${peakAbs.toFixed(4)} | Δmax=${cmp.maxDeltaDb.toFixed(1)} dB (${cmp.verdict})`);
  } else {
    log(`Scan ${slot}: tau=${tauMs.toFixed(2)} ms | peakIdx=${peakIdx} | peak=${peakAbs.toFixed(4)}`);
  }

  setStatus("Ready", "ready");
}

function drawIr() {
  const c = el("canvas-ir");
  const ctx = c.getContext("2d");
  ctx.clearRect(0, 0, c.width, c.height);

  const drawCurve = (ir, color) => {
    ctx.strokeStyle = color;
    ctx.lineWidth = 2;
    ctx.beginPath();
    for (let i = 0; i < ir.length; i++) {
      const x = (i / Math.max(1, ir.length - 1)) * c.width;
      const db = Math.max(-60, 20 * Math.log10(Math.max(Math.abs(ir[i]), 1e-4)));
      const y = ((-db) / 60) * (c.height - 16) + 8;
      if (i === 0) ctx.moveTo(x, y);
      else ctx.lineTo(x, y);
    }
    ctx.stroke();
  };

  if (state.scanA) drawCurve(state.scanA.ir, "#58a6ff");
  if (state.scanB) drawCurve(state.scanB.ir, "#3fb950");
}

function drawSpectrumDelta() {
  const c = el("canvas-fft");
  const ctx = c.getContext("2d");
  ctx.clearRect(0, 0, c.width, c.height);
  if (!state.scanA || !state.scanB) return;

  const len = Math.min(state.scanA.spectrumDb.length, state.scanB.spectrumDb.length);
  const midY = c.height / 2;
  ctx.strokeStyle = "#252c3b";
  ctx.beginPath();
  ctx.moveTo(0, midY);
  ctx.lineTo(c.width, midY);
  ctx.stroke();

  ctx.strokeStyle = "#d29922";
  ctx.lineWidth = 2;
  ctx.beginPath();
  for (let i = 0; i < len; i++) {
    const d = Math.max(-25, Math.min(25, state.scanB.spectrumDb[i] - state.scanA.spectrumDb[i]));
    const x = (i / Math.max(1, len - 1)) * c.width;
    const y = midY - (d / 25) * (midY - 12);
    if (i === 0) ctx.moveTo(x, y);
    else ctx.lineTo(x, y);
  }
  ctx.stroke();
}

function exportJson() {
  const payload = {
    timestamp: new Date().toISOString(),
    scanA: state.scanA ? { tauMs: state.scanA.tauMs, peakAbs: state.scanA.peakAbs, fs: state.scanA.fs } : null,
    scanB: state.scanB ? { tauMs: state.scanB.tauMs, peakAbs: state.scanB.peakAbs, fs: state.scanB.fs } : null,
    history: state.history
  };
  const blob = new Blob([JSON.stringify(payload, null, 2)], { type: "application/json" });
  const a = document.createElement("a");
  a.href = URL.createObjectURL(blob);
  a.download = `resotap-trace-${Date.now()}.json`;
  a.click();
}

el("btn-init").addEventListener("click", initAudio);
el("btn-scan-a").addEventListener("click", () => captureScan("A"));
el("btn-scan-b").addEventListener("click", () => captureScan("B"));
el("btn-export").addEventListener("click", exportJson);
APP_EOF

cat << 'TEST_EOF' > tests/dsp.test.mjs
import assert from "node:assert/strict";
import {
  generateChirp,
  extractImpulseResponse,
  estimateDecayTauMs,
  computeMagnitudeSpectrumDb,
  compareScans
} from "../public/dsp.js";

const fs = 48000;
const tx = generateChirp(fs, 2000, 14000, 0.05, 0.5);
assert.equal(tx.length, 2400, "Chirp length mismatch");

// Synthesize two surface impulse responses: A = damped (tau=2 ms), B = hollow/resonant (tau=6 ms)
function synthResponse(tauSec, delaySamples = 500) {
  const rxLen = delaySamples + tx.length + Math.floor(fs * 0.04);
  const rx = new Float32Array(rxLen);
  const decayLen = Math.floor(fs * 0.03);
  for (let i = 0; i < tx.length; i++) {
    // Direct path + exponentially decaying echo tail
    rx[delaySamples + i] += tx[i];
    for (let k = 1; k < decayLen; k += 24) {
      if (delaySamples + i + k < rxLen) {
        rx[delaySamples + i + k] += tx[i] * 0.12 * Math.exp(-(k / fs) / tauSec);
      }
    }
  }
  return rx;
}

const rxA = synthResponse(0.002);
const rxB = synthResponse(0.006);

const resA = extractImpulseResponse(rxA, tx, fs, 25);
const resB = extractImpulseResponse(rxB, tx, fs, 25);

assert.ok(Math.abs(resA.peakIdx - 500) <= 5, `Peak index off: ${resA.peakIdx}`);
const tauA = estimateDecayTauMs(resA.ir, fs);
const tauB = estimateDecayTauMs(resB.ir, fs);
assert.ok(tauB > tauA, `Expected resonant surface B (${tauB.toFixed(2)} ms) > damped A (${tauA.toFixed(2)} ms)`);

const specA = computeMagnitudeSpectrumDb(resA.ir, 1024);
const specB = computeMagnitudeSpectrumDb(resB.ir, 1024);
const cmp = compareScans({ tauMs: tauA, spectrumDb: specA }, { tauMs: tauB, spectrumDb: specB });

console.log(`PASS dsp.test.mjs | peakIdx=${resA.peakIdx} | tauA=${tauA.toFixed(2)} ms | tauB=${tauB.toFixed(2)} ms | Δmax=${cmp.maxDeltaDb.toFixed(1)} dB | verdict=${cmp.verdict}`);
TEST_EOF

cat << 'PKG_EOF' > package.json
{
  "name": "restop-resotap",
  "version": "1.0.0",
  "type": "module",
  "scripts": {
    "test": "node tests/dsp.test.mjs",
    "validate": "bash scripts/validate.sh",
    "build": "bash scripts/build.sh",
    "package": "bash scripts/package.sh",
    "serve": "npx --yes serve public -l 8080",
    "publish": "bash scripts/publish_gh_pages.sh"
  }
}
PKG_EOF

cat << 'VAL_EOF' > scripts/validate.sh
#!/usr/bin/env bash
set -euo pipefail
for f in public/index.html public/style.css public/dsp.js public/app.js tests/dsp.test.mjs; do
  [[ -s "$f" ]] || { echo "MISSING/EMPTY: $f"; exit 1; }
done
node --check public/dsp.js
node --check public/app.js
node --check tests/dsp.test.mjs
echo "PASS validate.sh — all JS modules parsed and required assets present."
VAL_EOF

cat << 'BUILD_EOF' > scripts/build.sh
#!/usr/bin/env bash
set -euo pipefail
rm -rf dist
mkdir -p dist
cp -r public/* dist/
echo "PASS build.sh — dist/ ready for static HTTPS hosting."
BUILD_EOF

cat << 'PACK_EOF' > scripts/package.sh
#!/usr/bin/env bash
set -euo pipefail
bash scripts/build.sh
tar -czf resotap-phase1.tar.gz -C dist .
echo "PASS package.sh — created resotap-phase1.tar.gz"
PACK_EOF

cat << 'PUB_EOF' > scripts/publish_gh_pages.sh
#!/usr/bin/env bash
set -euo pipefail
if ! command -v gh >/dev/null 2>&1; then
  echo "Install GitHub CLI (brew install gh) first."
  exit 1
fi
git add .
git commit -m "ResoTap Phase 1 web app scaffold" || true
if ! git remote get-url origin >/dev/null 2>&1; then
  gh repo create resotap --public --source=. --remote=origin --push
else
  git push -u origin main || git push -u origin master
fi
echo "Enable GitHub Pages in repo Settings -> Pages -> Deploy from branch (main / root or /docs)."
echo "For iPhone mic testing over HTTPS immediately, run: cloudflared tunnel --url http://localhost:8080"
PUB_EOF

chmod +x scripts/*.sh
echo "Scaffold complete in $(pwd)"
