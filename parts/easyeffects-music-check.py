"""Comprueba la curva que produce el preset de musica de EasyEffects."""

import cmath
import json
import math
import sys

RATE = 48000


def biquad(band):
    """Filtros de Equalizer APO, los que implementa el modo "APO (DR)"."""
    a = 10 ** (band["gain"] / 40)
    w = 2 * math.pi * band["frequency"] / RATE
    c = math.cos(w)
    alpha = math.sin(w) / (2 * band["q"])
    if band["type"] == "Bell":
        return (1 + alpha * a, -2 * c, 1 - alpha * a), (1 + alpha / a, -2 * c, 1 - alpha / a)
    k = {"Lo-shelf": 1, "Hi-shelf": -1}[band["type"]]
    s = 2 * math.sqrt(a) * alpha
    num = (
        a * ((a + 1) - k * (a - 1) * c + s),
        k * 2 * a * ((a - 1) - k * (a + 1) * c),
        a * ((a + 1) - k * (a - 1) * c - s),
    )
    den = (
        (a + 1) + k * (a - 1) * c + s,
        -k * 2 * ((a - 1) + k * (a + 1) * c),
        (a + 1) + k * (a - 1) * c - s,
    )
    return num, den


def gain_at(bands, freq):
    z = cmath.exp(-2j * math.pi * freq / RATE)
    total = 0
    for band in bands:
        num, den = biquad(band)
        h = (num[0] + num[1] * z + num[2] * z * z) / (den[0] + den[1] * z + den[2] * z * z)
        total += 20 * math.log10(abs(h))
    return total


out = json.load(open(sys.argv[1]))["output"]
eq = out["equalizer#0"]
bands = list(eq["left"].values())
peak = max(gain_at(bands, 20 * 1000 ** (i / 2000)) for i in range(2001))
relative = {f: gain_at(bands, f) - gain_at(bands, 1000) for f in (40, 180, 4000, 8000)}

checks = {
    "solo ecualizador y limitador": out["plugins_order"] == ["equalizer#0", "limiter#0"],
    "mismos filtros en ambos oidos": eq["left"] == eq["right"],
    "todas las bandas cargan": eq["num-bands"] == len(bands),
    "Q interpretada como en AutoEq": {b["mode"] for b in bands} == {"APO (DR)"},
    f"sin saturar (pico {peak + eq['input-gain']:+.2f} dB)": peak + eq["input-gain"] <= 0,
    f"graves profundos por encima del retumbe ({relative[40] - relative[180]:+.1f} dB)": relative[40] - relative[180] >= 5,
    f"sin retumbe en 180 Hz ({relative[180]:+.1f} dB)": relative[180] <= -2,
    f"rellena el hueco de 4 kHz ({relative[4000]:+.1f} dB)": relative[4000] >= 4,
    f"sin siseo en 8 kHz ({relative[8000]:+.1f} dB)": relative[8000] <= -3,
}
for name, ok in checks.items():
    print("ok   " if ok else "FALLA", name)
sys.exit(not all(checks.values()))
