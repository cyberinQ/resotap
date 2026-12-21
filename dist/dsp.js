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

export function compareScans(scanA, scanB, fStart = 2000, fEnd = 14000, sampleRate = 48000) {
  const len = Math.min(scanA.spectrumDb.length, scanB.spectrumDb.length);
  const binHz = sampleRate / (len * 2);
  const iMin = Math.max(1, Math.floor(fStart / binHz));
  const iMax = Math.min(len - 1, Math.ceil(fEnd / binHz));

  let maxDeltaDb = 0;
  let sumSq = 0;
  let count = 0;
  for (let i = iMin; i <= iMax; i++) {
    const d = scanB.spectrumDb[i] - scanA.spectrumDb[i];
    if (Math.abs(d) > Math.abs(maxDeltaDb)) maxDeltaDb = d;
    sumSq += d * d;
    count++;
  }
  const rmsDeltaDb = Math.sqrt(sumSq / Math.max(1, count));
  const tauRatio = scanA.tauMs > 0.05 ? scanB.tauMs / scanA.tauMs : 1.0;

  let verdict = "Similar Surface";
  if (rmsDeltaDb >= 4.0 || Math.abs(maxDeltaDb) >= 10 || tauRatio >= 1.35 || tauRatio <= 0.72) {
    verdict = tauRatio > 1.25 ? "More Resonant / Hollow" : "More Damped / Dense";
  }
  return { maxDeltaDb, rmsDeltaDb, tauRatio, verdict };
}
