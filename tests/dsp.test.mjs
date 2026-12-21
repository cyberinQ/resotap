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
