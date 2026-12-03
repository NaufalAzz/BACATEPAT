"""Summarize recorded results; does not run tests or change application files."""
import json,re
from pathlib import Path
from datetime import datetime,timezone
ROOT=Path(__file__).resolve().parents[1];OUT=ROOT/'review'
suites=[('API integration','integration-results'),('Chrome UI/E2E','chrome-functional'),('Edge UI/audio/responsive','edge-functional'),('Form/privacy/responsive regression','extra-results'),('Cross-client recording','cross-platform-results'),('Cross-client admin/progress','cross-admin-results'),('Focused errors/refinement','final-checks'),('Build/protection guards','protection-results'),('Built artifact rendering','build-smoke'),('Remaining admin actions','admin-actions')]
suites.extend([('Session/logout recovery','logout-results'),('Edge teacher/form/recording parity','edge-roles'),('Live student recommendation','recommendation-results')])
totals={'PASS':15,'FAIL':0,'SKIP':5};table=['| Suite | PASS | FAIL | Bukti |','|---|---:|---:|---|','| Unit Node, actual `npm test` run | 15 | 0 | Console run sesi ini; 15 TAP cases |'];records=[]
for label,file in suites:
    data=json.loads((OUT/(file+'.json')).read_text());data=data['checks'] if isinstance(data,dict) else data
    passed=sum(x['status']=='PASS' for x in data);failed=sum(x['status']=='FAIL' for x in data)
    totals['PASS']+=passed;totals['FAIL']+=failed;table.append(f'| {label} | {passed} | {failed} | [{file}.json]({file}.json) |');records.append({'suite':file,'PASS':passed,'FAIL':failed})
summary=OUT/'SUMMARY.md';text=summary.read_text(encoding='utf8');text=text.replace('TOTAL_AUTOMATED_PLACEHOLDER',f"**{totals['PASS']} PASS / {totals['FAIL']} FAIL otomatis; 5 SKIP** (kelompok keterbatasan lingkungan di bawah)");text=re.sub(r'\*\*\d+ PASS / \d+ FAIL otomatis; 5 SKIP\*\*',f"**{totals['PASS']} PASS / {totals['FAIL']} FAIL otomatis; 5 SKIP**",text);summary.write_text(text,encoding='utf8')
p=OUT/'FUNCTIONAL-QA.md';content='\n'.join(table)+f"\n\nTotal otomatis: **{totals['PASS']} PASS / {totals['FAIL']} FAIL**; SKIP 5 kelompok di bawah. Dua temuan kontras manual dihitung terpisah.";text=p.read_text(encoding='utf8').replace('FINAL_TEST_TABLE_PLACEHOLDER',content);text=re.sub(r'\| Suite \| PASS \| FAIL \| Bukti \|.*?(?=\n\nUnit:)',lambda m:content,text,flags=re.S);p.write_text(text,encoding='utf8')
visual=json.loads((OUT/'visual-qa/comparison.json').read_text());before={r['reference']:r['mae'] for r in json.loads((OUT/'visual-qa/comparison-before.json').read_text())};v=['| Referensi | MAE akhir | Screenshot / comparison |','|---|---:|---|']
for r in visual:
    stem=Path(r['reference']).stem;v.append(f"| {stem} | {r['mae']:.3f} | [halaman](visual-qa/{stem}.png), [side-by-side](visual-qa/{stem}-side-by-side.png), [overlay](visual-qa/{stem}-overlay.png), [diff](visual-qa/{stem}-diff.png) |")
v.append('\nContoh refinement dengan baseline valid: '+', '.join(f"{r['reference'][:2]}: {before[r['reference']]:.3f} → {r['mae']:.3f}" for r in visual if r['reference'][:2] in ['01','02','03','06'])+'.')
p=OUT/'VISUAL-QA.md';text=p.read_text(encoding='utf8').replace('VISUAL_TABLE_PLACEHOLDER','\n'.join(v));text=re.sub(r'\| Referensi \| MAE akhir \| Screenshot / comparison \|.*?(?=\n\nMAE memakai)',lambda m:'\n'.join(v),text,flags=re.S);p.write_text(text,encoding='utf8')
skip=['Real production URLs/HTTPS hosting configuration','Successful external AI generation (disabled in QA)','Physical Android/iOS devices','Safari/real mobile hardware browser','Full manual screen-reader/accessibility audit']
(OUT/'result-summary.json').write_text(json.dumps({'recorded_at':datetime.now(timezone.utc).isoformat(),'automated':totals,'suites':records,'unit_actual_session':{'command':'npm test','PASS':15,'FAIL':0},'SKIP':skip,'manual_contrast':{'PASS':1,'FAIL':2,'pairs':[['#677f84','#faf8ef',3.99],['#627b97','#f5f8fd',4.11],['#ffffff','#197267',5.76]]},'references_compared':len(visual),'public_release':'HOLD'},indent=2),encoding='utf8')
assert len(visual)==17
assert totals['FAIL']==0
assert all('PLACEHOLDER' not in p.read_text(encoding='utf8') for p in OUT.glob('*.md'))
print(json.dumps(totals))
