"""Targeted comparison after correcting stretched identity panels."""
import os,json,time
import browser_qa
from browser_qa import Browser,OUT,compare
browser_qa.BASE='http://127.0.0.1:5175';os.environ['WEB_QA_PORT']='9390'
b=Browser();records=[]
try:
    for role,user,file,limit in [('siswa','demo.siswa.andi','09-siswa-profil.png',270),('guru','demo.guru.rina','16-guru-profil.png',325)]:
        if records:b.js('sessionStorage.removeItem("bacatepat.token");location.reload()');time.sleep(.7)
        b.login(role,user,'BacaTepatDemo26!')
        if role=='siswa':b.go('/siswa/beranda');b.screenshot('04-siswa-beranda.png')
        b.go('/'+role+'/profil');height=b.js('document.querySelector(".identity").getBoundingClientRect().height');assert height<=limit,(role,height)
        b.screenshot(file);sizes=[]
        for w in [320,390,768,1440]:b.size(w,1200);sizes.append({'width':w,'noOverflow':b.js('document.documentElement.scrollWidth<=innerWidth')})
        assert all(x['noOverflow'] for x in sizes)
        records.append({'page':file,'identityHeight':height,'sizes':sizes});b.size(1440,1200)
    assert not b.errors,b.errors
finally:b.close();(OUT/'profile-geometry.json').write_text(json.dumps(records,indent=2));compare()
