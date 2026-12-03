"""Read-only visual and accessibility checks against the isolated QA API."""
import argparse, base64, json, os, time
from pathlib import Path
from PIL import Image, ImageChops, ImageStat, ImageDraw
import browser_qa
from browser_qa import Browser, ROOT

OUT = ROOT / 'review/refinement'
REFS = ROOT.parent / 'design-desktop-pages'
SIZES = [(1920,1080),(1440,900),(1366,768),(1280,720),(1024,900),(768,1024),(360,844),(390,844),(430,932)]
PAGES = [('beranda','04-siswa-beranda'),('latihan','05-siswa-daftar-latihan'),('huruf','06-siswa-kenali-huruf'),('kemajuan','08-siswa-kemajuan'),('profil','09-siswa-profil')]
TEACHER = [('ringkasan','10-guru-ringkasan'),('siswa','11-guru-data-siswa'),('kelas','12-guru-data-kelas'),('materi','13-guru-bank-materi'),('rekaman','14-guru-evaluasi-rekaman'),('lainnya','15-guru-menu-lainnya'),('profil','16-guru-profil'),('formulir/kelas','17-guru-formulir')]
RESULTS = []

def record(name, ok, detail=None):
    RESULTS.append(dict(name=name,status='PASS' if ok else 'FAIL',detail=detail))
    print(('PASS ' if ok else 'FAIL ')+name, flush=True)
    (OUT/'checks.json').write_text(json.dumps(RESULTS,indent=2),encoding='utf8')

def switch_account(b, role, user, password):
    b.js("sessionStorage.removeItem('bacatepat.token');location.hash='/';location.reload()")
    b.wait("document.querySelector('.welcome-copy')")
    b.login(role,user,password)

def capture(phase):
    target=OUT/phase;target.mkdir(parents=True,exist_ok=True)
    browser_qa.OUT=target
    b=Browser(); states=[]
    try:
        b.screenshot('01-pembuka.png')
        for role,number in [('siswa','02'),('guru','03')]:
            b.go('/login/'+role);b.screenshot(f'{number}-login-{role}.png')
        b.login('siswa','demo.siswa.andi','BacaTepatDemo26!')
        for route,name in PAGES:
            b.go('/siswa/'+route);b.screenshot(name+'.png');states.append({'page':name,'route':'/siswa/'+route})
        fixture=json.loads((ROOT/'review/fixture.json').read_text())
        switch_account(b,'siswa',fixture['username'],fixture['password'])
        b.js('sessionStorage.setItem("bacatepat.attempt",'+json.dumps(json.dumps({'kind':'diagnostik','id':fixture['diagnosticAttempt']}))+')')
        b.go('/siswa/kerjakan');b.screenshot('07-siswa-pengerjaan-latihan.png')
        switch_account(b,'guru','demo.guru.rina','BacaTepatDemo26!')
        for route,name in TEACHER:
            b.go('/guru/'+route);b.screenshot(name+'.png');states.append({'page':name,'route':'/guru/'+route})
        if b.errors:raise RuntimeError(b.errors)
        if len(list(target.glob('*.png')))!=17:raise RuntimeError('Missing reference capture')
        (target/'capture.json').write_text(json.dumps({'states':states,'viewport':[1440,1200],'exceptions':b.errors,'networkFailures':b.failures},indent=2))
    finally:b.close()

def compare():
    rows=[];target=OUT/'visual';target.mkdir(exist_ok=True)
    for p in sorted(REFS.glob('*.png')):
        ref=Image.open(p).convert('RGB');row={'page':p.stem}
        for phase in ['before','after']:
            shot=Image.open(OUT/phase/p.name).convert('RGB');im=Image.new('RGB',ref.size,'white');im.paste(shot,(0,0))
            diff=ImageChops.difference(ref,im);row[phase+'MAE']=round(sum(ImageStat.Stat(diff).mean)/3,4)
            if phase=='after':
                side=Image.new('RGB',(2880,1200));side.paste(ref);side.paste(im,(1440,0));side.save(target/(p.stem+'-side-by-side.png'))
                Image.blend(ref,im,.5).save(target/(p.stem+'-overlay.png'));diff.save(target/(p.stem+'-diff.png'))
        row['delta']=round(row['afterMAE']-row['beforeMAE'],4);rows.append(row)
    sheet=Image.new('RGB',(1600,350*5),'#e5e5e5');draw=ImageDraw.Draw(sheet)
    for i,p in enumerate(sorted(REFS.glob('*.png'))):
        im=Image.open(OUT/'after'/p.name).crop((0,0,1440,1200));im.thumbnail((384,320));x=i%4*400;y=i//4*350;sheet.paste(im,(x,y));draw.text((x+5,y+325),p.stem,fill='black')
    sheet.save(target/'contact-sheet.png');(OUT/'comparison.json').write_text(json.dumps(rows,indent=2))

GEOMETRY = """(()=>{const visible=e=>{const r=e.getBoundingClientRect(),s=getComputedStyle(e);return r.width&&r.height&&s.visibility!=='hidden'&&s.display!=='none'};const bad=[...document.querySelectorAll('main a,main button,main input,main select,main textarea,.nav a')].filter(visible).filter(e=>{const r=e.getBoundingClientRect();const scroller=e.closest('.review-tabs,.class-tabs,.table-scroll');return !scroller&&(r.left<-.5||r.right>innerWidth+.5)}).map(e=>({tag:e.tagName,text:(e.innerText||e.name||'').slice(0,50),box:e.getBoundingClientRect().toJSON()}));return {viewport:[innerWidth,innerHeight],scroll:document.documentElement.scrollWidth,noOverflow:document.documentElement.scrollWidth<=innerWidth,offscreen:bad}})()"""

def verify(edge=False):
    b=Browser(edge=edge,microphone=True);label='Edge' if edge else 'Chrome'
    try:
        for role,user,routes in [('siswa','demo.siswa.andi',[('/', 'welcome'),('/login/siswa','login'),*[(f'/siswa/{r}',n) for r,n in PAGES]]),('guru','demo.guru.rina',[(f'/guru/{r}',n) for r,n in TEACHER])]:
            if role=='guru':switch_account(b,role,user,'BacaTepatDemo26!')
            else:b.login(role,user,'BacaTepatDemo26!')
            for route,name in routes:
                b.go(route)
                record(label+' render '+route,not b.js("document.body.innerText.includes('Silakan coba kembali')"))
                for w,h in (SIZES if not edge else [(1440,900),(390,844)]):
                    b.size(w,h);g=b.js(GEOMETRY);record(label+f' geometry {route} {w}x{h}',g['noOverflow'] and not g['offscreen'],g)
                b.size(1440,1200)
            b.go('/'+role+'/profil')
            b.call('Accessibility.enable');tree=b.call('Accessibility.getFullAXTree')['nodes']
            switches=[n for n in tree if n.get('role',{}).get('value')=='switch' and not n.get('ignored')]
            record(label+' named accessible switches '+role,len(switches)==2 and all(n.get('name',{}).get('value') for n in switches))
            b.js("document.querySelector('[data-pref=\"reduced-motion\"]').focus()")
            b.call('Input.dispatchKeyEvent',{'type':'keyDown','key':' ','code':'Space','windowsVirtualKeyCode':32});b.call('Input.dispatchKeyEvent',{'type':'keyUp','key':' ','code':'Space','windowsVirtualKeyCode':32})
            record(label+' keyboard Space toggles reduced motion '+role,b.js("document.body.classList.contains('reduced-motion')"))
            record(label+' focused switch visible outline '+role,b.js("getComputedStyle(document.activeElement).outlineStyle==='solid'&&parseFloat(getComputedStyle(document.activeElement).outlineWidth)>=3"))
            b.click('[data-pref=reduced-motion]')
            b.click('[data-global=logout]');record(label+' logout dialog accessible '+role,b.js("document.querySelector('dialog').open&&document.querySelector('dialog').hasAttribute('aria-labelledby')"))
            b.call('Input.dispatchKeyEvent',{'type':'keyDown','key':'Escape','code':'Escape','windowsVirtualKeyCode':27});b.call('Input.dispatchKeyEvent',{'type':'keyUp','key':'Escape','code':'Escape','windowsVirtualKeyCode':27})
            record(label+' Escape restores focus '+role,b.js("!document.querySelector('dialog').open&&document.activeElement.matches('[data-global=logout]')"))
            b.call('Emulation.setEmulatedMedia',{'features':[{'name':'prefers-reduced-motion','value':'reduce'}]})
            record(label+' OS reduced motion respected '+role,b.js("getComputedStyle(document.querySelector('.btn')).transitionDuration==='0s'"))
            b.call('Emulation.setEmulatedMedia',{'features':[]})
        record(label+' unhandled exceptions',not b.errors,b.errors)
    finally:b.close()

def inspect_final():
    b=Browser()
    try:
        b.login('siswa','demo.siswa.andi','BacaTepatDemo26!')
        colors=b.js("[getComputedStyle(document.querySelector('.muted')).color,getComputedStyle(document.body).backgroundColor]")
        record('Final computed student muted/body palette',colors==['rgb(91, 115, 120)','rgb(251, 248, 240)'],colors)
        b.go('/siswa/huruf')
        for w,h in SIZES:
            b.size(w,h);g=b.js(GEOMETRY);record(f'Final alphabet illustration geometry {w}x{h}',g['noOverflow'] and not g['offscreen'],g)
        b.size(1440,1200)
        record('Final back button accessible name',b.js("document.querySelector('.back').getAttribute('aria-label')==='Kembali'"))
        switch_account(b,'guru','demo.guru.rina','BacaTepatDemo26!')
        colors=b.js("[getComputedStyle(document.querySelector('.muted')).color,getComputedStyle(document.body).backgroundColor]")
        record('Final computed teacher muted/body palette',colors==['rgb(88, 113, 141)','rgb(245, 248, 252)'],colors)
        b.go('/guru/profil');b.click('[data-action=edit-profile]');b.call('Accessibility.enable')
        nodes=b.call('Accessibility.getFullAXTree')['nodes']
        record('Final dialog accessible name from actual AX tree',any(n.get('role',{}).get('value')=='dialog' and n.get('name',{}).get('value')=='Ubah profil' for n in nodes))
        record('Final inspect console exceptions',not b.errors,b.errors)
    finally:b.close()

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('mode',choices=['before','after','verify','compare','inspect']);p.add_argument('--edge',action='store_true');a=p.parse_args()
    OUT.mkdir(parents=True,exist_ok=True);os.environ['WEB_QA_PORT']='9412' if a.edge else '9411'
    if a.mode in ['after','verify','inspect']:browser_qa.BASE='http://127.0.0.1:5175'
    if a.mode in ['before','after']:capture(a.mode)
    elif a.mode=='compare':compare()
    elif a.mode=='inspect':
        if (OUT/'checks.json').exists():RESULTS.extend(json.loads((OUT/'checks.json').read_text()))
        inspect_final()
    else:
        if a.edge and (OUT/'checks.json').exists():RESULTS.extend(json.loads((OUT/'checks.json').read_text()))
        verify(a.edge)
