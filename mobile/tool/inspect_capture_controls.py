import json
from capture_mobile_screens import Capture, ROOT

c = Capture()
try:
    pages = {p['id']: p for p in c.inventory}
    for identifier, control in [('G16', '#report-period'), ('G10', '#generate-question')]:
        c.go(pages[identifier])
        print(identifier, 'before', [t for t in c.state()['texts'] if t['text'] == control], flush=True)
        c.tap(control)
        state = c.state()
        print(identifier, 'after', [t['text'] for t in state['texts']], flush=True)
        c.png().save(ROOT / ('.dart_tool/capture-' + identifier + '.png'))
        scroll = c.main_scroll()
        if scroll:
            c.move(scroll['id'], scroll['max'])
            print(identifier, 'bottom', [t['text'] for t in c.state()['texts']], flush=True)
finally:
    c.records = json.loads((ROOT / 'review/screenshots/mobile-390x844/manifest.json').read_text(encoding='utf-8'))['screenshots']
    c.failures = json.loads((ROOT / 'review/screenshots/mobile-390x844/manifest.json').read_text(encoding='utf-8'))['failures']
    c.close()
