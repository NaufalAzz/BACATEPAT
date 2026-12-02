"""Exercise real redesigned Flutter controls without replacing the audio player."""
import json
import os
import time
from pathlib import Path
import capture_mobile_screens as capture

ROOT = Path(__file__).resolve().parents[1]
REVIEW = ROOT / os.environ.get('BACATEPAT_REVIEW_DIR', 'review/redesign')
capture.OUT = REVIEW / 'interaction'


def main():
    c = capture.Capture()
    checks = []
    try:
        c.js('''window.uiAudio=[];window.uiMaxActive=0;window.uiAudioErrors=[];
            const OriginalAudio=Audio;window.Audio=function(src){const a=new OriginalAudio(src);
            uiAudio.push(a);a.addEventListener('playing',()=>{uiMaxActive=Math.max(uiMaxActive,uiAudio.filter(x=>!x.paused&&!x.ended).length);});
            a.addEventListener('error',()=>{if(a.error)uiAudioErrors.push(a.error.code);});return a;};''')
        pages = {p['id']: p for p in c.inventory}
        c.go(pages['S11'])
        assert c.js('uiAudio.every(a=>a.paused)'), 'Unexpected autoplay'
        checks.append('No autoplay on route entry')
        for name in ['#alphabet-replay', '#alphabet-example-audio']:
            c.tap(name)
            for _ in range(40):
                if c.js('uiAudio.some(a=>!a.paused&&!a.ended)'): break
                time.sleep(.05)
            else: raise AssertionError('No actual media playback for '+name)
            for _ in range(100):
                if c.js('uiAudio.every(a=>a.paused||a.ended)'): break
                time.sleep(.05)
            else: raise AssertionError('Playback did not finish')
            checks.append(name+' actual MP3 plays and completes')
        c.tap('#alphabet-replay')
        c.tap('#alphabet-replay')
        c.tap('#alphabet-next')
        c.tap('#alphabet-example-audio')
        c.go(pages['S2'])
        time.sleep(.2)
        assert c.js('uiAudio.every(a=>a.paused||a.ended)'), 'Route cleanup left audio running'
        assert c.js('uiMaxActive') == 1, 'Overlapping audio'
        assert not c.js('uiAudioErrors'), c.js('uiAudioErrors')
        checks.extend(['Replay/selection/word controls share one active player', 'Route exit stops playback'])
        media = c.js('uiAudio.map(a=>({src:a.currentSrc||a.src,rate:a.playbackRate,volume:a.volume,paused:a.paused}))')
        assert all(m['rate']==1 and m['volume']==1 for m in media)
        for identifier, expected in [('S11', 'Pilih latihannya'), ('S6', 'Pilih latihannya'),
                                     ('G13', 'Yang perlu perhatian hari ini.')]:
            c.go(pages[identifier])
            button = next(t for t in c.state()['texts'] if t['text'] == 'Kembali' and 0 <= t['y'] < 120)
            point = {'x': button['x'] + button['w']/2, 'y': button['y'] + button['h']/2}
            for kind in ['mousePressed', 'mouseReleased']:
                c.call('Input.dispatchMouseEvent', dict(type=kind, button='left', clickCount=1, **point))
            time.sleep(.6)
            assert any(t['text'] == expected for t in c.state()['texts']), identifier+' back destination'
        checks.append('Direct focus routes return to primary navigation, including an empty exercise')
        c.go(pages['G2']);c.tap('Lainnya');c.tap('Tes diagnostik')
        assert any(t['text'] == 'Daftar tes' for t in c.state()['texts']), 'Teacher menu route'
        checks.append('Teacher More menu opens the existing diagnostic route')
        c.go(pages['G2'])
        avatar = next(t for t in c.state()['texts'] if t['text'] == 'Buka profil Guru')
        for kind in ['mousePressed', 'mouseReleased']:
            c.call('Input.dispatchMouseEvent', dict(type=kind, button='left', clickCount=1,
                   x=avatar['x']+avatar['w']/2, y=avatar['y']+avatar['h']/2))
        time.sleep(.6)
        assert any(t['text'] == 'Kenyamanan membaca' for t in c.state()['texts']), 'Profile avatar route'
        checks.append('Teacher profile remains accessible through the header avatar')
        for page, label, stem in [('S11', 'Vokal', 'alphabet-vowels'), ('S11', 'Konsonan', 'alphabet-consonants'),
                                   ('G17', 'Ganti kata sandi', 'teacher-password-dialog')]:
            c.go(pages[page]);c.tap(label, contains=page=='S11');c.snap(stem, full=page=='S11')
        result = {'passed': checks, 'maxActive': c.js('uiMaxActive'), 'media': media,
                  'errors': c.js('uiAudioErrors'), 'naturalnessValidated': False}
        (REVIEW/'audio-ui-test.json').write_text(json.dumps(result, indent=2), encoding='utf-8')
        print(json.dumps(result, indent=2), flush=True)
    finally:
        c.close()


if __name__ == '__main__': main()
