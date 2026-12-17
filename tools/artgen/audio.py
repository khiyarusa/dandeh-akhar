"""Procedural audio: engine loop, UI/race SFX and two small synth music loops."""
from __future__ import annotations
import os, wave, math
import numpy as np

SR = 22050


def _write(path, x):
    x = np.asarray(x, dtype=np.float64)
    peak = max(1e-9, np.max(np.abs(x)))
    if peak > 0.98:
        x = x / peak * 0.98
    pcm = np.clip(x * 32767.0, -32768, 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def _t(dur):
    return np.arange(int(dur * SR)) / SR


def _env(n, a=0.005, d=0.05, s=0.7, r=0.05):
    e = np.ones(n) * s
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    na = min(na, n)
    if na > 0:
        e[:na] = np.linspace(0, 1, na)
    nd = min(nd, n - na)
    if nd > 0:
        e[na:na + nd] = np.linspace(1, s, nd)
    nr = min(nr, n)
    if nr > 0:
        e[-nr:] *= np.linspace(1, 0, nr)
    return e


def _sine(freq, dur, phase=0.0):
    t = _t(dur)
    return np.sin(2 * np.pi * freq * t + phase)


def _square(freq, dur, duty=0.5):
    t = _t(dur)
    ph = (freq * t) % 1.0
    return np.where(ph < duty, 1.0, -1.0) * 0.6


def _saw(freq, dur):
    t = _t(dur)
    return ((freq * t) % 1.0) * 2 - 1


def _tri(freq, dur):
    t = _t(dur)
    p = (freq * t) % 1.0
    return 4 * np.abs(p - 0.5) - 1


def _lowpass(x, alpha=0.2):
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += alpha * (v - acc)
        y[i] = acc
    return y


def _note(midi):
    return 440.0 * 2 ** ((midi - 69) / 12.0)


def make_audio(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    rng = np.random.default_rng(20261217)

    # ---------------- engine loop (1.0 s, seamless)
    dur = 1.0
    t = _t(dur)
    f0 = 58.0
    eng = np.zeros_like(t)
    for k, amp in [(1, 0.55), (2, 1.0), (3, 0.55), (4, 0.42), (5, 0.25), (6, 0.18), (8, 0.10), (10, 0.07)]:
        eng += amp * np.sin(2 * np.pi * f0 * k * t + 0.3 * k)
    eng *= 0.72 + 0.22 * np.sin(2 * np.pi * (f0 / 2) * t)
    noise = rng.standard_normal(len(t))
    noise = _lowpass(noise, 0.12)
    eng += noise * 0.28 * (0.6 + 0.4 * np.sin(2 * np.pi * f0 * t))
    # integer cycles only -> seamless at loop point
    _write(os.path.join(out_dir, "engine_loop.wav"), eng * 0.55)

    # ---------------- tire squeal loop (0.5 s)
    t = _t(0.5)
    sq = np.sin(2 * np.pi * 880 * t + 0.5 * np.sin(2 * np.pi * 12 * t)) * 0.35
    sq += np.sin(2 * np.pi * 1320 * t + 0.2) * 0.15
    n2 = rng.standard_normal(len(t))
    n2 = _lowpass(n2, 0.5) - _lowpass(n2, 0.1)
    sq += n2 * 0.45
    _write(os.path.join(out_dir, "squeal_loop.wav"), sq * 0.6)

    # ---------------- short UI / race sfx
    def blip(freq, dur, decay=18.0, amp=0.6, harm=0.0):
        t = _t(dur)
        x = np.sin(2 * np.pi * freq * t) + harm * np.sin(2 * np.pi * freq * 2 * t)
        return x * np.exp(-decay * t) * amp

    _write(os.path.join(out_dir, "click.wav"), blip(760, 0.055, 70, 0.5, 0.3))
    # shift clunk: noise burst + low thump
    t = _t(0.16)
    n = _lowpass(rng.standard_normal(len(t)), 0.35) * np.exp(-28 * t)
    th = np.sin(2 * np.pi * 120 * t) * np.exp(-30 * t)
    _write(os.path.join(out_dir, "shift.wav"), (n * 0.35 + th * 0.55))
    _write(os.path.join(out_dir, "beep.wav"), blip(620, 0.18, 10, 0.55, 0.15))
    _write(os.path.join(out_dir, "go.wav"), blip(980, 0.4, 7, 0.6, 0.2))
    # finish chime
    seg = []
    for i, m in enumerate([72, 76, 79, 84]):
        x = blip(_note(m), 0.22, 9, 0.45, 0.25)
        seg.append(np.concatenate([np.zeros(int(i * 0.085 * SR)), x]))
    n = max(len(s) for s in seg)
    out = np.zeros(n)
    for s in seg:
        out[:len(s)] += s
    _write(os.path.join(out_dir, "finish.wav"), out)
    # win jingle / lose
    def jingle(notes, step, tail=0.7, amp=0.42, kind="tri"):
        segs = []
        for i, m in enumerate(notes):
            f = _note(m)
            dur = step + tail
            x = (_tri(f, dur) * 0.6 + _sine(f * 2, dur) * 0.18) if kind == "tri" else (_saw(f, dur) * 0.4)
            x *= _env(len(x), 0.008, 0.06, 0.65, tail)
            seg = np.concatenate([np.zeros(int(i * step * SR)), x])
            segs.append(seg)
        out = np.zeros(max(len(s) for s in segs))
        for s in segs:
            out[:len(s)] += s
        return out * amp
    _write(os.path.join(out_dir, "win.wav"), jingle([60, 64, 67, 72, 76, 79], 0.11, 0.6, 0.38))
    _write(os.path.join(out_dir, "lose.wav"), jingle([64, 60, 57, 52], 0.16, 0.6, 0.34, kind="saw"))

    # ---------------- garage music loop (12.0 s): warm pads + slow arp
    bpm = 80.0
    beat = 60.0 / bpm
    total = 12.0
    n = int(total * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    chords = [[45, 48, 52, 57], [41, 45, 48, 53], [48, 52, 55, 60], [43, 47, 50, 55]]  # Am F C G
    bar = total / 4.0
    for ci, ch in enumerate(chords):
        t0, t1 = ci * bar, (ci + 1) * bar
        seg_t = t[(t >= t0) & (t < t1)] - t0
        env = np.minimum(1.0, seg_t / 0.6) * np.minimum(1.0, (bar - seg_t) / 0.6)
        pad = np.zeros_like(seg_t)
        for m in ch:
            f = _note(m)
            pad += np.sin(2 * np.pi * f * seg_t) * 0.20 + np.sin(2 * np.pi * f * 1.003 * seg_t + 1.1) * 0.12 + np.sin(2 * np.pi * (f * 0.5) * seg_t) * 0.06
        out[(t >= t0) & (t < t1)] += pad * env * 0.55
        # arpeggio, 8th notes
        arp = [ch[0] + 12, ch[1] + 12, ch[2] + 12, ch[3] + 12, ch[2] + 12, ch[1] + 12, ch[3] + 12, ch[2] + 12]
        for k in range(int(bar / (beat / 2))):
            st = t0 + k * (beat / 2)
            if st >= t1 - 0.05:
                break
            f = _note(arp[k % len(arp)])
            x = _tri(f, 0.5) * 0.16 * np.exp(-5.5 * _t(0.5))
            i0 = int(st * SR)
            i1 = min(n, i0 + len(x))
            out[i0:i1] += x[: i1 - i0]
    # vinyl crackle + soft air
    crack = (rng.random(n) > 0.9992).astype(float) * rng.uniform(0.05, 0.18, n)
    crack = _lowpass(crack, 0.5)
    air = _lowpass(rng.standard_normal(n), 0.02) * 0.05
    out += crack + air
    fade = int(0.25 * SR)
    out[:fade] *= np.linspace(0, 1, fade)
    out[-fade:] *= np.linspace(1, 0, fade)
    _write(os.path.join(out_dir, "music_garage.wav"), out * 0.9)

    # ---------------- race music loop (16.0 s, 120 bpm): synthwave pulse
    bpm = 120.0
    beat = 60.0 / bpm
    bars = 8
    total = bars * 4 * beat
    n = int(total * SR)
    out = np.zeros(n)
    roots = [45, 45, 41, 41, 48, 48, 43, 43]  # A A F F C C G G
    for b in range(bars):
        r = roots[b]
        t0 = b * 4 * beat
        # bass 8ths
        for k in range(8):
            st = t0 + k * beat / 2
            f = _note(r - 12 + (12 if k in (3, 7) else 0))
            x = (_saw(f, beat / 2) * 0.28 + np.sin(2 * np.pi * f * _t(beat / 2)) * 0.25) * _env(int(beat / 2 * SR), 0.005, 0.04, 0.7, 0.02)
            i0 = int(st * SR); i1 = min(n, i0 + len(x)); out[i0:i1] += x[: i1 - i0] * 0.6
        # pad chord
        chord = [r + 12, r + 15, r + 19, r + 24]
        pad = np.zeros(int(4 * beat * SR))
        tt = np.arange(len(pad)) / SR
        for m in chord:
            f = _note(m)
            pad += np.sin(2 * np.pi * f * tt) * 0.07 + np.sin(2 * np.pi * f * 1.005 * tt + 0.7) * 0.05
        pad *= np.minimum(1, tt / 0.3) * np.minimum(1, (4 * beat - tt) / 0.3)
        i0 = int(t0 * SR); i1 = min(n, i0 + len(pad)); out[i0:i1] += pad[: i1 - i0]
        # arp 16ths
        arp = [r + 24, r + 27, r + 31, r + 36, r + 31, r + 27, r + 36, r + 31] * 2
        for k in range(16):
            st = t0 + k * beat / 4
            f = _note(arp[k % len(arp)])
            x = _square(f, beat / 4, 0.3) * 0.10 * np.exp(-16 * _t(beat / 4))
            i0 = int(st * SR); i1 = min(n, i0 + len(x)); out[i0:i1] += x[: i1 - i0]
        # drums
        for k in range(4):
            st = t0 + k * beat
            # kick on every beat
            kd = _t(0.22)
            kick = np.sin(2 * np.pi * (110 * np.exp(-22 * kd) + 42) * kd) * np.exp(-15 * kd) * 0.55
            i0 = int(st * SR); i1 = min(n, i0 + len(kick)); out[i0:i1] += kick[: i1 - i0]
            # snare on 2 and 4
            if k in (1, 3):
                sn = _lowpass(rng.standard_normal(int(0.16 * SR)), 0.6) * np.exp(-24 * _t(0.16)) * 0.28
                i0 = int(st * SR); i1 = min(n, i0 + len(sn)); out[i0:i1] += sn[: i1 - i0]
            # hat 8ths
            for hk in range(2):
                hst = st + hk * beat / 2
                hh = (rng.standard_normal(int(0.045 * SR))) * np.exp(-90 * _t(0.045)) * 0.06
                i0 = int(hst * SR); i1 = min(n, i0 + len(hh))
                if i1 > i0:
                    out[i0:i1] += hh[: i1 - i0]
    fade = int(0.4 * SR)
    out[:fade] *= np.linspace(0, 1, fade)
    out[-fade:] *= np.linspace(1, 0, fade)
    _write(os.path.join(out_dir, "music_race.wav"), _lowpass(out, 0.85) * 0.9)
    return ["engine_loop", "squeal_loop", "click", "shift", "beep", "go", "finish", "win", "lose", "music_garage", "music_race"]
