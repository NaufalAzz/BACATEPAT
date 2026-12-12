"""Original synthesized interface cues, generated locally without third-party recordings."""
from pathlib import Path
from math import pi, sin
import struct
import wave

ROOT = Path(__file__).resolve().parents[1] / "src" / "sfx"
ROOT.mkdir(parents=True, exist_ok=True)
RATE = 24000
CUES = {
    "click": (0.08, [(0, 620)]),
    "select": (0.12, [(0, 520), (.045, 690)]),
    "correct": (0.23, [(0, 520), (.09, 660), (.16, 780)]),
    "incorrect": (0.18, [(0, 450), (.08, 390)]),
    "exercise": (0.38, [(0, 460), (.1, 580), (.2, 690), (.29, 820)]),
    "material": (0.30, [(0, 520), (.11, 660), (.21, 780)]),
    "achievement": (0.42, [(0, 520), (.11, 660), (.22, 800), (.32, 960)]),
    "save": (0.18, [(0, 570), (.075, 740)]),
    "notification": (0.14, [(0, 650), (.065, 760)]),
    "error": (0.17, [(0, 440), (.08, 370)]),
    "recordStart": (0.16, [(0, 490), (.07, 630)]),
    "recordStop": (0.15, [(0, 630), (.07, 490)]),
}
for name, (duration, notes) in CUES.items():
    samples = []
    for i in range(round(duration * RATE)):
        t = i / RATE
        amplitude = 0
        for start, frequency in notes:
            dt = t - start
            if 0 <= dt < .11:
                envelope = min(1, dt / .012) * max(0, 1 - dt / .11) ** 1.7
                amplitude += .22 * envelope * (sin(2*pi*frequency*dt) + .12*sin(4*pi*frequency*dt))
        samples.append(struct.pack('<h', round(max(-1, min(1, amplitude)) * 32767)))
    with wave.open(str(ROOT / (name + '.wav')), 'wb') as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b''.join(samples))
