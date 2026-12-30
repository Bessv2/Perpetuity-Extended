# Writes the conversation sounds. They are made from plain tones here, so nothing is borrowed.
# Run from anywhere:  python make-talk-sounds.py
import math, os, struct, wave
RATE = 32000
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "InPerpetuityAudio")

def note(freq, start, length, level, attack=.004, bend=0.0, warmth=.25):
    return dict(freq=freq, start=start, length=length, level=level, attack=attack, bend=bend, warmth=warmth)

SOUNDS = {
    # name: (seconds, notes)
    "talkopen": (.30, [note(294, 0, .28, .30, .02), note(440, .07, .23, .26, .02)]),
    "talkmove": (.045, [note(880, 0, .045, .20, .002, warmth=.1)]),
    "talkpick": (.13, [note(523, 0, .07, .28), note(784, .035, .095, .26)]),
    "talkclose": (.22, [note(440, 0, .14, .24, .008), note(294, .06, .16, .26, .01)]),
    "talklead": (.52, [note(587, 0, .22, .24), note(740, .09, .26, .24), note(988, .18, .34, .24)]),
    "talkdeal": (.60, [note(196, 0, .58, .30, .01, warmth=.4), note(294, .04, .54, .22, .01), note(392, .09, .5, .2, .01)]),
    "talkno": (.20, [note(196, 0, .08, .32, .003, -20, .5), note(165, .095, .1, .32, .003, -20, .5)]),
}

for name, (seconds, notes) in SOUNDS.items():
    count = int(seconds * RATE)
    out = [0.0] * count
    for n in notes:
        first, size, phase = int(n["start"] * RATE), int(n["length"] * RATE), 0.0
        for i in range(size):
            if first + i >= count:
                break
            t = i / RATE
            left = 1 - i / size
            shape = min(1, t / n["attack"]) * left * left
            phase += 2 * math.pi * (n["freq"] + n["bend"] * t / n["length"]) / RATE
            out[first + i] += n["level"] * shape * (math.sin(phase) + n["warmth"] * math.sin(2 * phase))
    # As loud as the mod's other sounds. Moving between lines is quieter.
    top = (.08 if name == "talkmove" else .18) / max(map(abs, out))
    out = [v * top for v in out]
    with wave.open(os.path.join(HERE, name + ".wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(v * 32767)) for v in out))
