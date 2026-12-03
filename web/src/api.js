export class ApiError extends Error {
  constructor(message,status=0,errors={}) {super(message);this.status=status;this.errors=errors;}
}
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
      let body;try{body=await r.json();}catch{throw new ApiError('Respons server tidak valid.',r.status);}
      if(!r.ok){if(r.status===401)this.setToken('');const message=r.status===429?`Terlalu banyak permintaan. Tunggu ${Number(r.headers.get('Retry-After'))||60} detik, lalu coba lagi.`:body.message||`Permintaan gagal (${r.status}).`;throw new ApiError(message,r.status,body.errors);}
      return body;
    }catch(e){if(e instanceof ApiError)throw e;throw new ApiError(e.name==='AbortError'?'Permintaan terhenti atau melewati 30 detik. Silakan coba lagi.':'Server tidak dapat dihubungi. Periksa koneksi dan coba lagi.');}
    finally{clearTimeout(timer);signal?.removeEventListener('abort',abort);}
  }
  get(p,options={}){return this.request(p,options);}
  post(p,data){return this.request(p,{method:'POST',data});}
  put(p,data){return this.request(p,{method:'PUT',data});}
  patch(p,data){return this.request(p,{method:'PATCH',data});}
}
