"""Rebuild the Spring Letters score. Python 3, NumPy, SciPy, FFmpeg.
Each tune has four written bars in scale degrees, arranged A B A' coda.
All sounds, including the room response, are synthesized here. No samples.
"""
from pathlib import Path
from functools import lru_cache
import subprocess
import numpy as np
from scipy.signal import fftconvolve, butter, sosfilt

OUT = Path(__file__).resolve().parents[1] / 'spring' / 'music'
RATE = 32000
# Level order: Xiaohe, Ayu, their six letters together, epilogue.
# Each character in the tune is an eighth note, - holds, . rests.
# Digits start at the tonic, a/b/c are the 10th/11th/12th.
PIECES = [
    (62,68,'1645','3-5-2- 1---.3 4-65-- 2---..'),  # snowdrops
    (65,72,'6415','6-53-- 4--3-2 3-5-8- 7--5..'),
    (60,76,'2415','2-4.6- 5-4-32 3-5--6 5---.3'),
    (62,79,'4165','4-6-8- 5--3-2 1-356- 2---5-'),
    (65,88,'1455','3-58-5 6--8-6 7-9-87 5---..'),
    (60,84,'1564','5-3.12 2-5-7- 8--a-9 8-64--'),
    (57,65,'6415','6--5-3 4---21 3-5--3 2--.35'),
    (62,74,'1564','5-32-- 2--57- 6-8-5- 4--.32'),
    (60,84,'2615','4.6-4. 3-6-8- 5.3.21 2---.5'),
    (63,76,'4165','8--6-4 5-3.5- 6-58-- 9--7-5'),
    (62,92,'1645','1-3.5- 6-5.32 4-68-6 5--.2-'),
    (65,71,'6451','3---12 4-3-1- 2-5-7- 8---..'),
    (62,78,'1645','3-5-2- 6--5-3 4-65-- 2---.5'),
    (65,83,'1451','5-8--9 a-8-6- 7-5.2- 3-5---'),
    (60,90,'4156','6-4.1- 3-58-3 5.7-9- 8--6--'),
    (63,86,'1645','8-5.3- 6--3-5 4.6.8- 9-7-5-'),
    (62,94,'1265','1-35-8 9--6-4 3-6-8- 7-9-5-'),
    (65,80,'4165','4-6-8- a--8-5 6-5-32 2----5'),
    (62,62,'1641','3-5-2- 6--5-3 4--3-2 1---..'),
]
SCALE = [0,2,4,5,7,9,11]
def degree(root,n):
    return root + 12*((n-1)//7) + SCALE[(n-1)%7]

@lru_cache(maxsize=500)
def voice(name,midi,ticks):
    length = ticks/10
    t = np.arange(round((length+1.7)*RATE))/RATE
    f = 440 * 2**((midi-69)/12)
    p = 2*np.pi*f*t
    if name in ('felt','harp','bass'):
        weights = {'felt':[1,.41,.22,.09,.055,.028],'harp':[1,.35,.09,.065,.02],
                   'bass':[.86,.45,.29,.08]}[name]
        sustain = {'felt':1.7,'harp':1.06,'bass':1.35}[name]
        x = 0
        for k,amp in enumerate(weights,1):
            phase = p*k*(1+0.00013*k*k)
            x += amp*(np.sin(phase)+.5*np.sin(phase*1.0016))*np.exp(
                -t*(.9+.56*(k-1)+f/1800)/sustain)
        attack,release = .008,.22
    elif name=='celesta':
        x = (np.sin(p)*np.exp(-1.65*t)+.21*np.sin(2.005*p)*np.exp(-3*t)
             +.29*np.sin(3.997*p)*np.exp(-6*t)+.07*np.sin(5.41*p)*np.exp(-10*t))
        attack,release=.005,.28
    else:
        vibrato = .14*np.sin(31*t)*np.minimum(1,t*3)
        phase = p+vibrato
        if name=='flute':
            x = (.96*np.sin(phase)+.12*np.sin(phase*2)+.07*np.sin(phase*3))*(.87+.09*np.sin(23*t))
            attack,release=.065,.13
        else:
            x = sum((np.sin(phase*k*.996)+np.sin(phase*k*1.004)+np.sin(phase*k))*amp
                    for k,amp in enumerate([.31,.105,.05,.019],1))
            attack,release=.36,.38
    env = (1-np.exp(-t/attack))*np.exp(-np.maximum(0,t-length)/release)
    env[-800:] *= np.linspace(1,0,800)
    return x*env

def render(i):
    root,bpm,chords,tune = PIECES[i]
    rng = np.random.default_rng(8100+i)
    beat = 60/bpm
    frames = round(48*beat*RATE)
    mix = np.zeros((frames,2))
    def play(name,deg,when,duration,gain,pan):
        wave = voice(name,degree(root,deg),max(1,round(duration*beat*10)))
        pos = round((when*beat + rng.normal(0,.008))*RATE)%frames
        signal = wave[:,None]*np.sqrt([(1-pan)/2,(1+pan)/2])*gain*rng.uniform(.94,1.04)
        n = min(len(wave),frames-pos)
        mix[pos:pos+n] += signal[:n]
        mix[:len(wave)-n] += signal[n:]
    place = i%6//2 if i<12 else 3
    chords = chords + ['6251','4365','2465'][i%3] + chords + ('4251' if i!=18 else '6411')
    patterns = [
        [(0,0),(1,4),(2,2)], [(0,0),(.5,4),(1.5,7),(2,2)],
        [(0,0),(.5,4),(1,7),(1.5,9),(2,7),(2.5,4)], [(0,0),(1,2),(1.5,4),(2,7)]
    ]
    for bar,ch in enumerate(chords):
        at = bar*3
        chord = int(ch)
        low = chord-7 if chord<5 else chord-14
        amp = (1,.91,1.07,.84)[bar//4]
        play('bass',low-7,at,2.3,.22*amp,-.05)
        if bar != 15:
            for j,(offset,tone) in enumerate(patterns[(place+bar//4+i%2)%4]):
                play('felt' if i in [0,3,4,6,9,11,12,16,18] else 'harp',
                     low+tone,at+offset,1.2,.16*amp*(1 if j==0 else .8),-.31)
        if bar>=4 or place>=1:
            for tone in (2,4,7):
                play('strings',low+tone,at,2.65,.073*amp,.18)
        if i>=12 and i!=18 and bar%2==0:
            for j,d in enumerate([4,7,9]):
                play('celesta',low+7+d,at+1.5+.5*j,.75,.067,.57)
        if bar==15:
            for k,d in enumerate([-6,-2,1,3,5,8]):
                play('felt',d,at+.045*k,1.6,.14,-.3+.1*k)
            continue
        if bar//4 in [0,2]:
            notes=tune.split()[bar%4]
        else:
            notes = (['5-6-8-','9--6-4','6-4.3-','2---..'] if bar<8 else
                     ['6-8--6','4--3-2','2-5-7-','1---..'])[bar%4]
        lead = (['felt','flute','harp','flute'] if i<6 else
                ['celesta','felt','flute','felt'] if i<12 else
                ['felt','celesta','flute','felt'])[bar//4]
        if i==18: lead=['felt','harp','celesta','felt'][bar//4]
        for j,c in enumerate(notes):
            if c in '.-': continue
            n = int(c,16)
            end=j+1
            while end<len(notes) and notes[end]=='-': end+=1
            length=(end-j)*.47
            if lead=='celesta': n+=7
            accent=[.93,.72,.84,.7,.82,.68][j]
            play(lead,n,at+j*.5,length,{'felt':.29,'flute':.255,'harp':.31,'celesta':.26}[lead]*accent*amp,.07)
            if bar//4==2 and j in (0,4):
                play('celesta',n+7 if n<12 else n,at+j*.5+.04,1,.096,.35)
    # Circular convolution keeps tails on the other side of the loop point.
    for channel in range(2):
        t = np.arange(2*RATE)/RATE
        ir = rng.standard_normal(len(t))*np.exp(-4.1*t)*(t>.03)
        ir = sosfilt(butter(2,4800,fs=RATE,output='sos'),ir)
        ir /= np.linalg.norm(ir)
        wet = fftconvolve(mix[:,channel],ir)
        mix[:,channel] += .19*wet[:frames]
        mix[:len(wet)-frames,channel] += .19*wet[frames:]
    mix *= .107/np.sqrt(np.mean(mix**2))
    mix = .86*np.tanh(mix)
    dest=OUT/f'letter_{i+1:02d}.ogg'
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(RATE),'-ac','2','-i','-',
                    '-c:a','libvorbis','-q:a','3','-metadata',f'title=Spring Letters {i+1:02d}',str(dest)],
                   input=mix.astype('<f4').tobytes(),check=True)
    print(dest.name,round(frames/RATE,2),'s',flush=True)

if __name__ == '__main__':
    OUT.mkdir(exist_ok=True,parents=True)
    for index in range(len(PIECES)):
        render(index)
