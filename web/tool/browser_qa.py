"""Real Chrome/Edge CDP checks; artifacts remain under web/review."""
import argparse,base64,json,os,subprocess,time,urllib.request
from pathlib import Path
import websocket
from PIL import Image,ImageChops,ImageStat,ImageDraw

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'review/visual-qa'
BASE='http://127.0.0.1:5174'
class Browser:
    def __init__(self,edge=False,microphone=False):
        with urllib.request.urlopen(BASE+'/api/v1/health',timeout=5) as response:
            if response.headers.get('X-Bacatepat-QA')!='bacatepat_qa_20261203:3308':raise RuntimeError('Refusing UI QA: isolated QA backend marker missing')
        if json.load(urllib.request.urlopen(BASE+'/config.json',timeout=5)).get('apiBase')!='/api/v1':raise RuntimeError('Refusing UI QA: API base must use the guarded same-origin QA proxy')
        self.seq=0;self.errors=[];self.failures=[];self.responses=[]
        binary=Path('C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe') if edge else Path(os.environ['LOCALAPPDATA'])/'Google/Chrome/Application/chrome.exe'
        self.port=int(os.environ.get('WEB_QA_PORT',9375 if edge else 9374))
        profile=ROOT/'.cache'/f'qa-browser-{self.port}';profile.mkdir(parents=True,exist_ok=True)
        args=[str(binary),'--headless=new','--disable-gpu','--no-first-run','--no-default-browser-check','--remote-allow-origins=http://localhost',f'--remote-debugging-port={self.port}',f'--user-data-dir={profile}',BASE]
        if microphone:args[1:1]=(['--use-fake-ui-for-media-stream'] if microphone is True else [])+['--use-fake-device-for-media-stream']
        self.proc=subprocess.Popen(args,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,creationflags=subprocess.CREATE_NO_WINDOW)
        for _ in range(120):
            try:
                pages=json.load(urllib.request.urlopen(f'http://127.0.0.1:{self.port}/json'));page=next(p for p in pages if p.get('type')=='page');self.ws=websocket.create_connection(page['webSocketDebuggerUrl'],origin='http://localhost',timeout=45);break
            except (OSError,StopIteration):time.sleep(.2)
        else:raise RuntimeError('Browser CDP unavailable')
        self.call('Runtime.enable');self.call('Page.enable');self.call('Network.enable');self.size(1440,1200)
        self.call('Page.navigate',{'url':BASE});self.wait("document.querySelector('.welcome-copy')")
    def call(self,method,params=None):
        self.seq+=1;identifier=self.seq;self.ws.send(json.dumps({'id':identifier,'method':method,'params':params or {}}))
        while True:
            r=json.loads(self.ws.recv())
            if r.get('method')=='Runtime.exceptionThrown':self.errors.append(r['params'])
            if r.get('method')=='Network.loadingFailed' and not r['params'].get('canceled'):self.failures.append(r['params'])
            if r.get('method')=='Network.responseReceived':self.responses.append({'url':r['params']['response']['url'],'status':r['params']['response']['status']})
            if r.get('method')=='Fetch.requestPaused':
                self.seq+=1
                params={'requestId':r['params']['requestId']}
                fault=getattr(self,'fault',None)
                if fault=='hang':continue
                if fault:
                    params.update(responseCode=fault,responseHeaders=[{'name':'Content-Type','value':'application/json'}],body=base64.b64encode(b'{"message":"Gangguan server QA (injeksi transport)."}').decode())
                    self.ws.send(json.dumps({'id':self.seq,'method':'Fetch.fulfillRequest','params':params}))
                else:
                    if getattr(self,'rewrite_api',False):params['url']=r['params']['request']['url'].replace('http://127.0.0.1:8008/api/','http://127.0.0.1:8009/api/')
                    self.ws.send(json.dumps({'id':self.seq,'method':'Fetch.continueRequest','params':params}))
            if r.get('id')==identifier:
                if 'error'in r:raise RuntimeError(r['error'])
                return r.get('result',{})
    def js(self,expression,gesture=False):
        r=self.call('Runtime.evaluate',{'expression':expression,'returnByValue':True,'awaitPromise':True,'userGesture':gesture})
        if 'exceptionDetails'in r:raise RuntimeError(r['exceptionDetails'])
        return r.get('result',{}).get('value')
    def wait(self,expression,timeout=40):
        start=time.time()
        while time.time()-start<timeout:
            if self.js('(()=>{try{return Boolean('+expression+')}catch{return false}})()'):return
            time.sleep(.2)
        raise RuntimeError(f'Timeout: {expression}; '+str(self.js('document.body.innerText'))[:800])
    def size(self,w,h):self.call('Emulation.setDeviceMetricsOverride',{'width':w,'height':h,'deviceScaleFactor':1,'mobile':False})
    def go(self,route):
        self.js(f'location.hash={json.dumps(route)}');time.sleep(.15);self.wait("!document.body.innerText.includes('Memuat ruang belajar…')");time.sleep(.5)
        for _ in range(6):
            if not any(t in self.js('document.body.innerText') for t in ['Too Many Attempts','Terlalu banyak permintaan']):break
            time.sleep(12);self.click('[data-action=retry]');self.wait("!document.body.innerText.includes('Memuat ruang belajar…')")
    def click(self,selector):
        box=self.js(f'(()=>{{const e=document.querySelector({json.dumps(selector)});e.scrollIntoView({{block:"center"}});const r=e.getBoundingClientRect();return {{x:r.x+r.width/2,y:r.y+r.height/2}}}})()')
        self.call('Input.dispatchMouseEvent',{'type':'mousePressed','button':'left','clickCount':1,**box});self.call('Input.dispatchMouseEvent',{'type':'mouseReleased','button':'left','clickCount':1,**box});time.sleep(.2)
    def fill(self,selector,value):self.js(f"(()=>{{const e=document.querySelector({json.dumps(selector)});e.value={json.dumps(value)};e.dispatchEvent(new Event('input',{{bubbles:true}}));e.dispatchEvent(new Event('change',{{bubbles:true}}));}})()")
    def login(self,role,username,password):
        self.go('/login/'+role);self.fill('[name=username]',username);self.fill('[name=password]',password);self.click('[type=submit]');self.wait("!!document.querySelector('.shell')||!!document.querySelector('[data-action=retry]')",60)
        for _ in range(6):
            if self.js("!!document.querySelector('.shell')"):return
            time.sleep(12);self.click('[data-action=retry]');self.wait("!document.body.innerText.includes('Memuat ruang belajar…')")
        raise RuntimeError('Login did not reach application: '+self.js('document.body.innerText'))
    def screenshot(self,name):
        self.js('document.fonts.ready');time.sleep(.2)
        h=max(1200,self.js('document.documentElement.scrollHeight'))
        r=self.call('Page.captureScreenshot',{'format':'png','captureBeyondViewport':True,'clip':{'x':0,'y':0,'width':1440,'height':h,'scale':1}});(OUT/name).write_bytes(base64.b64decode(r['data']))
    def close(self):
        try:self.call('Browser.close')
        except Exception:pass
        try:self.proc.wait(timeout=15)
        except subprocess.TimeoutExpired:self.proc.terminate()

def compare():
    records=[]
    refs=sorted((ROOT.parent/'design-desktop-pages').glob('*.png'))
    for p in refs:
        target=OUT/p.name
        if not target.exists():continue
        a=Image.open(p).convert('RGB');b=Image.open(target).convert('RGB');canvas=Image.new('RGB',a.size,'white');canvas.paste(b,(0,0));b=canvas
        side=Image.new('RGB',(2880,1200));side.paste(a,(0,0));side.paste(b,(1440,0));side.save(OUT/(p.stem+'-side-by-side.png'))
        Image.blend(a,b,.5).save(OUT/(p.stem+'-overlay.png'));diff=ImageChops.difference(a,b);diff.save(OUT/(p.stem+'-diff.png'))
        records.append({'reference':p.name,'mae':round(sum(ImageStat.Stat(diff).mean)/3,3),'viewport':[1440,1200]})
    sheet=Image.new('RGB',(1200,280*((len(records)+3)//4)),'#e5e5e5');draw=ImageDraw.Draw(sheet)
    for i,r in enumerate(records):
        im=Image.open(OUT/r['reference']);im.thumbnail((288,246));x=i%4*300;y=i//4*280;sheet.paste(im,(x,y));draw.text((x,y+250),r['reference'],fill='black')
    sheet.save(OUT/'contact-sheet.png');(OUT/'comparison.json').write_text(json.dumps(records,indent=2))

def captures():
    OUT.mkdir(parents=True,exist_ok=True);b=Browser();checks=[]
    try:
        b.screenshot('01-pembuka.png');b.go('/login/siswa');b.screenshot('02-login-siswa.png');b.go('/login/guru');b.screenshot('03-login-guru.png')
        b.login('siswa','demo.siswa.andi','BacaTepatDemo26!')
        for route,name in [('beranda','04-siswa-beranda'),('latihan','05-siswa-daftar-latihan'),('huruf','06-siswa-kenali-huruf'),('kemajuan','08-siswa-kemajuan'),('profil','09-siswa-profil')]:
            b.go('/siswa/'+route);b.screenshot(name+'.png');checks.append({'route':'/siswa/'+route,'rendered':not b.js("document.body.innerText.includes('Silakan coba kembali')")})
        for width in [320,390,768,1280,1366,1920]:
            b.size(width,844 if width<1000 else 900);checks.append({'width':width,'route':'/siswa/profil','noOverflow':b.js('document.documentElement.scrollWidth<=innerWidth')})
        b.size(1440,1200)
        b.js("sessionStorage.removeItem('bacatepat.token');location.reload()");time.sleep(1);b.login('guru','demo.guru.rina','BacaTepatDemo26!')
        for route,name in [('ringkasan','10-guru-ringkasan'),('siswa','11-guru-data-siswa'),('kelas','12-guru-data-kelas'),('materi','13-guru-bank-materi'),('rekaman','14-guru-evaluasi-rekaman'),('lainnya','15-guru-menu-lainnya'),('profil','16-guru-profil'),('formulir/kelas','17-guru-formulir')]:
            b.go('/guru/'+route);b.screenshot(name+'.png');checks.append({'route':'/guru/'+route,'rendered':not b.js("document.body.innerText.includes('Silakan coba kembali')")});time.sleep(2)
        checks.append({'unhandledExceptions':b.errors,'networkFailures':b.failures})
    finally:b.close();(OUT/'browser-results.json').write_text(json.dumps(checks,indent=2),encoding='utf8')
    compare()
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--compare',action='store_true');args=p.parse_args();compare() if args.compare else captures()
