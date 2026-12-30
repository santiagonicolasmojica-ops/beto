"""Disegna nuvole, veli, rumore e superfici dei pianeti (serve numpy e Pillow).
Uso:  python crea_immagini.py        scrive in ../immagini
Per usare immagini tue basta sostituire i PNG: questo script non serve al gioco."""
import os
import numpy as np
from PIL import Image

QUI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "immagini")
rng = np.random.default_rng(1976)


def norma(x, a=1, b=99):
    lo, hi = np.percentile(x, [a, b])
    return np.clip((x - lo) / (hi - lo), 0, 1)


def passo(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def frattale(forma, pend, minimo=1.0):
    """Rumore che si ripete senza giunte, in 2 o 3 dimensioni."""
    f = np.sqrt(sum(g ** 2 for g in np.meshgrid(*[np.fft.fftfreq(n) * n for n in forma], indexing="ij")))
    peso = np.where(f >= minimo, 1 / np.maximum(f, 1) ** pend, 0)
    return norma(np.fft.ifftn(np.fft.fftn(rng.standard_normal(forma)) * peso).real)


def salva(nome, rgb, alfa=None):
    v = np.dstack([rgb, alfa]) if alfa is not None else rgb
    f = os.path.join(QUI, nome)
    os.makedirs(os.path.dirname(f), exist_ok=True)
    Image.fromarray((np.clip(v, 0, 1) * 255 + .5).astype(np.uint8)).save(f, optimize=True)


def sfuma(x, volte):
    for _ in range(volte):
        for asse in (0, 1):
            x = (np.roll(x, 1, asse) + 2 * x + np.roll(x, -1, asse)) / 4
    return x


# --- rumore per la nebulosa di fondo: R nuvoloso, G filamenti, B macchie larghe
fil = 1 - np.abs(2 * frattale((512, 512), 1.7, 2) - 1)
salva("rumore.png", np.dstack([frattale((512, 512), 1.75, 2), norma(fil ** 3), frattale((512, 512), 2.3)]))


# --- nuvole: grigio = luce, alfa = forma; i colori li mette il gioco
def nuvola(nome, w=640, h=384):
    y, x = np.mgrid[0:h, 0:w].astype(float)
    fine = frattale((h, w), 2.1, 5) - .5
    x += (frattale((h, w), 2.4, 3) - .5) * 40 + fine * 16
    y += (frattale((h, w), 2.4, 3) - .5) * 40 + fine * 16
    base = h * .72
    alt = np.full((h, w), -99.)
    luce = np.zeros((h, w))
    punta = rng.uniform(-.35, .35)
    sbuffi = []
    for i in range(46):                             # sbuffi grandi dietro, piccoli davanti
        u = rng.uniform(-1, 1)
        monte = max(.12, 1 - abs(u - punta * (1 - abs(u))) ** 1.4)
        r = rng.uniform(.55, 1) * (30 + 50 * monte)
        sbuffi.append((w * (.5 + u * .36), base - r * .3 - rng.random() ** .7 * monte * h * .40, r))
    for cx, cy, r in sorted(sbuffi, key=lambda s: s[1]):
        dx, dy = (x - cx) / r, (y - cy) / r
        d = np.sqrt(dx ** 2 + dy ** 2)
        tono = np.clip(.60 - dy * .42 - dx * .16, 0, 1) * (.62 + .38 * passo(h * .85, h * .2, cy))
        m = passo(1, .80, d)
        luce = luce * (1 - m) + tono * m
        alt = np.maximum(alt, (1 - d) * r)
    luce = norma(sfuma(luce, 3) + fine * .10, 1, 99)
    q = luce * 5                                    # toni a pennellate, come una stampa
    luce = (np.floor(q) + passo(.25, .75, q % 1)) / 5
    alfa = passo(4, 12, alt) * passo(h * .84, h * .62, y + fine * 40)
    bx, by = np.minimum(np.arange(w), w - 1 - np.arange(w)), np.minimum(np.arange(h), h - 1 - np.arange(h))
    salva(nome, np.dstack([luce] * 3), alfa * passo(0, 24, np.minimum(bx[None, :], by[:, None])))


for i in range(4):
    nuvola(f"nuvole/nuvola{i + 1}.png")


# --- veli: nebulose sottili, da colorare
for i in range(3):
    n = 512
    y, x = np.mgrid[-1:1:n * 1j, -1:1:n * 1j]
    a, b, c = frattale((n, n), 2.3, 2), frattale((n, n), 2.0, 2), frattale((n, n), 2.3, 2)
    t = rng.uniform(0, np.pi)
    u, v = x * np.cos(t) + y * np.sin(t), -x * np.sin(t) + y * np.cos(t)
    v += (a - .5) * 1.1 + .35 * np.sin(u * 2.6)
    forma = np.exp(-(v / .42) ** 2) * passo(1, .25, np.hypot(x, y))
    fili = norma((1 - np.abs(2 * c - 1)) ** 2)
    salva(f"nuvole/velo{i + 1}.png", np.dstack([norma(b * .7 + fili * .4)] * 3), forma * (.55 + .45 * b) * (.75 + .25 * fili))

# --- pianeti: mappe 2:1, senza giunta ai lati
H, W = 512, 1024
lat = (.5 - (np.arange(H) + .5) / H) * np.pi
lon = (np.arange(W) + .5) / W * 2 * np.pi
LAT, LON = np.meshgrid(lat, lon, indexing="ij")
P = np.stack([np.cos(LAT) * np.cos(LON), np.sin(LAT), np.cos(LAT) * np.sin(LON)], -1)
VOL = [frattale((80, 80, 80), 2.6) for _ in range(3)]


def sfera(k, scala, p=None):
    q = ((P if p is None else p) * scala + 7.3) * 12
    i = np.floor(q).astype(int)
    f = q - i
    f = f * f * (3 - 2 * f)
    r = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = np.abs(1 - dx - f[..., 0]) * np.abs(1 - dy - f[..., 1]) * np.abs(1 - dz - f[..., 2])
                r = r + w * VOL[k][(i[..., 0] + dx) % 80, (i[..., 1] + dy) % 80, (i[..., 2] + dz) % 80]
    return r


def fbm(k, s=1., p=None):
    return norma(sum(sfera((k + o) % 3, s * 2.1 ** o, p) * .52 ** o for o in range(5)))


def tinta(x, *colori):
    c = np.array([[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in colori])
    t = np.linspace(0, 1, len(colori))
    return np.dstack([np.interp(x, t, c[:, j]) for j in range(3)])


def crateri(quanti, rmin, rmax):
    r = np.zeros((H, W))
    for _ in range(quanti):
        c = rng.standard_normal(3)
        c /= np.linalg.norm(c)
        raggio = rmin * (rmax / rmin) ** (rng.random() ** 2.2)
        d = np.arccos(np.clip(P @ c, -1, 1)) / raggio
        r += np.where(d < 1, -.55 * (1 - d ** 4), 0) + np.exp(-((d - 1.05) / .16) ** 2) * .8 + np.exp(-np.maximum(d - 1, 0) * 1.6) * .12 * (d > 1)
    return r


n = fbm(0, 1.1)
salva("pianeti/luna.png", tinta(np.clip(.62 - .5 * passo(.5, .68, n) + .12 * (fbm(1, 3) - .5) + .16 * crateri(220, .025, .24), 0, 1),
                                "4a4658", "8c8494", "cfc4bd", "fff3dc"))

w = np.stack([fbm(0, 1.3), fbm(1, 1.3), fbm(2, 1.3)], -1) - .5
b = LAT * 1.0 + w[..., 0] * .22
bande = .5 + .28 * np.sin(b * 11) + .2 * np.sin(b * 23 + 1.3) + .3 * (fbm(1, 2.2, P * [1, 4, 1] + w * .3) - .5)
salva("pianeti/gigante.png", tinta(norma(bande), "7d3f3a", "b9694c", "e0a56f", "f3d3a4", "c98a63"))

vort = fbm(2, 1.2, P + w * .9)
salva("pianeti/tempesta.png", tinta(norma(vort + .25 * np.sin(vort * 26)), "2b0f22", "5a1c34", "93344a", "d07a50", "f0c27a"))

s = fbm(0, .8, P + w * 1.3) * 5 + LAT
salva("pianeti/sogno.png", tinta((np.floor(s % 5) + passo(.38, .62, s % 1)) / 5, "1f5a63", "3f9a94", "f0c98a", "d4687e", "7c3f86", "1f5a63"))

g = fbm(1, 1.5)
crepe = passo(.88, .99, 1 - np.abs(2 * fbm(2, 1.8, P + w * .3) - 1))
salva("pianeti/ghiaccio.png", tinta(np.clip(g * .75 + .2 - crepe * .4, 0, 1), "5d7d92", "9db8c4", "dbe6e4", "ffffff"))

t = fbm(2, .95)
terra = passo(.56, .585, t)[..., None]
mare = tinta(passo(.2, .56, t), "143b57", "1d5b74", "3d8f97")
suolo = tinta(np.clip((t - .56) / .35 + (fbm(0, 3) - .5) * .5, 0, 1), "8fa066", "b99c62", "9a6f4e", "e7dcc6")
nubi = passo(.55, .8, fbm(1, 1.7, P * [1, 1.8, 1] + w * .8))[..., None] * .9
poli = passo(1.18, 1.3, np.abs(LAT) + (g - .5) * .3)[..., None]
c = mare * (1 - terra) + suolo * terra
c = c * (1 - poli) + poli * .95
salva("pianeti/casa.png", c * (1 - nubi) + nubi * np.array([1, .97, .92]))
