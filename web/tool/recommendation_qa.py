"""Teacher recommendation must be visible in the actual student home."""
import os,json
from browser_qa import Browser,ROOT
os.environ['WEB_QA_PORT']='9393';b=Browser();f=json.loads((ROOT/'review/fixture.json').read_text());checks=[]
try:
    b.login('siswa',f['username'],f['password']);found=b.js(f'document.querySelector(".recommended").textContent.includes({json.dumps("QA Buku "+f["username"].split(".")[-1])})');checks.append({'name':'Actual teacher recommendation appears on student home','status':'PASS' if found else 'FAIL'});assert found
    checks.append({'name':'Recommendation UI has no unhandled exception','status':'PASS' if not b.errors else 'FAIL'});assert not b.errors
finally:b.close();(ROOT/'review/recommendation-results.json').write_text(json.dumps(checks,indent=2))
