"""Run existing HTTP integration and negative auth checks on isolated QA API."""
import json
import os
from pathlib import Path
import runpy
import time
import urllib.request
from urllib.error import HTTPError

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'review/final-qa'
BASE = 'http://127.0.0.1:8008/api/v1/'
original = urllib.request.urlopen
requests = []


def observed(request, *args, **kwargs):
    start = time.monotonic()
    try:
        response = original(request, *args, **kwargs)
    except HTTPError as error:
        response = error
    url = request.full_url if hasattr(request, 'full_url') else request
    requests.append({'path': url.removeprefix(BASE),
                     'method': request.get_method() if hasattr(request, 'get_method') else 'GET',
                     'status': response.status, 'milliseconds': round((time.monotonic() - start) * 1000)})
    if isinstance(response, HTTPError):
        raise response
    return response


def call(method, path, expected, body=None, token=None):
    headers = {'Accept': 'application/json', 'Content-Type': 'application/json'}
    if token:
        headers['Authorization'] = 'Bearer ' + token
    request = urllib.request.Request(BASE + path, method=method, headers=headers,
                                     data=json.dumps(body).encode() if body is not None else None)
    try:
        response = observed(request, timeout=20)
    except HTTPError as error:
        response = error
    with response:
        data = json.load(response)
        assert response.status == expected, (path, response.status, expected, data.get('message'))
        return data


def main():
    urllib.request.urlopen = observed
    os.environ['BACATEPAT_TEST_URL'] = BASE.rstrip('/')
    os.environ['BACATEPAT_DEMO_PASSWORD'] = 'BacaTepatDemo26!'
    status = 'FAIL'
    checks = []
    try:
        runpy.run_path(str(ROOT.parent / 'api/tests/diagnostic_flow.py'), run_name='__main__')
        checks.append('Existing diagnostic/practice/recording/evaluation/persistence workflow')
        call('POST', 'auth/login', 422, {})
        call('POST', 'auth/login', 422, {'username': 'x', 'password': '1', 'device_name': 'qa'})
        call('POST', 'auth/login', 401, {'username': "' OR 1=1 --", 'password': 'invalid123', 'device_name': 'qa'})
        call('POST', 'auth/login', 403, {'username': 'demo.siswa.andi', 'password': 'BacaTepatDemo26!', 'device_name': 'qa', 'role': 'guru'})
        checks.append('Empty/short/injection/wrong-role credentials rejected')
        call('GET', 'auth/me', 401)
        call('GET', 'guru/siswa', 401, token='invalid-token')
        checks.append('Anonymous/invalid bearer rejected')
        status = 'PASS'
    finally:
        (OUT / 'api-http-results.json').write_text(json.dumps({'status': status, 'checks': checks,
            'requests': requests, 'database': 'bacatepat_qa_20261203', 'databasePort': 3308,
            'externalAIRequests': False}, indent=2), encoding='utf-8')
        print(json.dumps({'status': status, 'requests': len(requests), 'checks': checks}))


if __name__ == '__main__':
    main()
