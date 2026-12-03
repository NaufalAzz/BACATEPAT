"""Focused CLI/build configuration tests; no keys, external requests, or production DB."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
from contextlib import ExitStack
import uuid

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'mobile/review/release-hardening'
ENV = dict(os.environ, APP_ENV='testing', APP_DEBUG='false', DB_HOST='127.0.0.1', DB_PORT='3308',
           DB_DATABASE='bacatepat_qa_readiness_20261203', DB_USERNAME='root', DB_PASSWORD='', BACATEPAT_INTEGRATION_TEST='1')


def run(args, env=ENV):
    return subprocess.run(args, cwd=ROOT, env=env, capture_output=True)


def main():
    checks = []

    def check(name, condition):
        checks.append({'name': name, 'status': 'PASS' if condition else 'FAIL'})
        assert condition, name

    default = run(['php', 'api/artisan', 'schedule:list', '--json'])
    check('Default scheduler registers non-destructive retention', default.returncode == 0 and 'rekaman:retensi' in default.stdout.decode() and '--execute' not in default.stdout.decode())
    enabled = run(['php', 'api/artisan', 'schedule:list', '--json'], dict(ENV, RECORDING_RETENTION_APPROVED='true', RECORDING_RETENTION_DELETE_ENABLED='true', RECORDING_RETENTION_NOTIFY_ENABLED='true'))
    check('Approved scheduler adds explicit notify and execute flags', enabled.returncode == 0 and '--execute' in enabled.stdout.decode() and '--notify' in enabled.stdout.decode())
    blocked = run(['php', 'api/artisan', 'about'], dict(ENV, APP_ENV='production'))
    check('Incomplete production fails bootstrap before database access', blocked.returncode != 0 and b'Production configuration incomplete' in blocked.stdout+blocked.stderr)
    check('Production diagnostics omit credential values', b'base64:' not in blocked.stdout+blocked.stderr)
    (OUT / 'production-guard.log').write_bytes(blocked.stdout+blocked.stderr)
    template = ROOT / 'mobile/config/production.example.json'
    build = ['powershell', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', str(ROOT / 'mobile/tool/build_release.ps1'), '-CheckOnly']
    incomplete = run([*build, '-Config', str(template)])
    check('Blank production mobile/web template fails release input validation', incomplete.returncode != 0 and b'Production build blocked' in incomplete.stdout+incomplete.stderr)
    # Unit-only URLs use the reserved .invalid TLD; CheckOnly never builds, connects, or deploys them.
    private = ROOT / 'mobile/.dart_tool/release-hardening-tests'
    private.mkdir(parents=True, exist_ok=True)
    with ExitStack() as cleanup:
        config = private / ('config-'+uuid.uuid4().hex+'.json')
        assert config.resolve().is_relative_to(private.resolve())
        cleanup.callback(config.unlink, missing_ok=True)
        for value in ['http://localhost:8000/api/v1', 'https://127.0.0.1/api/v1', 'https://10.0.2.2/api/v1', 'https://u:p@fixture.invalid/api/v1', 'https://fixture.invalid/api/v1?key=x']:
            config.write_text(json.dumps({'API_BASE_URL': value}), encoding='utf-8')
            result = run([*build, '-Config', str(config)])
            check('Unsafe API configuration rejected '+str(len(checks)), result.returncode != 0)
        config.write_text(json.dumps({'API_BASE_URL': 'https://fixture.invalid/api/v1', 'BACATEPAT_DEMO': False}), encoding='utf-8')
        result = run([*build, '-Config', str(config)])
        check('Well-formed web build input accepted offline only', result.returncode == 0)
        config.write_text(json.dumps({'API_BASE_URL': 'https://fixture.invalid/api/v1', 'BACATEPAT_DEMO': True}), encoding='utf-8')
        check('Demo build prohibited in production wrapper', run([*build, '-Config', str(config)]).returncode != 0)
    baseline = json.loads((ROOT / 'mobile/review/redesign/audio-before.json').read_text(encoding='utf-8'))
    hashes = {path: hashlib.sha256((ROOT / 'mobile' / path).read_bytes()).hexdigest() for path in baseline}
    check('All 52 Sofia files SHA-256 identical', len(hashes) == 52 and hashes == baseline)
    (OUT / 'audio-sha256.json').write_text(json.dumps({'PASS': 52, 'FAIL': 0, 'files': hashes}, indent=2), encoding='utf-8')
    protected = run(['git', 'diff', '--name-only', 'HEAD', '--', 'mobile/lib', 'mobile/assets', 'mobile/web', 'designbaru'])
    check('Dart UI/routes/Arimo/assets/reference sources unchanged', protected.stdout.strip() == b'')
    (OUT / 'configuration-tests.json').write_text(json.dumps({'checks': checks, 'PASS': len(checks), 'FAIL': 0}, indent=2), encoding='utf-8')
    print(json.dumps({'PASS': len(checks), 'FAIL': 0}))


if __name__ == '__main__':
    main()
