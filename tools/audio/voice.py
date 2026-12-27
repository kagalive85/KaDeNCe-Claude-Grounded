"""Voices every line in story.json with Kokoro (Apache 2.0), then treats each speaker's room. Usage: voice.py <model dir> [n of m]"""
import sys, os, json, hashlib, math
import numpy as np, soundfile as sf
from scipy import signal
D = os.path.dirname(os.path.abspath(__file__)); G = os.path.join(D, '..', '..', 'game'); OUT = os.path.join(G, 'assets', 'voice')
S = json.load(open(f'{G}/data/story.json'))['lines']; M = sys.argv[1]; part, of = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (0, 1)
from kokoro_onnx import Kokoro
k = Kokoro(f'{M}/kokoro-v1.0.onnx', f'{M}/voices-v1.0.bin'); V = k.get_voice_style; SR = 24000
mix = lambda *p: sum(V(n) * w for n, w in p)
VO = {'t': (mix(('bf_emma', .62), ('bf_isabella', .38)), .96), 'o': (mix(('bf_emma', .62), ('bf_isabella', .38)), .88), 'q': (mix(('bf_alice', .7), ('af_sarah', .3)), 1.0), 'i': (mix(('bm_george', .55), ('bm_fable', .45)), .97), 'g': (mix(('af_sky', .6), ('bf_lily', .4)), .92)}
SAY = {'KaDeNCe': 'cadence', 'K, D, N, C': 'K. D. N. C', 'K D N C': 'K. D. N. C', 'M12': 'M twelve', 'Ilex': 'Eye-lex', 'Teuila': 'Teh-oo-ee-la', 'Oduya': 'Oh-doo-ya', 'Da Capo': 'Dah Kah-po'}
bq = lambda t, f, x, o=2: signal.sosfilt(signal.butter(o, f, t, fs=SR, output='sos'), x)
rng = np.random.default_rng(4)
def room(x, t, wet, pre=.012, damp=5200):
    n = int(SR * t); ir = rng.standard_normal(n) * np.exp(-np.arange(n) / SR * 6.9 / t); ir = bq('lowpass', damp, ir); ir /= np.sqrt((ir ** 2).sum()); y = np.concatenate([x, np.zeros(n)]); w = signal.fftconvolve(np.concatenate([np.zeros(int(SR * pre)), x]), ir)[:len(y)]; return y + np.pad(w, (0, len(y) - len(w))) * wet
def treat(w, x):
    x = x / (np.abs(x).max() + 1e-6) * .8
    if w == 't': x = bq('highpass', 110, x); x = x + bq('bandpass', [2200, 5200], x) * .22; x = np.tanh(x * 1.5) / 1.3; d = int(SR * .0061); y = np.zeros(len(x) + d); y[:len(x)] = x; y[d:] += x * .12; x = room(y, .22, .10)
    elif w == 'o': x = room(bq('highpass', 90, x), 1.9, .24, .03, 4200)
    elif w == 'q': x = bq('bandpass', [320, 3600], x, 3); x = np.tanh(x * 3.2) * .6; x += rng.standard_normal(len(x)) * .004; x = room(x, .5, .14)
    elif w == 'i': n = len(x); t = np.arange(n) / SR; x = np.interp(t + .0016 * np.sin(2 * np.pi * .7 * t) + .0004 * np.sin(2 * np.pi * 5.3 * t), t, x); x = bq('bandpass', [170, 5200], x); x = np.tanh(x * 1.9) * .7; h = bq('bandpass', [900, 7000], rng.standard_normal(n)) * .010; c = (rng.random(n) > .9997) * rng.standard_normal(n) * .22; x = room(x + h + bq('lowpass', 6000, c), .35, .08)
    elif w == 'g': x = signal.resample(x, int(len(x) / 1.13)); x = room(x, 2.6, .35, .04, 6000)
    e = np.sqrt((x ** 2).mean()); x = x / (e + 1e-6) * .095; return np.tanh(x * 1.05)
os.makedirs(OUT, exist_ok=True); ks = sorted(S)[part::of]; tot = 0
for i, key in enumerate(ks):
    l = S[key]; h = hashlib.md5((l['who'] + l['text'] + 'v2').encode()).hexdigest()[:10]; f = f'{OUT}/{key}.ogg'; tag = f'{M}/{key}.txt'
    if os.path.exists(f) and os.path.exists(tag) and open(tag).read() == h: continue
    t = l['text']
    for a, b in SAY.items(): t = t.replace(a, b)
    st, sp = VO[l['who']]; x, sr = k.create(t, voice=st, speed=sp, lang='en-us' if l['who'] == 'q' and False else 'en-gb'); assert sr == SR
    x = np.asarray(x, float); x = np.concatenate([np.zeros(int(.04 * SR)), x, np.zeros(int(.12 * SR))]); y = treat(l['who'], x); sf.write(f, y.astype(np.float32), SR, format='OGG', subtype='VORBIS'); open(tag, 'w').write(h); tot += len(y) / SR; print(i + 1, len(ks), key, f'{len(y)/SR:.1f}s', flush=True)
print('done', round(tot), 's of speech')
