# The TV mode's interface click (android/app/src/main/res/raw/ui_click.wav,
# played by MainActivity.kt): made here, no recording.
#   python3 tool/make_ui_click.py android/app/src/main/res/raw/ui_click.wav
import math, struct, sys, wave
rate, ms, freq, peak, tau = 44100, 25, 1800.0, 0.7, 0.004
n = rate * ms // 1000
frames = b''.join(
    struct.pack('<h', int(32767 * peak * math.exp(-(i / rate) / tau) * math.sin(2 * math.pi * freq * i / rate)
                      * min(1.0, i / 44)))  # 1 ms fade-in: no pop
    for i in range(n))
with wave.open(sys.argv[1], 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate); w.writeframes(frames)
