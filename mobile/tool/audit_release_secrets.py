"""Bounded scan of tracked working-tree files. Reports locations, never secret values."""
import json
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'mobile/review/release-hardening'
RULES = {
    'private-key': re.compile(rb'-----BEGIN (?:RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----'),
    'openai-style-key': re.compile(rb'\bsk-(?:proj-|svcacct-)?[a-zA-Z0-9_-]{32,}'),
    'huggingface-token': re.compile(rb'\bhf_[a-zA-Z0-9]{30,}'),
    'aws-access-key-id': re.compile(rb'\b(?:AKIA|ASIA)[A-Z0-9]{16}\b'),
    'sanctum-token': re.compile(rb'\b[0-9]{1,12}\|[a-zA-Z0-9]{40}\b'),
}


def main():
    files = subprocess.run(['git', 'ls-files', '--cached', '--others', '--exclude-standard', '-z'], cwd=ROOT, check=True, capture_output=True).stdout.decode().split('\0')
    findings, skipped, scanned = [], [], 0
    for name in filter(None, files):
        path = ROOT / name
        if not path.is_file():
            continue
        if path.name in ('.env', 'key.properties') or (path.name.startswith('.env.') and not path.name.endswith('.example')) or path.suffix.lower() in ('.jks', '.keystore', '.p12', '.pfx'):
            findings.append({'path': name, 'rule': 'tracked-private-configuration', 'line': None})
        if path.suffix.lower() in ('.mp3', '.wav', '.png', '.jpg', '.jpeg', '.gif', '.webp', '.ttf', '.woff', '.woff2', '.zip', '.apk', '.pdf'):
            continue
        if path.stat().st_size > 8_000_000:
            skipped.append(name)
            continue
        try:
            data = path.read_bytes()
        except PermissionError:
            skipped.append(name)
            continue
        if b'\0' in data[:2048]:
            continue
        scanned += 1
        for rule, regex in RULES.items():
            for match in regex.finditer(data):
                findings.append({'path': name, 'rule': rule, 'line': data[:match.start()].count(b'\n')+1})
    commits = subprocess.run(['git', 'rev-list', '--all'], cwd=ROOT, check=True, capture_output=True).stdout.decode().splitlines()
    history = []
    pattern = r'sk-(proj-|svcacct-)?[a-zA-Z0-9_-]{32,}|hf_[a-zA-Z0-9]{30,}|(AKIA|ASIA)[A-Z0-9]{16}|[0-9]{1,12}[|][a-zA-Z0-9]{40}|-----BEGIN (RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----'
    for commit in commits:
        found = subprocess.run(['git', 'grep', '-I', '-l', '-E', pattern, commit, '--', '.'], cwd=ROOT, capture_output=True)
        if found.returncode not in (0, 1):
            raise RuntimeError('Historical scan failed; no completeness claim possible.')
        history.extend({'commit': commit, 'path': line.split(':', 1)[1]} for line in found.stdout.decode().splitlines())
        names = subprocess.run(['git', 'ls-tree', '-r', '--name-only', commit], cwd=ROOT, check=True, capture_output=True).stdout.decode().splitlines()
        for name in names:
            path = Path(name)
            if path.name in ('.env', 'key.properties') or path.suffix.lower() in ('.jks', '.keystore', '.p12', '.pfx'):
                history.append({'commit': commit, 'path': name, 'rule': 'historical-private-file'})
    result = {'scope': 'Tracked/untracked non-ignored working-tree text <=8MB plus git grep of all locally reachable commits; no remote-provider validity check',
              'filesScanned': scanned, 'findings': findings, 'skippedLargeFiles': skipped,
              'historyCommitsScanned': len(commits), 'historyFindings': history,
              'result': 'REVIEW' if findings or history else 'NO_MATCH_IN_SCOPE', 'secretValuesIncluded': False}
    (OUT / 'secret-scan.json').write_text(json.dumps(result, indent=2), encoding='utf-8')
    print(json.dumps({'scanned': scanned, 'findings': len(findings), 'skippedLarge': len(skipped), 'historyCommits': len(commits), 'historyCandidates': len(history)}))


if __name__ == '__main__':
    main()
