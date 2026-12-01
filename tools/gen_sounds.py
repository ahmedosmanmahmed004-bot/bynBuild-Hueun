import math, os, random, struct, wave

SR = 22050


def write(path, buf):
    mx = max(1e-9, max(abs(s) for s in buf))
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(
            struct.pack("<h", int(max(-1.0, min(1.0, s / mx * 0.85)) * 32767)) for s in buf))


def mk(sec):
    return [0.0] * int(sec * SR)


def tone(buf, start, dur, freq, amp=1.0, decay=4.0, partials=((1, 1.0),)):
    s0 = int(start * SR)
    for i in range(int(dur * SR)):
        if s0 + i >= len(buf):
            break
        t = i / SR
        env = math.exp(-decay * t) * min(1.0, t * 200)
        buf[s0 + i] += amp * env * sum(a * math.sin(2 * math.pi * freq * k * t) for k, a in partials)


def chirp(buf, start, dur, f0, f1, amp):
    s0 = int(start * SR)
    ph = 0.0
    n = int(dur * SR)
    for i in range(n):
        if s0 + i >= len(buf):
            break
        t = i / n
        f = f0 + (f1 - f0) * t
        ph += 2 * math.pi * f / SR
        buf[s0 + i] += amp * math.sin(ph) * math.sin(math.pi * t) ** 2


def calm(path):
    b = mk(8)
    notes = [523.25, 659.25, 783.99, 659.25]
    for rep in range(4):
        for j, f in enumerate(notes):
            tone(b, rep * 2 + j * 0.5, 1.5, f, 1.0, 2.5, ((1, 1.0), (2, 0.3)))
    write(path, b)


def bell(path):
    b = mk(7)
    for burst in range(2):
        for k in range(14):
            tone(b, burst * 3.5 + k * 0.14, 1.2, 880, 1.0, 6.0, ((1, 1.0), (2.76, 0.6), (5.4, 0.4)))
    write(path, b)


def nature(path):
    random.seed(7)
    b = mk(8)
    prev = 0.0
    for i in range(len(b)):
        prev = prev * 0.97 + (random.random() - 0.5) * 0.03
        b[i] += prev
    t = 0.3
    while t < 7.3:
        f0 = random.choice([2200, 2800, 3300])
        for k in range(random.randint(2, 4)):
            chirp(b, t + k * 0.13, 0.1, f0, f0 + random.choice([-600, 700]), 0.5)
        t += random.uniform(0.8, 1.6)
    write(path, b)


def motivational(path):
    b = mk(10)
    C, E, G, C2, D, A = 523.25, 659.25, 783.99, 1046.5, 587.33, 880.0
    seq = [C, E, G, C2, G, E, C, E, D, G, A, G, E, D, C, E] * 3
    for i, f in enumerate(seq):
        if i * 0.21 > 9.3:
            break
        tone(b, i * 0.21, 0.5, f, 0.8, 5.0, ((1, 1.0), (2, 0.4), (3, 0.2)))
    for k in range(10):
        tone(b, k * 1.0, 0.9, 130.8 if k % 2 == 0 else 196.0, 0.7, 3.0, ((1, 1.0), (2, 0.3)))
    write(path, b)


def main(outdir):
    os.makedirs(outdir, exist_ok=True)
    calm(os.path.join(outdir, "calm_tone.wav"))
    bell(os.path.join(outdir, "school_bell.wav"))
    nature(os.path.join(outdir, "nature.wav"))
    motivational(os.path.join(outdir, "motivational.wav"))


if __name__ == "__main__":
    import sys
    main(sys.argv[1])
