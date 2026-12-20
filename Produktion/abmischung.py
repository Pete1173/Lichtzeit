"""Die mitgelieferten finalen Audios sind einsatzbereit. Für Neubearbeitung Originalaufnahmen 0.mp3 bis 53.mp3 übergeben."""
from pathlib import Path
import subprocess as sp,sys
from concurrent.futures import ThreadPoolExecutor
out=Path(__file__).resolve().parents[1]/'Lichtzeit'/'Audio'
def mix(i):
    src=Path(sys.argv[1])/f'{i}.mp3'
    sp.run(['ffmpeg','-nostdin','-v','error','-y','-i',str(src),'-af','highpass=f=67,atempo=0.965,aecho=0.95:0.91:48|77|113:0.046|0.027|0.016,loudnorm=I=-17:TP=-2.2:LRA=8','-ar','44100','-c:a','aac','-b:a','112k',str(out/f'stimme{i//9}_{i%9}.m4a')],check=True)
with ThreadPoolExecutor(max_workers=4) as pool:list(pool.map(mix,range(54)))
