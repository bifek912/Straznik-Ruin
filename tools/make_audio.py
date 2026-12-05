"""Generuje proste efekty dźwiękowe i muzykę tła do folderu audio/ (numpy + scipy).
Możesz je potem podmienić na własne pliki .wav / .ogg o tych samych nazwach."""
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt
import os, sys

SR = 22050
OUT = sys.argv[1] if len(sys.argv) > 1 else "audio"
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def t_(d):
    return np.arange(int(SR * d)) / SR


def lp(x, f, order=2):
    return sosfilt(butter(order, f, "low", fs=SR, output="sos"), x)


def hp(x, f, order=2):
    return sosfilt(butter(order, f, "high", fs=SR, output="sos"), x)


def bp(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, hi], "band", fs=SR, output="sos"), x)


def env(n, a, d_shape=3.0):
    t = np.linspace(0, 1, n)
    att = np.clip(t / max(a, 1e-4), 0, 1)
    return att * (1 - t) ** d_shape


def save(name, x, gain=0.9):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    # krótkie wyciszenie końca, żeby nie trzaskało
    fade = min(len(x), int(SR * 0.01))
    x[-fade:] *= np.linspace(1, 0, fade)
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (x * 32767).astype(np.int16))


def noise(d):
    return rng.standard_normal(int(SR * d))


# miecz: świst
d = 0.28
n = noise(d)
tt = t_(d)
sw = np.concatenate([bp(n[i:i + 256], 900 + 2600 * (i / len(n)), 1800 + 3400 * (i / len(n))) for i in range(0, len(n), 256)])[: len(n)]
save("swing", sw * np.sin(np.pi * tt / d) ** 2, 0.7)

# duży świst bossa
d = 0.55
n = noise(d)
tt = t_(d)
save("whoosh", lp(bp(n, 150, 900), 900) * np.sin(np.pi * tt / d) ** 1.5, 0.8)

# trafienie mieczem w bossa: metaliczny brzdęk + uderzenie
d = 0.45
tt = t_(d)
clang = sum(np.sin(2 * np.pi * f * tt) * np.exp(-tt * k) for f, k in [(523, 9), (1307, 14), (2210, 20), (3460, 28)])
thud = np.sin(2 * np.pi * (110 - 60 * tt) * tt) * np.exp(-tt * 18)
crack = hp(noise(d), 2000) * np.exp(-tt * 45)
save("hit", clang * 0.35 + thud * 1.0 + crack * 0.5, 0.85)

# gracz obrywa
d = 0.35
tt = t_(d)
x = lp(noise(d), 1200) * np.exp(-tt * 14) + np.sin(2 * np.pi * (140 - 90 * tt) * tt) * np.exp(-tt * 12)
save("hurt", x, 0.85)

# uderzenie młota o ziemię
d = 1.2
tt = t_(d)
boom = np.sin(2 * np.pi * (62 - 30 * tt) * tt) * np.exp(-tt * 3.5)
rumble = lp(noise(d), 260) * np.exp(-tt * 3.0)
crack = lp(hp(noise(d), 500), 3500) * np.exp(-tt * 20)
save("slam", boom * 1.0 + rumble * 2.2 + crack * 0.6, 0.95)

# rolka
d = 0.4
tt = t_(d)
save("roll", lp(bp(noise(d), 200, 1500), 1500) * np.sin(np.pi * tt / d) ** 1.2 + np.sin(2 * np.pi * 90 * tt) * np.exp(-((tt - 0.3) * 30) ** 2) * 0.4, 0.55)

# leczenie: dzwonki
d = 1.0
tt = t_(d)
x = np.zeros_like(tt)
for i, f in enumerate([660, 880, 1320, 1760]):
    st = 0.08 * i
    m = tt >= st
    x[m] += np.sin(2 * np.pi * f * (tt[m] - st) * (1 + 0.003 * np.sin(2 * np.pi * 6 * tt[m]))) * np.exp(-(tt[m] - st) * 3.5)
save("heal", x, 0.6)


def growl_sound(d, f0, f1):
    tt = t_(d)
    f = f0 + (f1 - f0) * tt / d + 6 * np.sin(2 * np.pi * 7 * tt)
    ph = 2 * np.pi * np.cumsum(f) / SR
    saw = sum(np.sin(k * ph) / k for k in range(1, 18))
    rough = bp(noise(d), 250, 1600) * (0.6 + 0.4 * np.sin(2 * np.pi * 23 * tt))
    x = np.tanh((saw * 0.8 + rough * 0.9) * 2.0)
    x = lp(x, 1800)
    e = np.clip(tt / 0.15, 0, 1) * np.clip((d - tt) / (d * 0.45), 0, 1)
    return x * e


save("roar", growl_sound(1.7, 95, 70), 0.95)
save("growl", growl_sound(0.7, 110, 85), 0.8)

# śmierć gracza
d = 1.8
tt = t_(d)
x = np.sin(2 * np.pi * (220 * np.exp(-tt * 0.9)) * tt) * np.exp(-tt * 1.5) * 0.6 + lp(noise(d), 300) * np.exp(-tt * 2.5)
save("death", x, 0.8)

# śmierć bossa
d = 3.0
tt = t_(d)
g = np.zeros_like(tt); gs = growl_sound(1.6, 90, 45); g[: len(gs)] = gs
rumble = lp(noise(d), 180) * np.clip((tt - 1.0) / 0.2, 0, 1) * np.exp(-np.clip(tt - 1.2, 0, None) * 1.5)
save("boss_death", g + rumble * 2.0, 0.95)

# zwycięstwo: akord
d = 3.2
tt = t_(d)
x = np.zeros_like(tt)
for f in [220, 277.18, 329.63, 440, 554.37]:
    ph = 2 * np.pi * f * tt
    x += (np.sin(ph) + 0.3 * np.sin(2 * ph) + 0.15 * np.sin(3 * ph)) * np.clip(tt / 0.8, 0, 1) * np.exp(-np.clip(tt - 1.2, 0, None) * 1.2)
save("victory", lp(x, 3000), 0.7)

# muzyka tła (pętla 24 s): bordowy dron + powolne bębny
L = 24.0
tt = t_(L)
x = np.zeros_like(tt)
for f, a in [(55.0, 1.0), (82.41, 0.6), (110.0, 0.35), (130.81, 0.22), (164.81, 0.18)]:
    ph = 2 * np.pi * f * tt
    det = 2 * np.pi * (f * 1.004) * tt
    saw = sum((np.sin(k * ph) + np.sin(k * det)) / k for k in range(1, 9))
    swell = 0.6 + 0.4 * np.sin(2 * np.pi * tt / L * 2 + f)
    x += saw * a * swell
x = lp(x, 700, 3) * 0.5
beat = np.zeros_like(tt)
for bt in np.arange(0, L, 1.5):
    for off, amp in [(0.0, 1.0), (0.32, 0.6)]:
        s = bt + off
        m = (tt >= s) & (tt < s + 0.6)
        u = tt[m] - s
        beat[m] += np.sin(2 * np.pi * (58 - 25 * u) * u) * np.exp(-u * 7) * amp
x = x + beat * 0.9
x /= np.max(np.abs(x))
wavfile.write(os.path.join(OUT, "music.wav"), SR, (x * 0.8 * 32767).astype(np.int16))
print("ok", sorted(os.listdir(OUT)))
