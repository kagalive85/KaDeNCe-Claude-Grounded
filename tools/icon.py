"""Draws the KaDeNCe icon (png and ico)."""
import numpy as np
from PIL import Image
N = 1024; y, x = np.mgrid[0:N, 0:N].astype('f4') / N * 2 - 1; r = np.hypot(x, y); aa = 2.5 / N
def smooth(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def over(c, col, a): return c * (1 - a[..., None]) + np.array(col, 'f4') * a[..., None]
AMB, BONE, TEAL, INK = (1.0, .69, .38), (.95, .91, .83), (.35, .86, .78), (.022, .034, .045)
q = np.maximum(np.maximum(np.abs(x), np.abs(y)) - .62, 0); box = np.hypot(np.maximum(np.abs(x) - .62, 0), np.maximum(np.abs(y) - .62, 0)) - .33
img = np.zeros((N, N, 3), 'f4') + np.array(INK, 'f4'); img += (np.exp(-((x + .1) ** 2 + (y - .9) ** 2) * 1.6) * .5)[..., None] * np.array((.75, .26, .10)); img += (np.exp(-((x) ** 2 + (y + .9) ** 2) * 2.2) * .22)[..., None] * np.array((.10, .35, .45))
rng = np.random.default_rng(4)
for _ in range(90):
    a, b = rng.uniform(-.9, .9, 2); s = rng.uniform(.0025, .006); img += (np.exp(-((x - a) ** 2 + (y - b) ** 2) / s ** 2) * rng.uniform(.25, .9))[..., None]
# planet with a tilted ring
px, py, pr = 0.0, -.10, .43; dx, dy = x - px, y - py; d = np.hypot(dx, dy) / pr; z = np.sqrt(np.clip(1 - d * d, 0, 1)); th = -.32
u = dx * np.cos(th) + dy * np.sin(th); v = -dx * np.sin(th) + dy * np.cos(th)
band = .5 + .5 * np.sin(v / pr * 11 + np.sin(v / pr * 23) * .8); lit = np.clip((dx / pr * -.55 + dy / pr * -.45 + z * .7), 0, 1) ** .9
pc = (np.array(BONE) * (.62 + .38 * band)[..., None] + np.array((.30, .10, .0)) * (1 - band)[..., None] * .5) * (.06 + 1.0 * lit)[..., None]
rr = np.hypot(u, v / .24) / pr; ring = smooth(1.28, 1.31, rr) * (1 - smooth(2.0, 2.04, rr)) * (.55 + .45 * np.sin(rr * 46)) * (1 - .8 * np.exp(-((rr - 1.72) / .03) ** 2))
back, front = ring * (v < 0), ring * (v >= 0)
img = over(img, AMB, back * .75); body = 1 - smooth(1 - aa / pr * 2, 1, d); img = img * (1 - body[..., None]) + pc * body[..., None]; img += (np.exp(-np.maximum(d - 1, 0) * 9) * (d > 1) * .28)[..., None] * np.array(AMB); img = over(img, (1., .78, .5), front * .95)
# the beat: a waveform along the foot
env = np.exp(-(x / .5) ** 2); wy = .64 - .17 * env * np.sin(x * 26) * (.6 + .4 * np.cos(x * 9)); dl = np.abs(y - wy) / np.sqrt(1 + (np.gradient(wy, axis=1) * N / 2) ** 2)
m = (np.abs(x) < .78); img = over(img, TEAL, (1 - smooth(.010, .010 + aa * 2, dl)) * m); img += (np.exp(-dl * 34) * .55 * m)[..., None] * np.array(TEAL)
edge = np.exp(-((box + .012) / .006) ** 2); img += (edge * .55)[..., None] * np.array(AMB) * (.35 + .65 * smooth(-.9, .9, -y))[..., None]
a = 1 - smooth(-aa, aa, box); im = Image.fromarray((np.dstack([np.clip(img, 0, 1), a]) * 255).astype('u1'), 'RGBA')
im.resize((256, 256), Image.LANCZOS).save('game/assets/icon.png'); im.save('game/assets/icon.ico', sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
