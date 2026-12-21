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
    const cmp = compareScans(state.scanA, state.scanB, fStart, fEnd, fs);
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
