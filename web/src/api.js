export class ApiError extends Error {
  constructor(message,status=0,errors={}) {super(message);this.status=status;this.errors=errors;}
}
const responseMessage=(status,body,headers)=>{
  if(status===401)return 'Sesi berakhir. Masuk kembali untuk melanjutkan.';
  if(status===403)return /persetujuan wali/i.test(body?.message||'')?'Persetujuan wali belum tersedia. Hubungi guru.':'Akun ini tidak memiliki izin untuk tindakan tersebut.';
  if(status===404)return 'Data tidak ditemukan atau tidak dapat diakses.';
  if(status===408||status===504)return 'Server terlalu lama merespons. Periksa koneksi, lalu coba lagi.';
  if(status===413)return 'Berkas terlalu besar. Pilih berkas yang lebih kecil.';
  if(status===429){const seconds=Number(headers.get('Retry-After'));return `Terlalu banyak permintaan. Tunggu ${Number.isFinite(seconds)&&seconds>0?Math.ceil(seconds):60} detik, lalu coba lagi.`;}
  if(status>=500)return 'Layanan sedang bermasalah. Coba lagi beberapa saat lagi.';
  if(status===422)return !body?.errors&&typeof body?.message==='string'&&!/^(The .* field|Validation failed)|SQLSTATE|Exception|Stack trace|\/var\/|[A-Z]:\\/i.test(body.message)?body.message:'Periksa kembali isian formulir.';
  if(status===409)return typeof body?.message==='string'&&!/SQLSTATE|Exception|Stack trace|\/var\/|[A-Z]:\\/i.test(body.message)?body.message:'Data telah berubah atau masih digunakan. Muat ulang sebelum mencoba lagi.';
  return `Permintaan gagal (${status}). Coba lagi.`;
};
export class Api {
  constructor(base='/api/v1',storage=globalThis.sessionStorage){this.base=base.replace(/\/$/,'');this.storage=storage;this.token=storage?.getItem('bacatepat.token')||'';}
  setToken(token){this.token=token;token?this.storage?.setItem('bacatepat.token',token):this.storage?.removeItem('bacatepat.token');}
  async request(route,{method='GET',data,signal,blob=false}={}) {
    const controller=new AbortController();const timer=setTimeout(()=>controller.abort(),30000);
    const abort=()=>controller.abort();signal?.addEventListener('abort',abort,{once:true});
    if(signal?.aborted)controller.abort();
    try {
      const multipart=typeof FormData!=='undefined'&&data instanceof FormData;
      const headers={Accept:blob?'*/*':'application/json',...(this.token?{Authorization:`Bearer ${this.token}`}:{})};
      if(data&&!multipart)headers['Content-Type']='application/json';
      const r=await fetch(`${this.base}/${route}`,{method,headers,body:data?(multipart?data:JSON.stringify(data)):undefined,signal:controller.signal,cache:'no-store',credentials:'omit',redirect:'error'});
      if(blob&&r.ok)return r.blob();
      let body;try{body=await r.json();}catch{if(!r.ok){if(r.status===401)this.setToken('');throw new ApiError(responseMessage(r.status,null,r.headers),r.status);}throw new ApiError('Respons server tidak valid.',r.status);}
      if(!r.ok){if(r.status===401)this.setToken('');throw new ApiError(responseMessage(r.status,body,r.headers),r.status,r.status===422&&body?.errors&&typeof body.errors==='object'?body.errors:{});}
      return body;
    }catch(e){if(e instanceof ApiError)throw e;throw new ApiError(e.name==='AbortError'?'Permintaan terhenti atau melewati 30 detik. Silakan coba lagi.':'Server tidak dapat dihubungi. Periksa koneksi dan coba lagi.');}
    finally{clearTimeout(timer);signal?.removeEventListener('abort',abort);}
  }
  get(p,options={}){return this.request(p,options);}
  post(p,data){return this.request(p,{method:'POST',data});}
  put(p,data){return this.request(p,{method:'PUT',data});}
  patch(p,data){return this.request(p,{method:'PATCH',data});}
}
