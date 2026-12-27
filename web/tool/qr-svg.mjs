const BYTE_CAPACITY=55;
const ECC_LENGTH=15;

function multiply(x,y){
  let z=0;
  for(let i=7;i>=0;i--){z=(z<<1)^((z>>>7)*0x11d);z^=((y>>>i)&1)*x;}
  return z;
}
function powerOfTwo(exponent){let value=1;for(let i=0;i<exponent;i++)value=multiply(value,2);return value;}

function codewords(text){
  const data=[...new TextEncoder().encode(text)];
  if(data.length>53)throw new Error('QR URL exceeds the local version-3 byte capacity.');
  const bits=[];
  const push=(value,length)=>{for(let i=length-1;i>=0;i--)bits.push((value>>>i)&1);};
  push(0b0100,4);push(data.length,8);for(const byte of data)push(byte,8);
  for(let i=0;i<Math.min(4,BYTE_CAPACITY*8-bits.length);i++)bits.push(0);
  while(bits.length%8)bits.push(0);
  const words=[];for(let i=0;i<bits.length;i+=8)words.push(bits.slice(i,i+8).reduce((a,b)=>(a<<1)|b,0));
  for(let pad=0;words.length<BYTE_CAPACITY;pad++)words.push(pad%2?0x11:0xec);
  let generator=[1];
  for(let i=0;i<ECC_LENGTH;i++){
    const next=Array(generator.length+1).fill(0);
    generator.forEach((value,j)=>{next[j]^=value;next[j+1]^=multiply(value,powerOfTwo(i));});
    generator=next;
  }
  const remainder=Array(ECC_LENGTH).fill(0);
  for(const byte of words){const factor=byte^remainder[0];remainder.shift();remainder.push(0);for(let i=0;i<ECC_LENGTH;i++)remainder[i]^=multiply(generator[i+1],factor);}
  return [...words,...remainder];
}

function matrixFor(text){
  const size=29,matrix=Array.from({length:size},()=>Array(size).fill(false)),reserved=Array.from({length:size},()=>Array(size).fill(false));
  const set=(x,y,dark)=>{if(x>=0&&x<size&&y>=0&&y<size){matrix[y][x]=dark;reserved[y][x]=true;}};
  const finder=(left,top)=>{for(let dy=-1;dy<=7;dy++)for(let dx=-1;dx<=7;dx++){const x=left+dx,y=top+dy;if(x<0||x>=size||y<0||y>=size)continue;const edge=Math.max(Math.abs(dx),Math.abs(dy));set(x,y,edge!==2&&edge!==4);}};
  finder(0,0);finder(size-7,0);finder(0,size-7);
  for(let i=8;i<size-8;i++){set(i,6,i%2===0);set(6,i,i%2===0);}
  for(let dy=-2;dy<=2;dy++)for(let dx=-2;dx<=2;dx++)set(22+dx,22+dy,Math.max(Math.abs(dx),Math.abs(dy))!==1);
  const data=codewords(text),dataBits=data.flatMap(byte=>Array.from({length:8},(_,i)=>(byte>>(7-i))&1));
  let bitIndex=0;
  for(let right=size-1;right>=1;right-=2){if(right===6)right=5;for(let vert=0;vert<size;vert++){const upward=((right+1)&2)===0,y=upward?size-1-vert:vert;for(let j=0;j<2;j++){const x=right-j;if(!reserved[y][x]){const value=(dataBits[bitIndex++]||0)^(((x+y)%2===0)?1:0);matrix[y][x]=value===1;}}}}
  const formatData=(1<<3)|0;let rem=formatData;for(let i=0;i<10;i++)rem=(rem<<1)^((rem>>>9)*0x537);const format=((formatData<<10)|rem)^0x5412;
  const formatBit=i=>((format>>>i)&1)!==0;
  for(let i=0;i<=5;i++)set(8,i,formatBit(i));set(8,7,formatBit(6));set(8,8,formatBit(7));set(7,8,formatBit(8));
  for(let i=9;i<15;i++)set(14-i,8,formatBit(i));
  for(let i=0;i<8;i++)set(size-1-i,8,formatBit(i));
  for(let i=8;i<15;i++)set(8,size-15+i,formatBit(i));
  set(8,size-8,true);
  return matrix;
}

export function qrSvg(text){
  const matrix=matrixFor(text),quiet=4,size=matrix.length+quiet*2;
  const cells=[];matrix.forEach((row,y)=>row.forEach((dark,x)=>{if(dark)cells.push(`M${x+quiet} ${y+quiet}h1v1h-1z`);}));
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${size} ${size}" role="img" aria-label="Kode QR menuju ${text}"><title>${text}</title><rect width="${size}" height="${size}" fill="#fff"/><path d="${cells.join('')}" fill="#173f3a"/></svg>`;
}
