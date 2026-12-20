"""Originale, periodische Stereoklänge. Benötigt NumPy und ffmpeg."""
import numpy as np, subprocess
from pathlib import Path
out=Path(__file__).resolve().parents[1]/'Lichtzeit'/'Audio'
sr=32000
T=72
N=sr*T
pi=np.pi
def make(song,base,notes,air):
 rng=np.random.default_rng(116+song)
 a=np.zeros((N,2))
 def layer(start,duration,signal,pan):
  n=round(sr*duration); t=np.arange(n)/sr
  y=signal(t)
  pos=(np.arange(n)+round(sr*start))%N
  a[pos,0]+=y*np.sqrt(1-pan)
  a[pos,1]+=y*np.sqrt(pan)
 def chord(i):
  a0=base*2**(i/12)
  return a0
 for k in range(8):
  ns=notes[k%len(notes)]
  for i,q in enumerate(ns):
   hz=chord(q)
   for d in [-.002,.001]:
    f=hz*(1+d*rng.uniform(.3,1))
    phi=rng.uniform(-pi,pi)
    layer(k*9-5+0.38*i,23,lambda t: np.sin(t*pi/23)**2*(np.sin(t*2*pi*f+phi)+.145*np.sin(t*4*pi*f+phi)+.04*np.sin(t*6*pi*f+phi))*.155/(1+i*.05),rng.uniform(.12,.88))
  # Leise gläserne Melodien, Reflexionen und eine atmende Obertonspur.
  for j,offset in enumerate([.8,3.8,5.25,7.8]):
   if j==2 and k%2==0 or song==2 and j%2==1:continue
   f=chord(ns[[2,1,3,2][j]]+12)
   gain=(.096 if song!=2 else .06)*rng.uniform(.68,1.12)
   pan=.50+.32*np.sin((j+k)*1.8)
   for e in range(4):
    layer(k*9+offset+.52*e,7.4,lambda t: gain*.45**e*(1-np.exp(-18*t))*np.exp(-.59*t)*np.cos(t*pi/14.8)**2*(np.sin(2*pi*f*t+.4*np.sin(t*5.7))+.39*np.sin(2*pi*f*t*2.002)*np.exp(-t*1.3)+.21*np.sin(2*pi*f*t*4.014)*np.exp(-t*1.6)+.14*np.sin(2*pi*f*t*1.003)),pan if e%2==0 else 1-pan)
  for j in [1,2,3]:
   f=chord(ns[j]+24)
   layer(k*9-4+j,15,lambda t: .024*np.sin(t*pi/15)**2*(.68+.32*np.sin(t*.92+j))*(np.sin(t*2*pi*f+.22*np.sin(t*6))+.41*np.sin(t*2*pi*f*1.003)),.2 if j==2 else .72)
  for j in range(2 if song!=2 else 1):
   f=chord(rng.choice(ns[1:])+12)
   layer(k*9+1.6+j*4+rng.uniform(-.6,.6),13,lambda t: .18*(1-np.exp(-2.2*t))*np.exp(-.32*t)*np.cos(t*pi/26)**2*(np.sin(t*2*pi*f)+.33*np.sin(t*2*pi*2.002*f)+.13*np.sin(t*2*pi*3.007*f)),rng.uniform(.2,.8))
 t=np.arange(N)/sr
 for ch in range(2):
  freqs=np.fft.rfftfreq(N,1/sr)
  for low,high,vol in [(75,680,1),(390,1800,.5)]:
   n=rng.normal(size=N)
   band=np.fft.irfft(np.fft.rfft(n)/np.sqrt((1+(freqs/high)**4)*(1+(low/(freqs+.01))**4)))
   a[:,ch]+=air*vol*band/np.std(band)*(.2+.8*(.5+.5*np.cos(2*pi*t*7/T+.55*np.sin(2*pi*t*3/T)+ch*.35+low/500))**2)
 a*=.086/np.sqrt(np.mean(a*a))
 a=np.tanh(a)
 subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(sr),'-ac','2','-i','pipe:0','-c:a','aac','-b:a','144k',str(out/f'klang{song}.m4a')],input=a.astype('<f4').tobytes(),check=True)
 print(song,round(np.abs(a).max(),3),flush=True)
make(0,110,[[0,7,14,16],[-5,7,11,14],[-3,4,12,16],[-5,2,7,14]],.026)
make(1,98,[[0,12,14,19],[-5,7,14,16],[0,7,11,19],[-3,4,12,16]],.012)
make(2,87.307,[[0,7,12,16],[-5,7,11,14],[-8,4,7,12],[-5,2,7,12]],.023)
make(3,110,[[0,7,12,14],[-3,4,12,16],[-5,2,7,14],[0,7,12,16]],.094)
