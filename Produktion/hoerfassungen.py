"""Rendert sechs separate Hörfassungen, um den Ton bei Bedarf auf dem Mac laufen zu lassen."""
from pathlib import Path
import subprocess as sp
from concurrent.futures import ThreadPoolExecutor
app=Path(__file__).resolve().parents[1]
src=app/'Lichtzeit'/'Audio'
out=app/'Zum Anhören'
out.mkdir(exist_ok=True)
titel=['Ankommen','Am stillen See','Die erste Linie','Wenn es dunkel wird','Ein klarer Moment','Weite']
def baue(i):
    d=[600,600,900,600,300,900][i]
    k=[0,1,0,2,1,3][i]
    z=[1,d*.085,d*.20,d*.32,d*.46,d*.58,d*.68,d*.84,d-15]
    aufruf=['ffmpeg','-nostdin','-v','error','-y','-stream_loop','-1','-i',str(src/f'klang{k}.m4a')]
    mix=[f'[0:a]atrim=duration={d},asetpts=PTS-STARTPTS,volume=0.61,afade=in:d=2.4,afade=out:st={d-9}:d=9[a]']
    spat='[a]'
    for j in range(9):
        aufruf+=['-i',str(src/f'stimme{i}_{j}.m4a')]
        mix.append(f'[{j+1}:a]volume=0.95,adelay={round(z[j]*1000)}:all=1[s{j}]')
        spat+=f'[s{j}]'
    mix.append(spat+'amix=inputs=10:duration=first:normalize=0,alimiter=limit=0.965:level=0:latency=1')
    aufruf+=['-filter_complex',';'.join(mix),'-ar','44100','-c:a','aac','-b:a','160k','-movflags','+faststart','-metadata','album=Lichtzeit','-metadata',f'title={titel[i]}','-metadata',f'track={i+1}',str(out/f'0{i+1} {titel[i]} · {d//60} Min.m4a')]
    sp.run(aufruf,check=True)
    print(titel[i],flush=True)
with ThreadPoolExecutor(max_workers=2) as pool:list(pool.map(baue,range(6)))
