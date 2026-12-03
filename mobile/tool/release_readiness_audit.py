"""Record release metadata without copying secrets into review evidence."""
import hashlib
import json
from pathlib import Path
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[2]
MOBILE = ROOT / 'mobile'
OUT = MOBILE / 'review/release-readiness'


def main():
    baseline = json.loads((MOBILE / 'review/redesign/audio-before.json').read_text(encoding='utf-8'))
    sha = lambda data: hashlib.sha256(data).hexdigest()
    rows = []
    apk_path = MOBILE / 'build/app/outputs/flutter-apk/app-debug.apk'
    with zipfile.ZipFile(apk_path) as apk:
        for path, expected in baseline.items():
            values = {'source': sha((MOBILE / path).read_bytes()),
                      'web': sha((MOBILE / 'build/web/assets' / path).read_bytes()),
                      'apkDebug': sha(apk.read('assets/flutter_assets/'+path))}
            assert all(value == expected for value in values.values()), path
            rows.append({'path': path, 'expected': expected, 'actual': values})
    assert len(rows) == 52
    (OUT / 'audio-sha256.json').write_text(json.dumps({'PASS': 52, 'FAIL': 0, 'files': rows}, indent=2), encoding='utf-8')
    env = {}
    for line in (ROOT / 'api/.env').read_text(encoding='utf-8').splitlines():
        if '=' in line and not line.lstrip().startswith('#'):
            key, value = line.split('=', 1)
            env[key.strip()] = value.strip().strip('"').strip("'")
    env_summary = {'environment': env.get('APP_ENV'), 'debugEnabled': env.get('APP_DEBUG') == 'true',
                   'appKeyConfigured': bool(env.get('APP_KEY')), 'databasePasswordConfigured': bool(env.get('DB_PASSWORD')),
                   'appUrlUsesHttps': env.get('APP_URL', '').startswith('https://'),
                   'productionDeploymentInspected': False, 'envSha256': sha((ROOT / 'api/.env').read_bytes())}
    protected = ['mobile/lib/app/app_router.dart', 'mobile/lib/app/navigation_plan.dart', 'mobile/assets', 'mobile/lib/core/theme']
    differences = subprocess.run(['git', 'diff', '--name-only', 'HEAD', '--', *protected], cwd=ROOT, capture_output=True, check=True).stdout.decode().splitlines()
    # Only source metadata is recorded; the APK signature is checked separately by apksigner.
    summary = {'audioCount': 52, 'protectedChanges': differences, 'localEnvironment': env_summary,
               'keyPropertiesAvailable': (MOBILE / 'android/key.properties').is_file(),
               'version': '1.0.0+1', 'debugApplicationId': 'com.example.mobile',
               'releaseApplicationId': 'Owner-approved BACATEPAT_APPLICATION_ID required',
               'debugApk': str(apk_path.relative_to(ROOT)), 'debugApkSha256': sha(apk_path.read_bytes()),
               'releaseApkCreated': False}
    assert not differences, differences
    (OUT / 'configuration-audit.json').write_text(json.dumps(summary, indent=2), encoding='utf-8')
    print(json.dumps(summary, indent=2))


if __name__ == '__main__':
    main()
