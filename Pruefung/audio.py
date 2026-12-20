"""Prüft die Audiodateien im App-Bundle oder im Quellordner. Python 3 und ffmpeg."""
import json,sys,subprocess
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
root=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/"Lichtzeit"/"Audio"
worte=json.loads((root/"Worte.json").read_text())
assert len(worte)==6 and all(len(k)==9 for k in worte)
def pruefe(file):
    d=float(subprocess.check_output(['ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',str(file)]))
    subprocess.run(['ffmpeg','-nostdin','-v','error','-xerror','-i',str(file),'-f','null','-'],check=True)
    return (file.stem,d)
with ThreadPoolExecutor(max_workers=4) as pl:
    alle=dict(pl.map(pruefe,root.glob("*.m4a")))
assert len(alle)==58
for n in range(4): assert 71.9<alle[f'klang{n}']<72.1
for i in range(6):
    assert (root/f'bild{i}.jpg').is_file()
    for minuten in range(3,61):
        d=60*minuten
        start=[1,d*.085,d*.20,d*.32,d*.46,d*.58,d*.68,d*.84,d-15,d]
        for j in range(9): assert 1<alle[f'stimme{i}_{j}']<start[j+1]-start[j]-.8
print('54 Sprachaufnahmen und 4 Musikschleifen vollständig dekodiert. Alle 348 Kombinationen von Reise und Dauer ohne überlappende Ansagen.')
