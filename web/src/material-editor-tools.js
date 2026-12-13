export const newBlockId=()=>globalThis.crypto?.randomUUID?.()||`blok-${Date.now()}-${Math.random().toString(36).slice(2)}`;

export function ensureBlockIds(blocks){
  const seen=new Set();
  return blocks.map(block=>{
    const id=String(block.id||'');
    if(id && !seen.has(id)){seen.add(id);return block;}
    const next=newBlockId();seen.add(next);return {...block,id:next};
  });
}

export function youtubePreview(value){
  try{
    const url=new URL(value);
    if(url.protocol!=='https:'||url.username||url.password||!['youtube.com','www.youtube.com','youtu.be','www.youtube-nocookie.com'].includes(url.hostname))return null;
    const id=url.hostname==='youtu.be'?url.pathname.slice(1):url.searchParams.get('v')||url.pathname.split('/').at(-1);
    if(!/^[\w-]{11}$/.test(id))return null;
    return {id,embed:`https://www.youtube-nocookie.com/embed/${id}`,watch:`https://www.youtube.com/watch?v=${id}`};
  }catch{return null;}
}

export function recoveryKey(userId,materialId){return `bacatepat.material-editor.${userId}.${materialId||'new'}`;}
