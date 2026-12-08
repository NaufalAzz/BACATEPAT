import {escape as esc,link,aspect} from './ui.js';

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
export function progressRecords(response){
  return progressAspects.flatMap(code=>(Array.isArray(response?.aspek?.[code])?response.aspek[code]:[])
    .flatMap(row=>{
      const score=progressScore(row?.skor),date=parseDate(row?.tanggal);
      return score===null||!date?[]:[{aspect:code,score,date,id:Number(row.id)||0}];
    })).sort((a,b)=>a.date-b.date||a.id-b.id);
}
export function progressPositions(records){
  if(!records.length)return [];
  const duration=records.at(-1).date-records[0].date;
  return records.map(row=>({...row,x:duration?4+92*(row.date-records[0].date)/duration:50,y:100-row.score}));
}
export function progressPlot(records,code){
  if(!records.length)return `<div class="sp-chart-empty"><span class="sp-empty-mark" aria-hidden="true">${code==='huruf'?'Aa':code==='suku_kata'?'ba':code==='kata'?'buku':'abc'}</span><h3>Belum ada hasil ${esc(aspect[code])}</h3><p>Hasil belajar yang sudah dinilai akan muncul di sini.</p></div>`;
  const points=progressPositions(records),first=records[0],last=records.at(-1),distinct=first.date.valueOf()!==last.date.valueOf();
  const sameDay=first.date.toDateString()===last.date.toDateString();
  const axisDate=date=>sameDay&&distinct?new Intl.DateTimeFormat('id-ID',{hour:'2-digit',minute:'2-digit',...(last.date-first.date<60000?{second:'2-digit'}:{})}).format(date):first.date.getFullYear()!==last.date.getFullYear()?dates.format(date):shortDates.format(date);
  const caption=`${aspect[code]}: ${records.length} hasil, dari ${first.score}% pada ${dates.format(first.date)} sampai ${last.score}% pada ${dates.format(last.date)}.`;
  return `<div class="sp-chart" role="img" aria-label="${esc(caption)}"><div class="sp-y-labels" aria-hidden="true"><span>100%</span><span>50%</span><span>0%</span></div><div class="sp-plot"><i class="sp-guide top"></i><i class="sp-guide middle"></i><i class="sp-guide bottom"></i><svg aria-hidden="true"><svg viewBox="0 0 100 100" preserveAspectRatio="none">${distinct?`<polyline points="${points.map(p=>`${p.x},${p.y}`).join(' ')}"/>`:''}</svg>${points.map(p=>`<circle class="sp-point" cx="${p.x}%" cy="${p.y}%" r="4" data-score="${p.score}"><title>${esc(dates.format(p.date))}: ${p.score}%</title></circle>`).join('')}</svg></div><div class="sp-date-labels" aria-hidden="true">${distinct?`<span>${axisDate(first.date)}</span><span>${axisDate(last.date)}</span>`:`<span class="single">${dates.format(first.date)}</span>`}</div></div><p class="sp-chart-note">${records.length===1?'Baru satu hasil tercatat. Garis muncul setelah ada hasil pada waktu berikutnya.':!distinct?'Hasil ini dicatat pada waktu yang sama; belum menunjukkan perubahan dari waktu ke waktu.':'Titik menunjukkan hasil yang tercatat. Jarak mendatar mengikuti waktu belajar.'}</p><details class="sp-values"><summary>Lihat ${records.length} hasil belajar</summary><table><caption class="sr-only">Hasil ${esc(aspect[code])} sesuai urutan waktu</caption><thead><tr><th scope="col">Tanggal</th><th scope="col">Nilai</th></tr></thead><tbody>${records.map(p=>`<tr><td>${dateTimes.format(p.date)}</td><td>${p.score}%</td></tr>`).join('')}</tbody></table></details>`;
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
function historyView(records,code){
  const rows=records.filter(p=>p.aspect===code),last=rows.at(-1);
  return `<div class="sp-section-heading"><div><p class="eyebrow">HASIL ${esc(aspect[code]).toUpperCase()}</p><h2>Jejak belajarku</h2></div><div class="sp-current"><strong>${last?`${Math.round(last.score)}<small>%</small>`:'—'}</strong><span>${last?'hasil terakhir':'belum ada nilai'}</span></div></div><p class="sp-legend"><i aria-hidden="true"></i>Nilai ${esc(aspect[code])} · skala 0–100%</p>${progressPlot(rows,code)}`;
}
export function studentProgressHTML(ctx,response){
  const records=progressRecords(response),selected=records.at(-1)?.aspect||'huruf';
  return `<div class="student-progress-page" data-selected-aspect="${selected}"><header class="sp-heading"><p class="eyebrow">JEJAK BELAJARMU</p><h1>Kemajuan membacaku</h1><p>Lihat hasil belajarmu, satu langkah setiap hari.</p></header><div class="sp-layout"><section class="panel sp-history" data-progress-aspect="${selected}" aria-label="Grafik hasil belajar"><div class="sp-aspect-tabs" role="group" aria-label="Pilih aspek membaca">${progressAspects.map(code=>`<button type="button" data-progress-select="${code}" aria-pressed="${code===selected}">${esc(aspect[code])}</button>`).join('')}</div><div class="sp-history-view" aria-live="polite">${historyView(records,selected)}</div></section><aside class="sp-side"><section class="panel sp-aspects"><p class="eyebrow">HASIL TERAKHIR</p><h2>Empat langkah membaca</h2>${progressAspects.map((code,index)=>{const last=records.filter(p=>p.aspect===code).at(-1);return `<div class="sp-aspect-result" data-progress-aspect="${code}"><span class="sp-aspect-number">${index+1}</span><div><span>${esc(aspect[code])}</span><div class="sp-score-track" aria-hidden="true"><svg viewBox="0 0 100 6" preserveAspectRatio="none"><rect width="${last?.score??0}" height="6" rx="3"/></svg></div><small>${last?esc(shortDates.format(last.date)):'Belum ada hasil'}</small></div><strong>${last?`${Math.round(last.score)}%`:'—'}</strong></div>`;}).join('')}<p class="sp-chart-note">Nilai 0% tetap hasil belajar. Tanda — berarti nilai belum tersedia.</p></section><nav class="sp-links" aria-label="Catatan belajar">${link('/siswa/riwayat','Lihat riwayat belajar →','text-btn')}${link('/siswa/evaluasi','Baca penilaian guru →','text-btn')}</nav></aside></div>${studyChart(ctx.data.practice)}</div>`;
}
export function bindStudentProgress(root,response){
  const records=progressRecords(response);
  root.querySelectorAll('[data-progress-select]').forEach(button=>button.addEventListener('click',()=>{
    const code=button.dataset.progressSelect;
    root.querySelectorAll('[data-progress-select]').forEach(item=>item.setAttribute('aria-pressed',String(item===button)));
    root.querySelector('.sp-history').dataset.progressAspect=code;
    root.querySelector('.sp-history-view').innerHTML=historyView(records,code);
  }));
}
