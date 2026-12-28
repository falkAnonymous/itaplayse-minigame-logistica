import asyncio, os, subprocess, math, wave, struct
import numpy as np
import edge_tts

OUT = os.path.expanduser("~/workspace/quest-logistica/audio")
os.makedirs(OUT, exist_ok=True)
TMP = "/tmp/tts_tmp"; os.makedirs(TMP, exist_ok=True)

FALAS = [
    ("entregador_chegada", "pt-BR-AntonioNeural", "Bom dia! Chegou a entrega do mercado. Confere a nota fiscal, por favor."),
    ("entregador_divergencia", "pt-BR-AntonioNeural", "Achou alguma diferença? Separa na área de divergências."),
    ("instrucao_conferir", "pt-BR-FranciscaNeural", "Confira as caixas e compare com a nota fiscal."),
    ("instrucao_lancar", "pt-BR-FranciscaNeural", "Agora faça o lançamento no terminal."),
    ("instrucao_guardar", "pt-BR-FranciscaNeural", "Guarde as caixas no estoque e reabasteça a prateleira."),
    ("parabens", "pt-BR-FranciscaNeural", "Muito bem! Recebimento concluído."),
]

async def gen_tts():
    for name, voice, text in FALAS:
        mp3 = f"{TMP}/{name}.mp3"
        comm = edge_tts.Communicate(text, voice, rate="-5%", proxy=os.environ.get("https_proxy"))
        await comm.save(mp3)
        ogg = f"{OUT}/{name}.ogg"
        subprocess.run(["ffmpeg","-y","-v","error","-i",mp3,"-af","silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.05,areverse,silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.1,areverse","-ac","1","-ar","22050",
                        "-c:a","libvorbis","-q:a","4",ogg], check=True)
        print(name, os.path.getsize(ogg))

asyncio.run(gen_tts())

# ---------- SFX sintetizados ----------
SR = 22050
def save_wav(path, data):
    data = np.clip(data, -1, 1)
    pcm = (data * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(pcm.tobytes())

def to_ogg(wav_path, ogg_path, q="4"):
    subprocess.run(["ffmpeg","-y","-v","error","-i",wav_path,"-ac","1","-ar","22050",
                    "-c:a","libvorbis","-q:a",q,ogg_path], check=True)

def tone(freq, dur, vol=0.5, kind="sine", attack=0.005, decay=None):
    t = np.arange(int(SR*dur))/SR
    if kind=="sine": s=np.sin(2*np.pi*freq*t)
    elif kind=="square": s=np.sign(np.sin(2*np.pi*freq*t))*0.6
    elif kind=="tri": s=2*np.abs(2*(t*freq-np.floor(t*freq+0.5)))-1
    env=np.ones_like(t)
    a=int(SR*attack); env[:a]=np.linspace(0,1,a)
    if decay: env*=np.exp(-t/decay)
    else:
        r=int(SR*0.02); env[-r:]*=np.linspace(1,0,r)
    return s*env*vol

def mix_into(buf, sig, start_s):
    i=int(start_s*SR); end=min(len(buf), i+len(sig))
    if end>i: buf[i:end]+=sig[:end-i]

rng=np.random.default_rng(42)

# bip: leitura de codigo - bip agudo curto estilo scanner
s=tone(1568,0.14,0.45,decay=0.09)
save_wav(f"{TMP}/bip.wav",s); to_ogg(f"{TMP}/bip.wav",f"{OUT}/bip.ogg")

# acerto: arpejo ascendente do-mi-sol-do
buf=np.zeros(int(SR*0.7))
for i,f in enumerate([523.25,659.25,783.99,1046.5]):
    mix_into(buf,tone(f,0.35,0.35,decay=0.16),i*0.11)
save_wav(f"{TMP}/acerto.wav",buf); to_ogg(f"{TMP}/acerto.wav",f"{OUT}/acerto.ogg")

# erro: buzz grave descendente
t=np.arange(int(SR*0.45))/SR
freq=np.linspace(220,140,len(t))
phase=np.cumsum(2*np.pi*freq/SR)
s=np.sign(np.sin(phase))*0.28*np.exp(-t/0.35)
# suaviza o quadrado
s=np.convolve(s,np.ones(8)/8,mode="same")
save_wav(f"{TMP}/erro.wav",s); to_ogg(f"{TMP}/erro.wav",f"{OUT}/erro.ogg")

# clique: click curtissimo
dur=0.06; t=np.arange(int(SR*dur))/SR
s=(rng.standard_normal(len(t))*0.5+np.sin(2*np.pi*2000*t)*0.3)*np.exp(-t/0.012)
save_wav(f"{TMP}/clique.wav",s); to_ogg(f"{TMP}/clique.wav",f"{OUT}/clique.ogg")

# caixa: baque grave + ruido filtrado (papelao)
dur=0.4; t=np.arange(int(SR*dur))/SR
thud=np.sin(2*np.pi*(95-40*t)*t)*np.exp(-t/0.09)*0.8
noise=rng.standard_normal(len(t))*np.exp(-t/0.05)*0.35
noise=np.convolve(noise,np.ones(24)/24,mode="same")*3
s=(thud+noise)*0.65
save_wav(f"{TMP}/caixa.wav",s); to_ogg(f"{TMP}/caixa.wav",f"{OUT}/caixa.ogg")

# ---------- Musica loop 30s ----------
# 96 bpm, compasso 2.5s, 12 compassos: C Am F G x3, volume baixo, loop fechado
bpm=96; beat=60/bpm; bar=beat*4; bars=12; total=bar*bars
buf=np.zeros(int(SR*total))
# acordes: (baixo, notas do acorde)
prog=[(130.81,[261.63,329.63,392.00]),   # C
      (110.00,[261.63,329.63,440.00]),   # Am
      (87.31, [174.61,261.63,349.23]),   # F
      (98.00, [196.00,293.66,392.00])]   # G
arp_pattern=[0,1,2,1,0,1,2,1]  # colcheias
for b in range(bars):
    bass, chord = prog[b%4]
    start=b*bar
    # baixo: nota longa suave no inicio e no tempo 3
    mix_into(buf,tone(bass,beat*1.9,0.16,"tri",decay=0.9),start)
    mix_into(buf,tone(bass,beat*1.9,0.12,"tri",decay=0.9),start+beat*2)
    # pad do acorde bem baixinho
    for f in chord:
        mix_into(buf,tone(f,bar,0.045,"sine",attack=0.4),start)
    # arpejo discreto em colcheias, uma oitava acima
    for i,idx in enumerate(arp_pattern):
        f=chord[idx]*2
        mix_into(buf,tone(f,beat*0.55,0.085,"sine",decay=0.22),start+i*beat/2)
# normaliza pra volume discreto (pico ~0.35)
peak=np.max(np.abs(buf)); buf=buf/peak*0.35
# fade curtissimo nas pontas pra nao estalar no loop (5ms)
n=int(SR*0.005); buf[:n]*=np.linspace(0,1,n); buf[-n:]*=np.linspace(1,0,n)
save_wav(f"{TMP}/musica_loop.wav",buf)
to_ogg(f"{TMP}/musica_loop.wav",f"{OUT}/musica_loop.ogg",q="3")
print("musica", total, "s")
print("done")
