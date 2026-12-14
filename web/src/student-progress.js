import {escape as esc,link,aspect} from './ui.js';
import {journeyMark} from './material-library.js';

export const progressAspects=['huruf','suku_kata','kata','kalimat'];
const dates=new Intl.DateTimeFormat('id-ID',{day:'numeric',month:'short',year:'numeric'});
const shortDates=new Intl.DateTimeFormat('id-ID',{day:'numeric',month:'short'});
const dateTimes=new Intl.DateTimeFormat('id-ID',{day:'numeric',month:'short',year:'numeric',hour:'2-digit',minute:'2-digit'});
const parseDate=value=>{
  if(!value)return null;
  const date=new Date(String(value).replace(' ','T'));
  return Number.isFinite(date.valueOf())?date:null;
};
export function progressScore(value){
  if(!['number','string'].includes(typeof value)||String(value).trim()==='')return null;
  const score=Number(value);
  return Number.isFinite(score)&&score>=0&&score<=100?score:null;
}
export function journalScoreMarkup(value){
  const score=progressScore(value);
  return `<svg class="journal-score-track" viewBox="0 0 100 8" preserveAspectRatio="none" aria-hidden="true"><rect class="journal-score-track-base" width="100" height="8" rx="4"/><rect class="journal-score-track-fill" width="${score??0}" height="8" rx="4"/></svg><b>${score==null?'—':`${esc(score)}%`}</b>`;
}
export function progressRecords(response){
  return progressAspects.flatMap(code=>(Array.isArray(response?.aspek?.[code])?response.aspek[code]:[])
    .flatMap(row=>{
      const score=progressScore(row?.skor),date=parseDate(row?.tanggal);
      return score===null||!date?[]:[{aspect:code,score,date,id:Number(row.id)||0}];
    })).sort((a,b)=>a.date-b.date||a.id-b.id);
}
export function progressPositions(records){
  if(!records.length)return [];
  return records.map((row,index)=>({...row,x:records.length===1?50:4+92*index/(records.length-1),y:100-row.score}));
}
export function progressPeriod(records,period,now=new Date()){
  if(period==='all')return records;
  const days=period==='7'?7:30;
  const start=new Date(now);start.setHours(0,0,0,0);start.setDate(start.getDate()-days+1);
  return records.filter(row=>row.date>=start&&row.date<=now);
}
export function progressLabelIndices(count,width){
  if(count<=0)return [];
  if(count===1)return [0];
  const target=Math.max(2,Math.min(count,Math.floor(Math.max(0,width)/52)));
  return [...new Set(Array.from({length:target},(_,i)=>Math.round((count-1)*i/(target-1))))];
}
const fullDates=new Intl.DateTimeFormat('id-ID',{day:'numeric',month:'long',year:'numeric'});
const clockTimes=new Intl.DateTimeFormat('id-ID',{hour:'2-digit',minute:'2-digit',hourCycle:'h23'});
export const progressPointLabel=(number,point,includeAspect=false)=>`Percobaan ke-${number} · Nilai ${point.score}% · ${fullDates.format(point.date)}, ${clockTimes.format(point.date)}${includeAspect&&aspect[point.aspect]?` · ${aspect[point.aspect]}`:''}`;
function tickMarkup(points,offset,width){
  return progressLabelIndices(points.length,width).map(i=>`<text x="${points[i].x}%" y="17" text-anchor="${i===0?'start':i===points.length-1?'end':'middle'}">Ke-${offset+i+1}</text>`).join('');
}
export function progressPlot(records,code){
  if(!records.length)return `<div class="sp-chart-empty aspect-visual" data-aspect="${esc(code)}"><span class="sp-empty-mark" aria-hidden="true">${journeyMark(code)}</span><h3>Belum ada hasil ${esc(aspect[code])}</h3><p>Hasil yang sudah dinilai akan muncul di sini. Penilaian yang masih menunggu tidak dihitung sebagai 0%.</p>${link('/siswa/latihan','Mulai latihan','btn outline')}</div>`;
  const details=`<details class="sp-values"><summary>Lihat ${records.length} hasil belajar</summary><table><caption class="sr-only">Hasil ${esc(aspect[code])} sesuai urutan waktu</caption><thead><tr><th scope="col">Percobaan</th><th scope="col">Tanggal</th><th scope="col">Nilai</th></tr></thead><tbody>${records.map((p,i)=>`<tr><td>${i+1}</td><td>${dateTimes.format(p.date)}</td><td>${p.score}%</td></tr>`).join('')}</tbody></table></details>`;
  if(records.length===1){const point=records[0];return `<div class="sp-single"><svg viewBox="0 0 100 100" role="img" aria-label="Hasil ${esc(aspect[code])} ${point.score} persen"><circle class="sp-ring-track" cx="50" cy="50" r="42"/><circle class="sp-ring-fill" cx="50" cy="50" r="42" pathLength="100" stroke-dasharray="${point.score} 100"/></svg><div><strong>${point.score}%</strong><p>Hasil pertama · ${dates.format(point.date)}</p><small>${point.score>=80?'Bacaanmu sudah kuat. Terus berlatih!':'Satu langkah sudah tercatat. Ayo lanjut berlatih.'}</small></div></div>${details}`;}
  const visible=records.slice(-24),offset=records.length-visible.length,points=progressPositions(visible);
  const line=points.map(p=>`${p.x},${p.y}`).join(' '),area=`4,100 ${line} 96,100`;
  const caption=`${aspect[code]}: ${records.length} hasil. Terakhir ${records.at(-1).score}% pada ${dates.format(records.at(-1).date)}. Sumbu mendatar menunjukkan urutan latihan.`;
  return `<div class="sp-chart" role="group" aria-label="${esc(caption)}"><div class="sp-y-labels" aria-hidden="true"><span>100%</span><span>50%</span><span>0%</span></div><div class="sp-plot"><i class="sp-guide top"></i><i class="sp-guide middle"></i><i class="sp-guide bottom"></i><svg class="sp-lines" viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true"><polygon points="${area}"/><polyline points="${line}"/></svg><svg class="sp-markers" aria-label="Pilih titik hasil belajar">${points.map((p,i)=>`<circle class="sp-point" cx="${p.x}%" cy="${p.y}%" r="6" tabindex="0" role="button" aria-pressed="false" data-progress-point="${i}" aria-label="${esc(progressPointLabel(offset+i+1,p,true))}"></circle>`).join('')}</svg></div><svg class="sp-date-labels" height="24" aria-hidden="true">${tickMarkup(points,offset,320)}</svg></div><div class="sp-chart-axis"><strong>Urutan latihan</strong><span>Total: ${records.length} percobaan latihan</span>${offset?`<small>Ditampilkan ke-${offset+1}-${records.length}</small>`:''}</div><p class="sp-point-detail" aria-live="polite">Pilih titik untuk melihat nilai dan waktu pencatatan.</p>${details}`;
}
export function studyDays(practice,now=new Date()){
  const key=date=>`${date.getFullYear()}-${date.getMonth()}-${date.getDate()}`;
  const dayLabel=new Intl.DateTimeFormat('id-ID',{weekday:'short'});
  const days=Array.from({length:7},(_,index)=>{const date=new Date(now);date.setDate(date.getDate()-6+index);return {key:key(date),date,label:dayLabel.format(date),minutes:0,sessions:0};});
  for(const row of practice||[]){
    const start=parseDate(row.started_at),end=parseDate(row.finished_at);
    if(!start||!end||end<start||end>now)continue;
    const day=days.find(d=>d.key===key(end));
    if(day){day.minutes+=(end-start)/60000;day.sessions++;}
  }
  return days;
}
const minutesLabel=value=>value>0&&value<1?'<1':String(Math.round(value));
function studyChart(practice){
  const days=studyDays(practice),total=days.reduce((sum,d)=>sum+d.minutes,0),sessions=days.reduce((sum,d)=>sum+d.sessions,0),max=Math.max(1,...days.map(d=>d.minutes));
  return `<section class="panel sp-study"><div class="sp-section-heading"><div><p class="eyebrow">7 HARI TERAKHIR</p><h2>Waktu belajarku</h2></div><p class="sp-study-total">${sessions?esc(minutesLabel(total)):'—'}<small>${sessions?'menit sesi':'belum ada sesi'}</small></p></div>${sessions?`<div class="sp-week" role="img" aria-label="Durasi sesi tujuh hari terakhir, total ${esc(minutesLabel(total))} menit"><div class="sp-week-bars">${days.map(d=>`<div><span>${d.sessions?esc(minutesLabel(d.minutes)):'—'}</span><div class="sp-bar-track"><svg viewBox="0 0 32 100" preserveAspectRatio="none" aria-hidden="true"><rect y="${100-d.minutes/max*100}" width="32" height="${d.minutes/max*100}" rx="5"/></svg>${d.sessions&&d.minutes===0?'<b class="sp-zero-mark"></b>':''}</div><small>${esc(d.label)}</small></div>`).join('')}</div></div>`:`<p class="sp-study-empty">Belum ada sesi latihan selesai dalam tujuh hari terakhir.</p>`}<p class="sp-chart-note">Durasi dihitung dari mulai sampai selesai sesi, bukan waktu aktif. Tanda — berarti tidak ada sesi tercatat.</p></section>`;
}
function historyView(records,code,period='all'){
  const rows=progressPeriod(records.filter(p=>p.aspect===code),period),last=rows.at(-1);
  return `<div class="sp-section-heading"><div><p class="eyebrow">HASIL ${esc(aspect[code]).toUpperCase()}</p><h2>Jejak belajarku</h2></div><div class="sp-current"><strong>${last?`${Math.round(last.score)}<small>%</small>`:'?'}</strong><span>${last?'hasil terakhir':'belum ada nilai'}</span></div></div><div class="sp-periods" role="group" aria-label="Periode hasil belajar">${[['7','7 Hari'],['30','30 Hari'],['all','Semua Periode']].map(([key,label])=>`<button type="button" data-progress-period="${key}" aria-pressed="${key===period}">${label}</button>`).join('')}</div><p class="sp-legend"><i aria-hidden="true"></i>Nilai ${esc(aspect[code])} | skala 0-100%</p>${progressPlot(rows,code)}`;
}
export function studentProgressHTML(ctx,response){
  const records=progressRecords(response),selected=records.at(-1)?.aspect||'huruf';
  const pendingRecordings=(ctx.data.recordings||[]).filter(row=>row.status==='uploaded').length;
  return `<div class="student-progress-page" data-selected-aspect="${selected}"><header class="sp-heading"><p class="eyebrow">JEJAK BELAJARMU</p><h1>Kemajuan membacaku</h1><p>Lihat hasil belajarmu, satu langkah setiap hari.</p></header>${pendingRecordings?`<p class="sp-pending" role="status">${pendingRecordings} rekaman menunggu penilaian guru. Belum ada nilai untuk ditampilkan pada grafik.</p>`:``}<div class="sp-layout"><section class="panel sp-history" data-progress-aspect="${selected}" aria-label="Grafik hasil belajar"><div class="sp-aspect-tabs" role="group" aria-label="Pilih aspek membaca">${progressAspects.map(code=>`<button type="button" data-progress-select="${code}" aria-pressed="${code===selected}">${esc(aspect[code])}</button>`).join('')}</div><div class="sp-history-view" aria-live="polite">${historyView(records,selected)}</div></section><aside class="sp-side"><section class="panel sp-aspects"><p class="eyebrow">HASIL TERAKHIR</p><h2>Empat langkah membaca</h2>${progressAspects.map((code,index)=>{const last=records.filter(p=>p.aspect===code).at(-1);return `<div class="sp-aspect-result" data-progress-aspect="${code}"><span class="sp-aspect-number">${index+1}</span><div><span>${esc(aspect[code])}</span><div class="sp-score-track" aria-hidden="true"><svg viewBox="0 0 100 6" preserveAspectRatio="none"><rect width="${last?.score??0}" height="6" rx="3"/></svg></div><small>${last?esc(shortDates.format(last.date)):'Belum ada hasil'}</small></div><strong>${last?`${Math.round(last.score)}%`:'—'}</strong></div>`;}).join('')}<p class="sp-chart-note">Nilai 0% tetap hasil belajar. Tanda — berarti nilai belum tersedia.</p></section><nav class="sp-links" aria-label="Catatan belajar">${link('/siswa/riwayat','Lihat riwayat belajar →','text-btn')}${link('/siswa/evaluasi','Baca penilaian guru →','text-btn')}</nav></aside></div>${studyChart(ctx.data.practice)}</div>`;
}
export function bindStudentProgress(root,response){
  const records=progressRecords(response);
  let code=root.dataset.selectedAspect||'huruf',period='all';
  const selectPoint=index=>{
    const filtered=progressPeriod(records.filter(p=>p.aspect===code),period),rows=filtered.slice(-24),point=rows[index],node=root.querySelector('.sp-point-detail');
    if(!point||!node)return;
    root.querySelectorAll('[data-progress-point]').forEach((el,i)=>{el.classList.toggle('selected',i===index);el.setAttribute('aria-pressed',String(i===index));});
    node.textContent=progressPointLabel(filtered.length-rows.length+index+1,point,true);
  };
  const draw=()=>{
    root.querySelector('.sp-history').dataset.progressAspect=code;
    root.querySelector('.sp-history-view').innerHTML=historyView(records,code,period);
    root.querySelectorAll('[data-progress-select]').forEach(item=>item.setAttribute('aria-pressed',String(item.dataset.progressSelect===code)));
    updateLabels();
  };
  root.querySelectorAll('[data-progress-select]').forEach(button=>button.addEventListener('click',()=>{code=button.dataset.progressSelect;draw();}));
  const view=root.querySelector('.sp-history-view');
  const updateLabels=()=>{
    const labels=view.querySelector('svg.sp-date-labels');
    if(!labels)return;
    const filtered=progressPeriod(records.filter(p=>p.aspect===code),period);
    const rows=filtered.slice(-24);
    labels.innerHTML=tickMarkup(progressPositions(rows),filtered.length-rows.length,labels.clientWidth||320);
  };
  if(typeof ResizeObserver!=='undefined'){
    const observer=new ResizeObserver(updateLabels);
    observer.observe(view);
    const host=root.closest('#app');
    if(host){
      const detached=new MutationObserver(()=>{
        if(!root.isConnected){observer.disconnect();detached.disconnect();}
      });
      detached.observe(host,{childList:true});
    }
  }
  updateLabels();
  view.addEventListener('click',event=>{const periodButton=event.target.closest('[data-progress-period]');if(periodButton){period=periodButton.dataset.progressPeriod;draw();return;}const point=event.target.closest('[data-progress-point]');if(point)selectPoint(Number(point.dataset.progressPoint));});
  view.addEventListener('mouseover',event=>{const point=event.target.closest('[data-progress-point]');if(point)selectPoint(Number(point.dataset.progressPoint));});
  view.addEventListener('focusin',event=>{const point=event.target.closest('[data-progress-point]');if(point)selectPoint(Number(point.dataset.progressPoint));});
  view.addEventListener('keydown',event=>{const point=event.target.closest('[data-progress-point]');if(!point)return;if(event.key==='Enter'||event.key===' '){event.preventDefault();selectPoint(Number(point.dataset.progressPoint));}else if(event.key==='Escape'){root.querySelectorAll('[data-progress-point]').forEach(el=>{el.classList.remove('selected');el.setAttribute('aria-pressed','false');});root.querySelector('.sp-point-detail').textContent='Pilih titik untuk melihat nilai dan waktu pencatatan.';point.blur();}});
}
