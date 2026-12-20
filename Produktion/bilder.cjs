// Prozedurale Illustrationen der Landschaften, für Node.js mit sharp.
const sharp = require("sharp"), fs = require("fs"), path=require("path");
const root=path.join(__dirname,"../Lichtzeit");
const pals=[
["0a1934","136779","fbc897","fffbdd","36757a","102a40","82ebd2"],
["0c1031","20407f","8fcfdb","d9fffa","42569d","101738","88edff"],
["1b1545","8a4777","ff9c6b","fff2c6","923c6a","260e42","ffba86"],
["100f30","2b2570","ab88d3","fff4e0","494084","151738","e7c7ff"],
["092137","127887","88e9cb","faffec","1f7479","0b3342","b9f4f3"],
["10213a","2a567e","fbb590","ffefbd","3d5067","152b48","ffbf92"]];
function scene(i,icon) {
let state=7396+i*83;function rand(){state=(state*16807)%2147483647;return state/2147483647}
let [space,sky,edge,orb,mtn,floor,accent]=pals[i], w=icon?1024:1440,h=icon?1024:960,x=icon?512:[971,950,960,892,905,930][i], y=icon?444:[395,380,398,360,382,396][i],r=icon?200:[108,106,119,107,117,129][i];
let s='<svg xmlns="http://www.w3.org/2000/svg" width="'+w+'" height="'+h+'" viewBox="0 0 '+w+' '+h+'">';
s+='<defs><linearGradient id="sky" x2="0" y2="1"><stop stop-color="#'+space+'"/><stop offset=".37" stop-color="#'+sky+'"/><stop offset=".59" stop-color="#'+edge+'"/><stop offset="1" stop-color="#'+floor+'"/></linearGradient><radialGradient id="halo"><stop stop-color="#'+edge+'" stop-opacity=".85"/><stop offset="1" stop-color="#'+edge+'" stop-opacity="0"/></radialGradient><linearGradient id="water" x2="0" y2="1"><stop stop-color="#'+sky+'"/><stop offset=".63" stop-color="#'+floor+'"/><stop offset="1" stop-color="#'+space+'"/></linearGradient><linearGradient id="sun" x2="0" y2="1"><stop stop-color="#'+orb+'"/><stop offset="1" stop-color="#'+edge+'"/></linearGradient></defs>';
function circ(cx,cy,rad,fill,op,more=""){s+='<circle cx="'+cx+'" cy="'+cy+'" r="'+rad+'" fill="'+fill+'" opacity="'+op+'" '+more+'/>'}
function line(d,col,op,width,fill="none"){s+='<path d="'+d+'" stroke="'+col+'" stroke-width="'+width+'" fill="'+fill+'" opacity="'+op+'" stroke-linecap="round"/>'}
s+='<rect width="100%" height="100%" fill="url(#sky)"/>';
circ(x,y,541,"url(#halo)",.85)
for(let n=0;n<460;n++){let px=rand()*w,py=rand()*500;circ(px,py,n%16?rand()*1.75:2.6,"#fff9df",rand()*.78)}
for(let n=0;n<55;n++){const q=n*3;line("M-30 "+(188+q)+" Q318 "+(36+i*35+q*.5)+" 672 "+(214+q*.88)+" T1530 "+(54+q*.06),"#"+accent,.025+.075*Math.sin(n/55*Math.PI),1.25)}
for(let n=0;n<5;n++)circ(x,y,r+28+n*49,"none",.54-n*.087,'stroke="#'+orb+'" stroke-width="'+(icon?5:1.55)+'"')
if(i==3&&!icon)line('M '+x+' '+(y-r)+' a '+r+' '+r+' 0 1 0 '+r+' '+r+' A '+(r*.88)+' '+(r*.88)+' 0 0 1 '+x+' '+(y-r),'none',1,0,'#'+orb)
else circ(x,y,r,"url(#sun)",1)
let horizon=icon?665:564
for(let n=0;n<5;n++){
 let d="M -10 "+(horizon+4)
 for(let px=-10;px<=w+14;px+=6){
 let height=(Math.min(1,Math.abs((px-x)/(w*.5)))**.84)*(270+68*Math.sin(px/89+i+n*5)+37*Math.sin(px/33+n*16)+18*Math.cos(px/11+i*2)+7*rand())*(1-.09*n)
 let py=horizon-14-height+20*n-51*Math.sin(px/190+n*2)*Math.sin(Math.min(1,Math.abs(px-x)/320)*1.57)
 d+=" L"+px+" "+py.toFixed(1)}
 line(d+" L"+(w+14)+" "+(horizon+41)+" L-10 "+(horizon+41)+"Z","none",.23+n*.15,0,"#"+(n<2?mtn:floor))}
s+='<rect width="100%" height="'+(h-horizon)+'" y="'+horizon+'" fill="url(#water)"/>'
for(let n=0;n<1800;n++){let px=rand()*w,v=rand(),py=horizon+v*(h-horizon),dist=Math.abs(px-x)
 let lit=dist<(35+190*v)*rand()
 line("M"+px+" "+py+"h"+(rand()*(5+v*87)+2),lit?"#"+orb:"#"+accent,lit?.72*(1-v):rand()*.23*(1-v),lit?2.9:1.8)}
for(let n=0;n<5;n++){
 let y0=horizon+68+n*66
 line("M-20 "+y0+" Q"+(w*.29)+" "+(y0+126)+" "+(w*.57)+" "+(y0+64)+" T"+(w+10)+" "+(y0+60)+" V1100 H-20Z","#"+accent,icon?.83:.16,icon?10:1.7,"#"+floor)}
s+="</svg>";return Buffer.from(s)}
async function main(){
for(let i=0;i<6;i++)await sharp(scene(i,false)).jpeg({quality:93}).toFile(path.join(root,"Audio","bild"+i+".jpg"));
const folder=path.join(root,"Medien.xcassets/AppIcon.appiconset")
await sharp(scene(0,true)).removeAlpha().png().toFile(path.join(folder,"Licht.png"));
const info={version:1,author:"xcode"}
fs.writeFileSync(path.join(folder,'Contents.json'),JSON.stringify({images:[{filename:'Licht.png',idiom:'universal',platform:'ios',size:'1024x1024'}],info}))
fs.writeFileSync(path.join(folder,'../Contents.json'),JSON.stringify({info}))
}main().catch(e=>{console.error(e);process.exit(1)})
