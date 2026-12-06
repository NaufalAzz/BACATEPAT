import sys

from supertonic import TTS

tts = TTS(auto_download=False)
audio, _ = tts.synthesize(
    sys.stdin.buffer.read().decode("utf-8"),
    voice_style=tts.get_voice_style(voice_name="F1"),
    lang="id",
    speed=0.85,
    total_steps=10,
    silence_duration=0.4,
)
tts.save_audio(audio, sys.argv[1])
