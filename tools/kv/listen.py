#!/usr/bin/env python3
"""Does something ring? For each sound: how far the strongest thin tone stands above its neighbours (dB), at which Hz, how long.
Noise such as rain has about 8 to 13 dB, a plucked string 25 and more.   listen.py FILE.wav …"""
import sys, wave, numpy as np

def read(p):
    w = wave.open(p); n, c, b, r = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
    d = w.readframes(n)
    a = np.frombuffer(d, {2: '<i2', 4: '<i4'}[b]).astype('f8') / (2 ** (8 * b - 1))
    return a.reshape(-1, c).mean(1), r

def rings(a, r, win=0.12):
    """→ [(dB over neighbours, Hz, s, loudness)] for every window"""
    n = int(win * r); h = np.hanning(n); f = np.fft.rfftfreq(n * 2, 1 / r); out = []
    for i in range(0, max(len(a) - n, 1), n // 2):
        x = a[i:i + n]
        if len(x) < n: x = np.pad(x, (0, n - len(x)))
        loud = np.sqrt((x ** 2).mean())
        if loud < 1e-4: continue
        p = np.abs(np.fft.rfft(x * h, n * 2)) ** 2 + 1e-14
        k = np.where((f > 130) & (f < 5000))[0]; best = (0, 0)
        for j in k[2:-2]:
            if p[j] < p[j - 1] or p[j] < p[j + 1]: continue
            m = np.where((f > f[j] / 1.35) & (f < f[j] * 1.35) & (abs(f - f[j]) > 3 / win))[0]
            d = 10 * np.log10(p[j] / p[m].mean())
            if p[j] > p[k].max() * 0.02 and d > best[0]: best = (d, f[j])
        out.append((best[0], best[1], i / r, 20 * np.log10(loud)))
    return out

if __name__ == '__main__':
    for q in sys.argv[1:]:
        a, r = read(q); o = rings(a, r)
        if not o: print(q.split('/')[-1], 'silent'); continue
        o.sort(reverse=True); d = np.array([x[0] for x in o])
        print('%-26s ring: median %4.1f dB, worst %4.1f; share over 16 dB %3d%%; loud %5.1f dB, peak %.2f; worst at %s' % (q.split('/')[-1], np.median(d), d[0], (d > 16).mean() * 100, 20 * np.log10(np.sqrt((a ** 2).mean()) + 1e-9), abs(a).max(), ', '.join('%d Hz %.1f s' % (x[1], x[2]) for x in o[:4])))
