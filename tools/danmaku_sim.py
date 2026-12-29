"""Simulador de las cartas del danmaku fuera del juego (sin candado): python -B tools/danmaku_sim.py assets/shared/data/danmaku 12:1 5 [--n 6] [--foto carpeta] [--late 0.2]
Dispara y mueve las balas como DmPattern y DmBullet, y las esquiva un jugador que las ve `--late` segundos tarde. No sabe de DmTricks (tiempo parado, escarcha, tirones...) ni de las oleadas.
Da, por fase: golpes por minuto, balas de media y de pico, y sitio libre alrededor."""
import json, math, sys
import numpy as np
K = 1.25; W, H = 320., 352.; TAU = math.tau; DT = 1 / 30
RAD = dict(orb=10, lasertrail=10, lantern=10, sunflower=18, sunflower_bounce=18, purpleflower=18, ball=4, arrowhead=4, chi=4, rice=2, star=6, icecube=8, giantsnowflake=12, musicnote=9, rock=9, feather=2, cannonball=6, ovallaser=8)
NAN = float('nan')
OPT = np.array([(dx, dy, f) for f in (0, 1) for dx in (-1, 0, 1) for dy in (-1, 0, 1)], float); TIMES = np.array([.06, .14, .24, .36, .5, .65])


class Data:
    def __init__(s, folder):
        P = json.load(open(folder + '/patterns.json', encoding='utf-8')); s.P = P
        s.B = json.load(open('assets/shared/data/danmaku/bullets.json', encoding='utf-8'))
        s.courses = []; s.pats = []; s.ids = {}

    def pat(s, d):
        i = s.ids.get(id(d))
        if i is not None: return i
        i = len(s.pats); s.ids[id(d)] = i
        r = RAD.get(d.get('bullet'), 3.); cap = 0; acr = False; info = s.B.get(d.get('skin', ''))
        if info:
            sc = d.get('skinScale', 1)
            if r > 4: r = min(r, max(4, info.get('size', 16) * sc / 2 - 2))
            cap = info.get('half', 0) * sc; acr = bool(info.get('across'))
        s.pats.append(dict(d=d, r=r, cap=cap, acr=acr, nb=d.get('noBoundsTime', 0)))
        s.courses.append([]); s.courses[i] = [(m, s.pat(m['emit']) if 'emit' in m else -1) for m in d.get('moves', [])]
        return i

    def tables(s):
        M = max([len(c) for c in s.courses] + [1]) + 1; n = len(s.courses)
        T = {k: np.full((n, M), v) for k, v in dict(time=0., to=NAN, mul=NAN, set=NAN, setMul=NAN, curve=0., turn=0., head=NAN, jitter=0., pull=math.pi / 2, force=0., max=0., sync=0.).items()}
        T['aim'] = np.zeros((n, M), bool); T['end'] = np.zeros((n, M), bool); T['emit'] = np.full((n, M), -1); T['len'] = np.array([len(c) for c in s.courses])
        for i, c in enumerate(s.courses):
            for j, (m, e) in enumerate(c):
                for k in m:
                    if k in T and k != 'emit': T[k][i, j] = m[k]
                T['emit'][i, j] = e
        T['r'] = np.array([p['r'] for p in s.pats]); T['cap'] = np.array([p['cap'] for p in s.pats]); T['acr'] = np.array([p['acr'] for p in s.pats]) * (math.pi / 2); T['nb'] = np.array([p['nb'] for p in s.pats], float)
        return T


def shape(d, a):
    if d.get('heart'):
        t = -np.cos(a); r = t * np.sqrt(np.abs(np.sin(a))) / (t + 1.4) - 2 * t + 2; return .3 + .7 * r / 4
    if d.get('poly', 0) > 2:
        side = TAU / d['poly']; t = np.mod(a, side); return math.cos(side / 2) / np.cos(t - side / 2)
    if d.get('petals', 0) > 0: return 1 - d.get('depth', .3) * (.5 - .5 * np.cos(d['petals'] * a))
    return np.ones_like(a)


def volley(d, x, y, px, py, shot, hand, along, rng):
    g = d.get('group', 0); turn = shot // g if g else 0; k = shot % g if g else shot; out = []
    for o in d.get('origins') or [None]:
        ox, oy, side = x, y, hand
        if o:
            bx, by = (0, 0) if o.get('abs') else (px, py) if o.get('near') else (x, y)
            ox, oy = bx + o.get('x', 0) * K, by + o.get('y', 0) * K; side *= o.get('hand', 1)
        if d.get('scatterX'): ox += rng.uniform(-1, 1) * d['scatterX'] * K
        if d.get('scatterY'): oy += rng.uniform(-1, 1) * d['scatterY'] * K
        mi = d.get('mirror', '')
        for m in range(2 if mi == 'both' else 1):
            h = -side if m == 1 or (mi == 'shots' and shot % 2) or (mi == 'groups' and turn % 2) else side
            c = math.atan2(py - oy, px - ox) if d.get('aim') else (math.pi / 2 if along != along else along)
            base = c + h * (d.get('startAngle', 0) + k * d.get('rotStep', 0) + turn * d.get('groupStep', 0))
            L = max(1, int(d.get('layers', 1))); n = max(1, int(d.get('ways', 8))); sp = d.get('speed', 80); arc = d.get('arc', 0)
            for l in range(L):
                v = sp + ((d.get('speedEnd', sp) - sp) * l / (L - 1) if L > 1 else 0) + k * d.get('speedStep', 0); a0 = base + h * d.get('twist', 0) * l
                i = np.arange(n)
                a = (a0 - arc / 2 + arc * i / (n - 1) if n > 1 else np.array([a0])) if arc > 0 else a0 + (i + (.5 if d.get('half') else 0)) / n * TAU
                if d.get('jitter'): a = a + rng.uniform(-1, 1, n) * d['jitter']
                v1 = v * shape(d, a - a0)
                if d.get('speedJitter'): v1 = v1 + rng.uniform(-1, 1, n) * d['speedJitter']
                R = d.get('radius', 0) * K
                out.append((ox + np.cos(a) * R, oy + np.sin(a) * R, a + h * d.get('skew', 0), v1, np.full(n, h), np.full(n, k)))
    return [np.concatenate([o[j] for o in out]) for j in range(6)]


F = ('x', 'y', 'dir', 'pace', 'speed', 'hand', 'order', 'mt', 'mf', 'nb')


class Sim:
    def __init__(s, D, names, seed, T, boss=(160, 75), drift=0, every=8, move_at=None, partners=(), cycle=None, cycle_time=None, focus=80 * K, speed=180 * K, late=.1, bounces=None):
        s.D, s.T = D, T; s.rng = np.random.default_rng(seed); s.b = {f: np.zeros(0) for f in F}; s.pid = np.zeros(0, int); s.mi = np.zeros(0, int)
        s.px, s.py = 160. + s.rng.uniform(-40, 40), 322.; s.home = 296 + s.rng.uniform(-26, 18); s.lean = s.rng.uniform(-34, 34); s.bx, s.by = boss; s.drift, s.every = drift, every; s.mt0 = move_at; s.names = names; s.cycle, s.ct = cycle, cycle_time
        s.eng = [[D.P[n], None, 0, 0, 0, (0, 0)] for n in names if n in D.P]
        for e in s.eng: e[1] = e[0].get('cooldown', 1) - e[0].get('delay', 0)
        for p in partners:
            for n in p.get('patterns', []):
                if n in D.P: s.eng.append([D.P[n], D.P[n].get('cooldown', 1) - D.P[n].get('delay', 0), 0, p.get('x', 0) * K, p.get('y', 0) * K, (0, 0)])
        s.t = 0; s.hits = 0; s.safe = 0; s.focus, s.fast = focus, speed; s.think = 0; s.mv = (0, 0, False); s.late = late * s.rng.uniform(.75, 1.25); s.old = []; s.avg = []; s.near = []; s.bgoal = s.bx; s.bclock = every - (move_at or every); s.lasers = []; s.lhits = 0

    def add(s, pid, r):
        n = len(r[0])
        if n == 0 or len(s.pid) > 1100: return
        new = dict(x=r[0], y=r[1], dir=r[2], pace=r[3], speed=r[3], hand=r[4], order=r[5], mt=np.full(n, -1.), mf=r[3], nb=np.full(n, s.T['nb'][pid]))
        for f in F: s.b[f] = np.concatenate([s.b[f], np.asarray(new[f], float)])
        s.pid = np.concatenate([s.pid, np.full(n, pid)]); s.mi = np.concatenate([s.mi, np.zeros(n, int)])

    def keep(s, k):
        for f in F: s.b[f] = s.b[f][k]
        s.pid = s.pid[k]; s.mi = s.mi[k]

    def fly(s):
        b, T, dt = s.b, s.T, DT; n = len(s.pid)
        if n == 0: return
        todo = s.mi < T['len'][s.pid]; rel = []; dead = np.zeros(n, bool)
        for _ in range(4):
            i = np.nonzero(todo)[0]
            if len(i) == 0: break
            p, j = s.pid[i], s.mi[i]; g = lambda k: T[k][p, j]
            st = b['mt'][i] < 0
            if st.any():
                q = i[st]; pp, jj = p[st], j[st]; g2 = lambda k: T[k][pp, jj]
                aim = g2('aim'); head = g2('head'); tn = g2('turn') * b['hand'][q]
                d = np.where(aim, np.arctan2(s.py - b['y'][q], s.px - b['x'][q]) + tn, np.where(np.isnan(head), b['dir'][q] + tn, head)); d = d + s.rng.uniform(-1, 1, len(q)) * g2('jitter')
                st1, sm = g2('set'), g2('setMul'); pa = np.where(~np.isnan(st1), st1, np.where(~np.isnan(sm), b['speed'][q] * sm, b['pace'][q]))
                b['dir'][q] = d; b['pace'][q] = pa; b['mf'][q] = pa; b['mt'][q] = 0
                em = g2('emit'); [rel.append((q[z], em[z])) for z in np.nonzero(em >= 0)[0]]; dead[q[g2('end')]] = True
            to, mul = g('to'), g('mul'); mf = b['mf'][i]; goal = np.where(~np.isnan(to), to, np.where(~np.isnan(mul), b['speed'][i] * mul, mf)); last = g('time') - g('sync') * b['order'][i]
            z = last <= 0; q = i[z]
            b['pace'][q] = np.where(goal[z] != mf[z], goal[z], b['pace'][q]); s.mi[q] += 1; b['mt'][q] = -1
            r = ~z; q = i[r]; b['mt'][q] += dt; f = g('force')[r]
            fo = f != 0; qq = q[fo]
            if len(qq):
                pl, mx = g('pull')[r][fo], g('max')[r][fo]; ax = np.cos(b['dir'][qq]) * b['pace'][qq] + np.cos(pl) * f[fo] * dt; ay = np.sin(b['dir'][qq]) * b['pace'][qq] + np.sin(pl) * f[fo] * dt
                b['pace'][qq] = np.where(mx > 0, np.minimum(np.hypot(ax, ay), np.where(mx > 0, mx, 1e9)), np.hypot(ax, ay)); b['dir'][qq] = np.arctan2(ay, ax)
            nf = ~fo; qq = q[nf]; b['dir'][qq] += g('curve')[r][nf] * b['hand'][qq] * dt; gg, mm = goal[r][nf], mf[r][nf]
            b['pace'][qq] = np.where(gg != mm, mm + (gg - mm) * np.minimum(1, b['mt'][qq] / last[r][nf]), b['pace'][qq])
            fin = b['mt'][q] >= last[r]; s.mi[q[fin]] += 1; b['mt'][q[fin]] = -1
            todo = np.zeros(n, bool); todo[i[z]] = True; todo &= s.mi < T['len'][s.pid]
        b['x'] += np.cos(b['dir']) * b['pace'] * K * dt; b['y'] += np.sin(b['dir']) * b['pace'] * K * dt; b['nb'] -= dt
        out = [(s.D.pats[e]['d'], e, b['x'][q], b['y'][q], b['hand'][q], b['dir'][q]) for q, e in rel]
        x, y = b['x'], b['y']; s.keep(~dead & ((b['nb'] > 0) | ((x > -40) & (x < W + 40) & (y > -50) & (y < H + 40))))
        for d, e, x, y, h, a in out: s.add(e, volley(d, x, y, s.px, s.py, 0, h, a, s.rng))

    def fire(s, dt):
        for e in s.eng:
            d = e[0]; e[1] += dt; g = d.get('group', 0); wait = d.get('rest', 1) if g and e[2] and e[2] % g == 0 else d.get('cooldown', 1)
            if e[1] + 1e-4 < wait or (d.get('maxShots', 0) and e[2] >= d['maxShots']): continue
            e[1] = 0
            if not d.get('lock') or not g or e[2] % g == 0: e[5] = (s.px, s.py)
            r = volley(d, s.bx + e[3], s.by + e[4], *e[5], e[2], 1, NAN, s.rng); e[2] += 1
            if d.get('bullet') == 'laser': s.lasers += [(s.t + d.get('warnDuration', 1), s.t + d.get('warnDuration', 1) + d.get('activeDuration', .5), r[0][i], r[1][i], r[2][i]) for i in range(len(r[0]))]
            else: s.add(s.D.pat(d), r)

    def step(s):
        s.t += DT
        if s.cycle:
            tt = s.ct if isinstance(s.ct, list) else [s.ct or 6] * len(s.cycle); u = s.t % sum(tt); i = 0
            while u >= tt[i]: u -= tt[i]; i += 1
            if s.cyc_now != i:
                s.cyc_now = i; s.eng = [[s.D.P[n], s.D.P[n].get('cooldown', 1) - s.D.P[n].get('delay', 0), 0, 0, 0, (0, 0)] for n in s.cycle[i] if n in s.D.P]
        s.bclock += DT
        if s.drift and s.bclock >= s.every: s.bclock = 0; s.bgoal = 160 + (s.rng.choice([-1, 1]) * s.drift * K if abs(s.bgoal - 160) < 5 else 0)
        s.bx += max(-60 * DT, min(60 * DT, s.bgoal - s.bx))
        s.fire(DT / 2); s.fire(DT / 2); s.fly(); s.lasers = [l for l in s.lasers if l[1] > s.t]
        b = s.b; r = s.T['r'][s.pid]; cap = s.T['cap'][s.pid]; acr = s.T['acr'][s.pid]
        s.old.append((b['x'].copy(), b['y'].copy(), b['dir'].copy(), b['pace'].copy(), r, cap, acr)); s.old = s.old[-1 - round(s.late / DT):]
        s.safe -= DT; s.think -= DT
        if s.think <= 0: s.think = .05; s.choose()
        dx, dy, f = s.mv; v = (s.focus if f else s.fast) * (.7071 if dx and dy else 1) * DT
        s.px = min(W - 12, max(12, s.px + dx * v)); s.py = min(H - 16, max(150, s.py + dy * v))
        s.avg.append(len(s.pid))
        if len(s.pid):
            ex, ey = s.px - b['x'], s.py - b['y']; w = b['dir'] + acr; a = np.clip(ex * np.cos(w) + ey * np.sin(w), -cap, cap); dd = np.hypot(ex - np.cos(w) * a, ey - np.sin(w) * a) - r - 1
            s.near.append(int((np.hypot(ex, ey) < 62).sum()))
            if s.safe <= 0 and (dd <= 0).any(): s.hits += 1; s.safe = 3.; far = np.hypot(ex, ey) > 90; s.keep(far)
        if s.safe <= 0:
            for a0, a1, x, y, a in s.lasers:
                if a0 <= s.t < a1 and (s.px - x) * math.cos(a) + (s.py - y) * math.sin(a) > 0 and abs(-(s.px - x) * math.sin(a) + (s.py - y) * math.cos(a)) < 6: s.hits += 1; s.lhits += 1; s.safe = 3.; break

    def choose(s):
        x, y, d, v, r, cap, acr = s.old[0]; L = s.late
        m = (np.abs(x - s.px) < 110) & (np.abs(y - s.py) < 130); x, y, d, v, r, cap, acr = x[m], y[m], d[m], v[m] * K, r[m], cap[m], acr[m]; lx, ly, _ = s.mv; c, q = np.cos(d) * v, np.sin(d) * v
        sp = np.where(OPT[:, 2] > 0, s.focus, s.fast) * np.where((OPT[:, 0] != 0) & (OPT[:, 1] != 0), .7071, 1)
        mm = sp[:, None] * np.minimum(TIMES, .3); X = np.clip(s.px + OPT[:, :1] * mm, 12, W - 12); Y = np.clip(s.py + OPT[:, 1:2] * mm, 150, H - 16)
        cost = .4 * OPT[:, 2] + (np.abs(OPT[:, 0] - lx) + np.abs(OPT[:, 1] - ly)) * .25 + np.abs(X[:, -1] - s.bx - s.lean) * .035 + np.abs(Y[:, -1] - s.home) * .05
        if len(x):
            bx = x[None] + c[None] * (TIMES[:, None] + L); by = y[None] + q[None] * (TIMES[:, None] + L)
            ex, ey = X[:, :, None] - bx[None], Y[:, :, None] - by[None]; e = np.sqrt(ex ** 2 + ey ** 2) - r
            if cap.any():
                cw, sw = np.cos(d + acr), np.sin(d + acr); a = np.clip(ex * cw + ey * sw, -cap, cap); e = np.sqrt((ex - cw * a) ** 2 + (ey - sw * a) ** 2) - r
            cost = cost + (np.where(e < 4, 80., np.where(e < 26, 26 / (np.maximum(e, 4) + 3), 0)) * (1.2 - TIMES)[None, :, None]).sum((1, 2))
        for a0, a1, lx0, ly0, la in s.lasers:
            on = (a0 - .8 < s.t + TIMES) & (s.t + TIMES < a1)
            if on.any(): cost = cost + 60 * (on[None] & (np.abs(-(X - lx0) * math.sin(la) + (Y - ly0) * math.cos(la)) < 11)).sum(1)
        i = int(np.argmin(cost)); s.mv = (int(OPT[i, 0]), int(OPT[i, 1]), bool(OPT[i, 2]))


def phase_args(ph):
    pats = ph.get('patterns') or []; cyc = None
    if ph.get('cycleTime') is not None and pats:
        n = len(pats); cyc = [[p] if isinstance(p, str) else p for p in pats]
    a = dict(boss=((ph['at'][0] * K, ph['at'][1] * K) if 'at' in ph else (160, 75)), drift=ph.get('drift', 0) if ph.get('move', 'drift') == 'drift' else 0, every=ph.get('every', 8), move_at=ph.get('moveAt'), partners=ph.get('partners', []), cycle=cyc, cycle_time=ph.get('cycleTime'))
    names = [n for p in pats for n in ([p] if isinstance(p, str) else p)]
    for k in ('recall',):
        if k in ph: names = names + ph[k]['reimu0']['patterns']
    return names, a


def run(folder, castle, i, n, secs=None, shot=None, late=.1):
    D = Data(folder); c = json.load(open(f'{folder}/castle{castle}.json', encoding='utf-8')); ph = c['phases'][i]; names, a = phase_args(ph)
    for x in names + [q for p in ph.get('partners', []) for q in p.get('patterns', [])]:
        if x in D.P: D.pat(D.P[x])
    T = D.tables(); secs = secs or min(ph['time'], 26); H1, A, P, N, LH = 0, [], 0, [], 0
    for seed in range(n):
        s = Sim(D, [] if a['cycle'] else names, seed, T, late=late, **a); s.cyc_now = -1
        for _ in range(int(secs / DT)):
            s.step()
            if shot and seed == 0 and any(abs(s.t - t) < DT / 2 for t in shot[1]): snap(s, f'{shot[0]}/c{castle}_{i}_{s.t:.0f}.png')
        H1 += s.hits; LH += s.lhits; A += s.avg; P = max(P, max(s.avg)); N += s.near
    return dict(c=castle, i=i, name=ph.get('name', ''), hits=H1 / (n * secs) * 60, avg=float(np.mean(A)), peak=P, near=float(np.mean(N)) if N else 0, near90=float(np.percentile(N, 90)) if N else 0, laser=LH)


def snap(s, path):
    from PIL import Image, ImageDraw
    im = Image.new('RGB', (320, 352), (14, 12, 24)); d = ImageDraw.Draw(im); r = s.T['r'][s.pid]
    pal = [(255, 120, 120), (120, 200, 255), (255, 230, 110), (140, 255, 150), (220, 150, 255)]
    for x, y, rr, p in zip(s.b['x'], s.b['y'], r, s.pid): q = max(2.5, rr); d.ellipse((x - q, y - q, x + q, y + q), fill=pal[p % 5])
    d.ellipse((s.bx - 8, s.by - 8, s.bx + 8, s.by + 8), outline=(255, 255, 255)); d.ellipse((s.px - 3, s.py - 3, s.px + 3, s.py + 3), fill=(255, 0, 0)); im.save(path)


if __name__ == '__main__':
    av = sys.argv[1:]; n = 6; shot = None; late = .2
    if '--n' in av: i = av.index('--n'); n = int(av[i + 1]); del av[i:i + 2]
    if '--late' in av: i = av.index('--late'); late = float(av[i + 1]); del av[i:i + 2]
    if '--foto' in av: i = av.index('--foto'); shot = (av[i + 1], [3, 6, 9, 14]); del av[i:i + 2]
    for q in av[1:]:
        c, _, f = q.partition(':'); L = len(json.load(open(f'{av[0]}/castle{c}.json', encoding='utf-8'))['phases'])
        for i in ([int(f)] if f else range(L)):
            r = run(av[0], c, i, n, shot=shot, late=late); print('c%-2s %d  %5.1f golpes/min  media %4.0f  pico %4d  cerca %4.1f / %4.1f  laser %d  %s' % (c, i, r['hits'], r['avg'], r['peak'], r['near'], r['near90'], r['laser'], r['name']), flush=True)
