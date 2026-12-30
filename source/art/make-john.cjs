// Turns the 128 x 128 pictures in art/svg into src/johnface.luau (John himself)
// and src/johnmoods.luau (one for each kind of text, and his app's icon). GTA's
// phone and map take pictures as pixels. Run it again after a new drawing:
//   node source/art/make-john.cjs
const fs=require("node:fs"),path=require("node:path"),zlib=require("node:zlib");
function picture(name) {
const file=fs.readFileSync(path.join(__dirname,"svg/john-"+name+"-128.png"));
let at=8,data=[],head;
while(at<file.length) {
  const n=file.readUInt32BE(at),kind=file.toString("ascii",at+4,at+8),body=file.subarray(at+8,at+8+n);
  if(kind==="IHDR") head=body; if(kind==="IDAT") data.push(body);
  at+=n+12;
}
const size=head.readUInt32BE(0),step={2:3,6:4}[head[9]];
if(size!==128||head.readUInt32BE(4)!==128||head[8]!==8||!step||head[12]) throw Error("Use a 128 x 128 PNG with 8 bits per color");
const raw=zlib.inflateSync(Buffer.concat(data)),line=size*step,px=Buffer.alloc(line*size);
for(let y=0;y<size;y++) for(let x=0;x<line;x++) {
  const a=x>=step?px[y*line+x-step]:0,b=y?px[(y-1)*line+x]:0,c=x>=step&&y?px[(y-1)*line+x-step]:0,p=a+b-c;
  const pa=Math.abs(p-a),pb=Math.abs(p-b),pc=Math.abs(p-c),f=raw[y*(line+1)];
  px[y*line+x]=raw[y*(line+1)+1+x]+[0,a,b,(a+b)>>1,pa<=pb&&pa<=pc?a:pb<=pc?b:c][f];
}
// 64 colors: keep cutting the box with the widest range in half.
const all=[];for(let i=0;i<px.length;i+=step) all.push([px[i],px[i+1],px[i+2]]);
const spread=b=>[0,1,2].map(k=>Math.max(...b.map(c=>c[k]))-Math.min(...b.map(c=>c[k])));
let boxes=[all];
while(boxes.length<64) {
  const score=b=>Math.max(...spread(b))*Math.sqrt(b.length);
  const i=boxes.reduce((m,b,j)=>score(b)>score(boxes[m])?j:m,0),b=boxes[i],s=spread(b),k=s.indexOf(Math.max(...s));
  if(!s[k]) break;
  b.sort((p,q)=>p[k]-q[k]);boxes.splice(i,1,b.slice(0,b.length>>1),b.slice(b.length>>1));
}
const colors=boxes.map(b=>[0,1,2].map(k=>Math.round(b.reduce((n,c)=>n+c[k],0)/b.length)));
const near=c=>colors.reduce((m,q,j)=>{const d=k=>k.reduce((n,v,i)=>n+(v-c[i])**2,0);return d(q)<d(colors[m])?j:m},0);
// Pairs of a color and how often it repeats, as two printable characters.
const char=n=>String.fromCharCode(n+35===92?99:n+35);
let runs="",last=-1,count=0;
const flush=()=>{if(count) runs+=char(last)+char(count-1)};
for(let i=0;i<px.length;i+=step) {
  const c=near([px[i],px[i+1],px[i+2]]);
  if(c===last&&count<64) count++; else {flush();last=c;count=1}
}
flush();
console.log(name+": "+colors.length+" colors, "+runs.length+" bytes");
return `{size=128,colors="${colors.map(c=>c.map(v=>v.toString(16).padStart(2,"0")).join("")).join("")}",
runs="${runs}"}`;
}
const write=(file,text)=>fs.writeFileSync(path.join(__dirname,"../src/"+file),text);
write("johnface.luau","-- John Dog's picture, 128 x 128. Made by art/make-john.cjs from art/svg.\nreturn "+picture("portrait")+"\n");
const moods=["letter","go","paid","later","closed","call","hush","peek","app"];
write("johnmoods.luau","-- John for each kind of text, and his app's icon. Made by art/make-john.cjs from art/svg.\nreturn {\n"+moods.map(m=>m+"="+picture(m)).join(",\n")+"}\n");
