#!/usr/bin/env python3
"""Construye los fondos propios de Amatista (3840x2160): geoda, valle, facetas y
cristales.

Uso: construir-fondos.py <carpeta>
     Escribe amatista-{geoda,valle,facetas,cristales}.svg en <carpeta>. Para pasarlos a
     PNG (como los de assets/):
       rsvg-convert amatista-geoda.svg -o geoda.png
       magick geoda.png -strip -define png:compression-level=9 assets/amatista-geoda.png
Solo usa la biblioteca estándar; el azar tiene semilla fija, así que el
resultado es siempre el mismo.
"""
import math, random, sys, os

W, H = 3840, 2160
OUT = sys.argv[1]


def hx(c):
    c = c.lstrip('#')
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def mezcla(a, b, t):
    a, b = hx(a) if isinstance(a, str) else a, hx(b) if isinstance(b, str) else b
    t = max(0.0, min(1.0, t))
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def rampa(paradas, t):
    # paradas: [(t, color)], t en orden
    t = max(paradas[0][0], min(paradas[-1][0], t))
    for (t0, c0), (t1, c1) in zip(paradas, paradas[1:]):
        if t <= t1:
            return mezcla(c0, c1, (t - t0) / (t1 - t0) if t1 > t0 else 0)
    return hx(paradas[-1][1])


def luz(c, f):
    # f > 0 aclara hacia blanco, f < 0 oscurece
    c = hx(c) if isinstance(c, str) else c
    return mezcla(c, (255, 255, 255), f) if f >= 0 else mezcla(c, (0, 0, 0), -f)


def rgb(c):
    return '#%02x%02x%02x' % c


def poli(pts, fill, extra=''):
    d = ' '.join('%.1f,%.1f' % p for p in pts)
    return '<polygon points="%s" fill="%s" %s/>' % (d, fill, extra)


def estrellas(rnd, n, zona=None, evitar=None):
    s = []
    for _ in range(n):
        x, y = rnd.uniform(0, W), rnd.uniform(0, H if zona is None else zona)
        if evitar and math.hypot(x - evitar[0], y - evitar[1]) < evitar[2]:
            continue
        r = rnd.choice([1.4, 1.8, 2.2, 2.6, 3.4])
        o = rnd.uniform(0.25, 0.9)
        s.append('<circle cx="%.0f" cy="%.0f" r="%.1f" fill="#f3eaff" opacity="%.2f"/>' % (x, y, r, o))
    return '\n'.join(s)


def destello(x, y, r, o):
    # Estrella de cuatro puntas
    k = r * 0.18
    pts = [(x, y - r), (x + k, y - k), (x + r, y), (x + k, y + k), (x, y + r), (x - k, y + k), (x - r, y), (x - k, y - k)]
    return poli(pts, '#ffffff', 'opacity="%.2f"' % o)


def svg(cuerpo, defs=''):
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">'
            '<defs>%s</defs>%s</svg>') % (W, H, W, H, defs, cuerpo)


# ---------------------------------------------------------------- Geoda
def geoda():
    rnd = random.Random(7)
    cx, cy, R = 2960, 1500, 1180
    fases = [(k, rnd.uniform(0, 6.283), 0.075 / k ** 0.8) for k in range(2, 11)]

    def ruido(t):
        return sum(a * math.sin(k * t + f) for k, f, a in fases)

    def contorno(esc, extra=0.0, n=420):
        pts = []
        for i in range(n):
            t = i / n * 2 * math.pi
            r = R * esc * (1 + ruido(t) * (1 + extra))
            pts.append((cx + r * math.cos(t), cy + r * math.sin(t) * 0.82))
        return pts

    defs = '''
    <radialGradient id="cielo" cx="0.75" cy="0.7" r="0.85">
      <stop offset="0" stop-color="#3a2858"/><stop offset="0.55" stop-color="#1f1631"/><stop offset="1" stop-color="#110b1b"/>
    </radialGradient>
    <radialGradient id="hueco" cx="0.5" cy="0.5" r="0.5">
      <stop offset="0" stop-color="#0d0716" stop-opacity="0.55"/><stop offset="0.5" stop-color="#140b22" stop-opacity="0.25"/>
      <stop offset="1" stop-color="#140b22" stop-opacity="0"/>
    </radialGradient>
    <filter id="halo" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="140"/></filter>
    <filter id="sombra" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="40"/></filter>
    '''
    capas = ['<rect width="%d" height="%d" fill="url(#cielo)"/>' % (W, H), estrellas(rnd, 260)]
    # Halo y sombra
    capas.append('<ellipse cx="%d" cy="%d" rx="%d" ry="%d" fill="#8a5cd6" opacity="0.38" filter="url(#halo)"/>' % (cx, cy, R * 1.05, R))
    capas.append(poli([(x + 30, y + 50) for x, y in contorno(1.0)], '#06030b', 'opacity="0.55" filter="url(#sombra)"'))
    # Roca y bandas de ágata, de fuera a dentro
    bandas = [(1.000, '#3a3044', 0.0), (0.985, '#463a52', 0.05), (0.94, '#5a4a6c', 0.2), (0.925, '#8d7aa8', 0.28),
              (0.915, '#c8b8e4', 0.32), (0.905, '#6f569a', 0.38), (0.885, '#4b3478', 0.48), (0.872, '#a58cd6', 0.54),
              (0.865, '#5c3f92', 0.58), (0.80, '#2b1b47', 0.7)]
    for esc, col, ex in bandas:
        capas.append(poli(contorno(esc, ex), col))
    # Textura de la roca: vetas finas
    for _ in range(40):
        t0 = rnd.uniform(0, 6.283)
        e = rnd.uniform(0.94, 0.995)
        pts = [(cx + R * e * (1 + ruido(t)) * math.cos(t), cy + R * e * (1 + ruido(t)) * math.sin(t) * 0.82)
               for t in [t0 + i * 0.01 for i in range(rnd.randint(8, 30))]]
        capas.append('<polyline points="%s" fill="none" stroke="#5e4d70" stroke-width="3" opacity="0.6"/>'
                     % ' '.join('%.1f,%.1f' % p for p in pts))

    # Cristales, recortados por la cavidad
    cav = contorno(0.80, 0.7)
    defs += '<clipPath id="cavidad"><polygon points="%s"/></clipPath>' % ' '.join('%.1f,%.1f' % p for p in cav)
    cristales = []
    ld = math.radians(-135)  # luz desde arriba a la izquierda
    for _ in range(170):
        t = rnd.uniform(0, 2 * math.pi)
        rb = R * 0.80 * (1 + ruido(t) * 1.7) * rnd.uniform(1.0, 1.06)
        bx, by = cx + rb * math.cos(t), cy + rb * math.sin(t) * 0.82
        ang = math.atan2(cy - by, cx - bx) + rnd.gauss(0, 0.13)
        L = rb * rnd.uniform(0.2, 0.62) * rnd.choice([1, 1, 1, 1.4])
        w = rnd.uniform(60, 120) * (0.6 + L / (R * 0.5))
        dx, dy = math.cos(ang), math.sin(ang)
        nx, ny = -dy, dx
        hombro = L * rnd.uniform(0.72, 0.84)
        bl, br = (bx + nx * w / 2, by + ny * w / 2), (bx - nx * w / 2, by - ny * w / 2)
        sl = (bl[0] + dx * hombro, bl[1] + dy * hombro)
        sr = (br[0] + dx * hombro, br[1] + dy * hombro)
        tip = (bx + dx * L, by + dy * L)
        mb, ms = (bx, by), (bx + dx * hombro, by + dy * hombro)
        # Tono: más claro cuanto más largo (más cerca del centro, recibe la luz)
        base = rampa([(0, '#4a2c7e'), (0.5, '#7c4fc0'), (1, '#b48af0')], L / (R * 0.5) * rnd.uniform(0.75, 1.1))
        frente = math.cos(ang - ld)
        a = 0.18 * frente
        c1, c2 = luz(base, 0.10 + a), luz(base, -0.22 + a)
        p1, p2 = luz(base, 0.42 + a), luz(base, 0.05 + a)
        cristales.append((L, [poli([bl, sl, ms, mb], rgb(c1)), poli([mb, ms, sr, br], rgb(c2)),
                              poli([sl, tip, ms], rgb(p1)), poli([ms, tip, sr], rgb(p2)),
                              '<polyline points="%.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="none" stroke="#f3eaff" stroke-width="2" opacity="0.35"/>'
                              % (sl[0], sl[1], tip[0], tip[1], sr[0], sr[1])], tip))
    cristales.sort(key=lambda c: -c[0])
    grupo = ['<g clip-path="url(#cavidad)">', poli(cav, '#24163c')]
    for _, partes, _ in cristales:
        grupo += partes
    grupo.append('<ellipse cx="%d" cy="%d" rx="%d" ry="%d" fill="url(#hueco)"/>' % (cx, cy, R * 0.78, R * 0.72))
    grupo.append('</g>')
    capas += grupo
    # Destellos en algunas puntas
    for _, _, tip in rnd.sample(cristales, 14):
        capas.append(destello(tip[0], tip[1], rnd.uniform(14, 34), rnd.uniform(0.5, 0.95)))
    return svg('\n'.join(capas), defs)


# ---------------------------------------------------------------- Valle
def valle():
    rnd = random.Random(21)
    agua = 1560
    luna = (2760, 520, 150)
    defs = '''
    <linearGradient id="cielo" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#0f0a1a"/><stop offset="0.45" stop-color="#261a40"/>
      <stop offset="0.72" stop-color="#5a3a86"/><stop offset="0.73" stop-color="#5a3a86"/><stop offset="1" stop-color="#1a1230"/>
    </linearGradient>
    <linearGradient id="agua" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#1c1233" stop-opacity="0.35"/><stop offset="1" stop-color="#0d0818" stop-opacity="0.92"/>
    </linearGradient>
    <filter id="brillo" x="-200%" y="-200%" width="500%" height="500%"><feGaussianBlur stdDeviation="90"/></filter>
    <filter id="niebla" x="-10%" y="-50%" width="120%" height="200%"><feGaussianBlur stdDeviation="50"/></filter>
    <filter id="ondas" x="-5%" y="-5%" width="110%" height="110%"><feGaussianBlur stdDeviation="3 10"/></filter>
    '''
    capas = ['<rect width="%d" height="%d" fill="url(#cielo)"/>' % (W, H), estrellas(rnd, 320, agua - 200, luna)]
    lx, ly, lr = luna
    capas.append('<circle cx="%d" cy="%d" r="%d" fill="#c9a6ff" opacity="0.45" filter="url(#brillo)"/>' % (lx, ly, lr * 2.6))
    capas.append('<circle cx="%d" cy="%d" r="%d" fill="#f3eaff"/>' % (lx, ly, lr))
    capas.append('<circle cx="%d" cy="%d" r="%d" fill="#e2d2ff" opacity="0.7"/>' % (lx + 40, ly - 20, lr * 0.22))
    capas.append('<circle cx="%d" cy="%d" r="%d" fill="#e2d2ff" opacity="0.6"/>' % (lx - 55, ly + 45, lr * 0.14))

    def cordillera(n, alto, ancho, claro, oscuro, semilla, x0=-200, x1=W + 200):
        r = random.Random(semilla)
        picos = []
        x = x0
        while x < x1:
            h = alto * r.uniform(0.45, 1.0)
            w = ancho * r.uniform(0.6, 1.2) * (0.5 + h / alto * 0.5)
            picos.append((x, h, w))
            x += w * r.uniform(0.55, 0.95)
        r.shuffle(picos)
        picos.sort(key=lambda p: p[1])  # bajos detrás de los altos
        out = []
        for x, h, w in picos:
            tip = (x + r.uniform(-0.08, 0.08) * w, agua - h)
            izq, der = (x - w / 2, agua), (x + w / 2, agua)
            medio = (x + w * r.uniform(-0.05, 0.18), agua)
            hombro = (tip[0] + w * r.uniform(0.02, 0.1), agua - h * r.uniform(0.55, 0.75))
            tono = r.uniform(-0.05, 0.05)
            out.append(poli([izq, tip, hombro, medio], rgb(luz(claro, tono))))
            out.append(poli([medio, hombro, tip, der], rgb(luz(oscuro, tono))))
            out.append(poli([tip, hombro, medio], rgb(luz(claro, tono + 0.12)), 'opacity="0.5"'))
        return '\n'.join(out)

    montes = [
        cordillera(0, 700, 560, '#6f58a0', '#54407f', 3),
        cordillera(1, 470, 400, '#5f40a0', '#3d2870', 5),
        cordillera(2, 280, 280, '#46297a', '#2a184a', 9),
    ]
    # Cristales del primer plano, a la izquierda, como en el fondo original
    frente = []
    r = random.Random(33)
    for i in range(9):
        bx = 260 + i * 120 + r.uniform(-50, 50)
        h = r.uniform(260, 720) * (1 - abs(i - 3) / 7)
        w = r.uniform(110, 170)
        inc = math.radians(r.uniform(-16, 16))
        dx, dy = math.sin(inc), -math.cos(inc)
        nx, ny = -dy, dx
        b = (bx, agua + 30)
        bl, br = (b[0] - nx * w / 2, b[1] - ny * w / 2), (b[0] + nx * w / 2, b[1] + ny * w / 2)
        hh = h * 0.78
        sl, sr = (bl[0] + dx * hh, bl[1] + dy * hh), (br[0] + dx * hh, br[1] + dy * hh)
        tip = (b[0] + dx * h, b[1] + dy * h)
        mb, ms = (b[0] + nx * w * 0.08, b[1] + ny * w * 0.08), (b[0] + nx * w * 0.08 + dx * hh, b[1] + ny * w * 0.08 + dy * hh)
        base = '#8a5ad0'
        frente.append((h, [poli([bl, sl, ms, mb], rgb(luz(base, 0.08))), poli([mb, ms, sr, br], rgb(luz(base, -0.25))),
                           poli([sl, tip, ms], rgb(luz(base, 0.38))), poli([ms, tip, sr], rgb(luz(base, 0.08)))]))
    frente.sort(key=lambda c: c[0])
    montes.append('\n'.join(p for _, ps in frente for p in ps))

    tierra = '\n'.join(montes)
    capas.append('<ellipse cx="%d" cy="%d" rx="%d" ry="%d" fill="#b98cff" opacity="0.28" filter="url(#niebla)"/>' % (W / 2, agua - 60, W * 0.55, 140))
    capas.append(tierra)
    # Reflejo en el agua
    capas.append('<g transform="translate(0,%d) scale(1,-1)" opacity="0.42" filter="url(#ondas)">%s</g>' % (2 * agua, tierra))
    capas.append('<rect x="0" y="%d" width="%d" height="%d" fill="url(#agua)"/>' % (agua, W, H - agua))
    # Camino de luz de la luna sobre el agua
    for i in range(46):
        y = agua + 18 + i * 13 + rnd.uniform(-4, 4)
        ancho = rnd.uniform(40, 260) * (0.4 + i / 46)
        capas.append('<rect x="%.0f" y="%.0f" width="%.0f" height="3" rx="1.5" fill="#f3eaff" opacity="%.2f"/>'
                     % (lx - ancho / 2 + rnd.uniform(-60, 60), y, ancho, rnd.uniform(0.12, 0.45)))
    capas.append('<rect x="0" y="%d" width="%d" height="2" fill="#d0a8ff" opacity="0.35"/>' % (agua, W))
    return svg('\n'.join(capas), defs)


# ---------------------------------------------------------------- Facetas
def facetas():
    rnd = random.Random(42)
    paso = 190
    cols, filas = W // paso + 3, H // paso + 3
    luzp = (W * 0.72, H * 0.30)
    pts = {}
    for j in range(filas):
        for i in range(cols):
            x, y = (i - 1) * paso, (j - 1) * paso
            if 0 < i < cols - 1 and 0 < j < filas - 1:
                x += rnd.uniform(-0.38, 0.38) * paso
                y += rnd.uniform(-0.38, 0.38) * paso
            pts[i, j] = (x, y)
    rampa_c = [(0, '#c4a0fa'), (0.18, '#9468dc'), (0.42, '#6a43ad'), (0.7, '#34225a'), (1, '#140d22')]
    defs = '''
    <radialGradient id="vineta" cx="0.5" cy="0.5" r="0.75">
      <stop offset="0.55" stop-color="#0b0614" stop-opacity="0"/><stop offset="1" stop-color="#0b0614" stop-opacity="0.65"/>
    </radialGradient>
    <linearGradient id="haz" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#ffffff" stop-opacity="0"/><stop offset="0.5" stop-color="#ffffff" stop-opacity="0.10"/>
      <stop offset="1" stop-color="#ffffff" stop-opacity="0"/>
    </linearGradient>
    <filter id="suave"><feGaussianBlur stdDeviation="60"/></filter>
    '''
    capas = []
    lmax = math.hypot(W, H) * 0.62
    for j in range(filas - 1):
        for i in range(cols - 1):
            a, b, c, d = pts[i, j], pts[i + 1, j], pts[i + 1, j + 1], pts[i, j + 1]
            tris = [(a, b, c), (a, c, d)] if rnd.random() < 0.5 else [(a, b, d), (b, c, d)]
            for t in tris:
                gx = sum(p[0] for p in t) / 3
                gy = sum(p[1] for p in t) / 3
                dist = math.hypot(gx - luzp[0], (gy - luzp[1]) * 1.25) / lmax
                # Normal falsa: cuánto mira la faceta hacia la luz
                (x1, y1), (x2, y2), (x3, y3) = t
                orient = ((x2 - x1) * (y3 - y1) - (y2 - y1) * (x3 - x1))
                ang = math.atan2(gy - luzp[1], gx - luzp[0])
                var = rnd.uniform(-0.09, 0.09) + 0.05 * math.sin(ang * 3 + gx / 400)
                col = luz(rampa(rampa_c, dist), var)
                capas.append(poli(t, rgb(col), 'stroke="%s" stroke-width="1.2" stroke-linejoin="round"' % rgb(col)))
    # Aristas claras en algunas facetas cerca de la luz
    for (i, j), p in pts.items():
        if (i + 1, j + 1) in pts and rnd.random() < 0.10:
            q = pts[i + 1, j + 1] if rnd.random() < 0.5 else pts.get((i + 1, j), p)
            dist = math.hypot(p[0] - luzp[0], p[1] - luzp[1]) / lmax
            if dist < 0.45:
                capas.append('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="#f3eaff" stroke-width="2" opacity="%.2f"/>'
                             % (p[0], p[1], q[0], q[1], 0.45 * (1 - dist / 0.45)))
    capas.append('<circle cx="%.0f" cy="%.0f" r="420" fill="#e8d6ff" opacity="0.14" filter="url(#suave)"/>' % luzp)
    capas.append('<polygon points="%d,0 %d,0 %d,%d %d,%d" fill="url(#haz)"/>' % (W * 0.35, W * 0.55, W * 0.9, H, W * 0.6, H))
    capas.append('<rect width="%d" height="%d" fill="url(#vineta)"/>' % (W, H))
    for _ in range(10):
        capas.append(destello(rnd.uniform(W * 0.45, W * 0.95), rnd.uniform(H * 0.08, H * 0.6), rnd.uniform(10, 26), rnd.uniform(0.4, 0.85)))
    return svg('\n'.join(capas), defs)


# -------------------------------------------------------------- Cristales
def cristales():
    """Racimos de prismas en las esquinas, sobre un fondo casi liso."""
    rnd = random.Random(11)
    fondo = '#17111f'
    capas = ['<rect width="%d" height="%d" fill="%s"/>' % (W, H, fondo)]

    def cristal(x, y, ang, largo, ancho, k):
        # Prisma de tres caras visibles con punta tallada; (x, y) es la base
        s, c = math.sin(ang), math.cos(ang)
        a, b, h, p = -ancho / 2, ancho / 2, largo * 0.74, ancho * 0.13
        m1, m2 = -ancho * 0.2, ancho * 0.24
        caras = [
            ([(a, 0), (m1, 0), (m1, h * 0.94), (a, h)], 0.13),
            ([(m1, 0), (m2, 0), (m2, h * 0.9), (m1, h * 0.94)], 0.24),
            ([(m2, 0), (b, 0), (b, h * 1.02), (m2, h * 0.9)], 0.08),
            ([(a, h), (m1, h * 0.94), (p, largo)], 0.20),
            ([(m1, h * 0.94), (m2, h * 0.9), (p, largo)], 0.34),
            ([(m2, h * 0.9), (b, h * 1.02), (p, largo)], 0.15)]
        borde = rgb(mezcla(fondo, '#c9a2ff', 0.30 * k))
        for pts, f in caras:
            capas.append(poli([(x + u * c + v * s, y + u * s - v * c) for u, v in pts],
                              rgb(mezcla(fondo, '#a070f0', f * k)),
                              'stroke="%s" stroke-width="2.4" stroke-linejoin="round"' % borde))

    def racimo(x, y, giro, n, talla, k):
        c = [(rnd.uniform(-1, 1), rnd.random()) for _ in range(n)]
        # Los laterales primero: el del centro, más alto, queda delante
        for t, q in sorted(c + [(0.04, 1)], key=lambda e: -abs(e[0])):
            largo = talla * (1 - 0.55 * abs(t)) * (0.72 + 0.28 * q)
            cristal(x + t * talla * 0.42 * math.cos(giro), y + t * talla * 0.42 * math.sin(giro),
                    giro + t * 0.95, largo, largo * 0.24, k)

    racimo(3195, 2250, -0.10, 13, 1200, 1.0)
    racimo(2340, 2280, 0.06, 7, 495, 0.7)
    racimo(255, 2265, 0.22, 8, 600, 0.7)
    racimo(3960, 390, -1.75, 7, 645, 0.55)
    return svg('\n'.join(capas), '')


for nombre, f in [('amatista-geoda', geoda), ('amatista-valle', valle), ('amatista-facetas', facetas),
                  ('amatista-cristales', cristales)]:
    with open(os.path.join(OUT, nombre + '.svg'), 'w') as fh:
        fh.write(f())
    print(nombre)
