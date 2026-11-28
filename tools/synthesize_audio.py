from pathlib import Path
import numpy as np,wave
root=Path(__file__).resolve().parents[1]/'game/assets/audio'
root.mkdir(parents=True,exist_ok=True)
rate=22050
rng=np.random.default_rng(2210)
def save(name,a):
    a=np.clip(a,-.98,.98)
    if a.ndim==1:a=np.column_stack([a,a])
    with wave.open(str(root/(name+'.wav')),'wb') as w:
        w.setnchannels(2);w.setsampwidth(2);w.setframerate(rate);w.writeframes((a*32767).astype('<i2').tobytes())
def tone(duration,freq,amp=.3):
    t=np.arange(int(duration*rate))/rate
    return np.sin(2*np.pi*freq*t)*amp*np.exp(-t*4/duration)
for name,freq,dur in [('jump',430,.16),('switch',660,.3),('anchor',560,.6),('parry',950,.15),('perfect',1320,.7),('relay',440,1.7),('warning',600,.12)]:
    a=tone(dur,freq)+tone(dur,freq*1.5,.12)
    save(name,a)
for name,f0,dur in [('slash',180,.18),('dash',90,.25),('recall',280,.7),('special',90,1.4),('hit',60,.12),('hurt',45,.3),('slam',35,.7),('enemy_slash',120,.2),('shot',750,.09),('enemy_shot',320,.14)]:
    t=np.arange(int(dur*rate))/rate;noise=rng.normal(0,1,t.size)
    a=(np.sin(2*np.pi*(f0*t+f0*4*t*t))*.22+noise*.16)*np.exp(-t*7/dur)
    save(name,a)
# Authored 32-second seamless ambient score: D minor / Bb / F / C, sparse bell motif,
# soft bass, restrained percussion. No external recordings or sampled music.
duration=32;N=int(duration*rate);music=np.zeros((N,2));t=np.arange(N)/rate
chords=[[146.832,174.614,220.0],[116.541,146.832,174.614],[130.813,174.614,220.0],[130.813,164.814,195.998]]
for bar,chord in enumerate(chords):
    for f in chord:
        start=bar*8;length=int(10*rate);tt=np.arange(length)/rate;env=np.sin(np.pi*np.minimum(tt/10,1))**2
        sig=(np.sin(2*np.pi*f*tt)+.25*np.sin(2*np.pi*f*2*tt))*.025*env
        ix=(np.arange(length)+start*rate)%N
        music[ix,0]+=sig;music[ix,1]+=sig*np.cos(.004*tt)
motif=[587.33,440,349.23,523.25,440,293.665,349.23,391.995]
for i,f in enumerate(motif):
    start=int((i*4+.25)*rate);sig=tone(3.5,f,.055)+tone(3.5,f*2,.018);ix=(np.arange(len(sig))+start)%N
    music[ix,i%2]+=sig;music[ix,(i+1)%2]+=sig*.65
for beat in range(64):
    start=int(beat*.5*rate);tt=np.arange(int(.15*rate))/rate
    sig=np.sin(2*np.pi*(55*tt-25*tt*tt))*.045*np.exp(-tt*25) if beat%4==0 else rng.normal(0,.012,len(tt))*np.exp(-tt*50)
    ix=(np.arange(len(sig))+start)%N;music[ix,0]+=sig;music[ix,1]+=sig
save('ambient_score',music)
# Stereo rain with filtered noise and no intelligible content.
N=rate*12;noise=rng.normal(0,.16,(N,2));smooth=np.zeros_like(noise)
for c in range(2):
    smooth[:,c]=np.convolve(noise[:,c],np.ones(7)/7,mode='same')
save('rain',smooth)
print('Original soundscape and 17 cues synthesized.')

