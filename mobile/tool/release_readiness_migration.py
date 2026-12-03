"""Backup/rollback rehearsal on a disposable clone; never connects to port 3306."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import argparse

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'mobile/review/release-readiness'
PRIVATE = ROOT / 'mobile/.dart_tool/release-readiness'
BIN = Path('C:/laragon/bin/mysql/mysql-8.4.3-winx64/bin')
SOURCE = 'bacatepat_qa_20261203'
CLONE = 'bacatepat_qa_readiness_20261203'
OPTIONS = ['--host=127.0.0.1', '--port=3308', '--user=root', '--protocol=tcp']
ENV = dict(os.environ, APP_ENV='testing', APP_DEBUG='false', DB_HOST='127.0.0.1',
           DB_PORT='3308', DB_DATABASE=CLONE, DB_USERNAME='root', DB_PASSWORD='',
           BACATEPAT_INTEGRATION_TEST='1')


def mysql(sql, db=None):
    return subprocess.run([str(BIN / 'mysql.exe'), *OPTIONS, *([db] if db else [])],
                          input=sql, capture_output=True, check=True).stdout


def backup(db, path):
    with path.open('wb') as target:
        subprocess.run([str(BIN / 'mysqldump.exe'), *OPTIONS, '--single-transaction',
                        '--no-tablespaces', '--skip-lock-tables', db], stdout=target, check=True)


def php(action):
    result = subprocess.run(['php', str(ROOT / 'mobile/tool/release_readiness_migration.php'), action],
                            env=ENV, cwd=ROOT / 'api', capture_output=True, check=True)
    return json.loads(result.stdout)


def main(resume=False):
    OUT.mkdir(parents=True, exist_ok=True)
    PRIVATE.mkdir(parents=True, exist_ok=True)
    exists = bool(mysql(f"SHOW DATABASES LIKE '{CLONE}';".encode()).strip())
    assert not exists or resume, 'Clone exists; refusing to overwrite without --resume-clone.'
    source_dump = PRIVATE / 'qa-before.sql'
    backup(SOURCE, source_dump)
    if not exists:
        mysql(f'CREATE DATABASE `{CLONE}` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;'.encode())
    mysql(source_dump.read_bytes(), CLONE)
    flags = php('prepare')
    prepared = php('fingerprint')
    prepared_dump = PRIVATE / 'qa-support-before-rollback.sql'
    backup(CLONE, prepared_dump)
    result = php('cycle')
    assert all(result[k] for k in ('rollbackPreservesExistingData', 'reapplyPreservesExistingData', 'defaultFalseForExistingRows'))
    mysql(prepared_dump.read_bytes(), CLONE)
    assert php('fingerprint') == prepared
    restored = mysql(f'SELECT id FROM students WHERE teacher_support_required=1 ORDER BY id;'.encode(), CLONE)
    assert sorted(int(x) for x in restored.decode().splitlines()[1:]) == sorted(flags['supportTrue'])
    after_source = PRIVATE / 'qa-after.sql'
    backup(SOURCE, after_source)
    # Dump timestamps differ, so compare all SQL content except that footer.
    canonical = lambda p: b'\n'.join(x for x in p.read_bytes().splitlines() if not x.startswith(b'-- Dump completed on'))
    assert canonical(source_dump) == canonical(after_source), 'Source QA database changed.'
    result.update(backupRestoresAllExistingData=True, backupRestoresNewFlagValues=True,
                  sourceQaUnchanged=True, userDatabaseAccessed=False, clone=CLONE,
                  privateBackup=str(prepared_dump.relative_to(ROOT)),
                  backupSha256=hashlib.sha256(prepared_dump.read_bytes()).hexdigest(),
                  checks={'PASS': 7, 'FAIL': 0})
    (OUT / 'migration-results.json').write_text(json.dumps(result, indent=2), encoding='utf-8')
    print(json.dumps(result, indent=2))


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--resume-clone', action='store_true', help='Restore only the fixed readiness clone from a fresh QA backup.')
    main(parser.parse_args().resume_clone)
