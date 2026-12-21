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
