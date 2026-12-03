"""Bounded web navigation sample, not a sustained native memory/jank certification."""
import json
import time
from pathlib import Path
import final_qa_web as qa
import capture_mobile_screens as capture
from release_blockers_e2e import login

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'review/release-readiness'
capture.URL = 'http://127.0.0.1:8767/build/release-blockers-web/'
capture.OUT = OUT
qa.OUT = OUT


def main():
    fixture = json.loads((OUT / 'fixture.json').read_text(encoding='utf-8'))
    c = qa.Browser()
    c.save = lambda: None
    result = {'scope': '180-second headless Chrome sample; JS heap only, not total Flutter/native memory', 'samples': []}
    try:
        c.call('Runtime.enable')
        c.call('Performance.enable')
        login(c, 'siswa', fixture['username'], 'QA-only-2026!')
        routes = ['/siswa', '/siswa/evaluasi', '/siswa/kemajuan', '/siswa/profil']
        inventory = {r['path'] for r in c.js('docInventory')}
        routes = [r for r in routes if r in inventory]
        assert len(routes) >= 3
        start = time.monotonic()
        while time.monotonic() - start < 180:
            for route in routes:
                c.js('docNavigate("siswa:'+str(fixture['student'])+'",'+json.dumps(route)+',null)')
                time.sleep(3)
                metrics = {m['name']: m['value'] for m in c.call('Performance.getMetrics')['metrics']}
                result['samples'].append({'seconds': round(time.monotonic()-start, 2), 'route': route, 'jsHeapUsed': metrics.get('JSHeapUsedSize'), 'jsHeapTotal': metrics.get('JSHeapTotalSize')})
                assert not c.state()['errors'] and not c.runtime_errors
        result.update(status='PASS', navigations=len(result['samples']), runtimeErrors=c.runtime_errors,
                      httpErrors=[r for r in c.responses if r['status'] >= 400])
        assert not result['httpErrors']
    except Exception as error:
        result.update(status='FAIL', error=str(error))
        raise
    finally:
        (OUT / 'bounded-soak.json').write_text(json.dumps(result, indent=2), encoding='utf-8')
        c.close()
        print(json.dumps({k: v for k, v in result.items() if k != 'samples'}))


if __name__ == '__main__':
    main()
