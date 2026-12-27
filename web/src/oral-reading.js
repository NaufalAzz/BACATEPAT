export function demoOralSimulationModel(data, materialId) {
  const materials = Array.isArray(data?.materials) ? data.materials : [];
  const questions = Array.isArray(data?.questions) ? data.questions : [];
  const material = materials.find(item => Number(item.id) === Number(materialId)) || null;
  if (!material || material.status !== 'active') return {material: null, questions: []};
  const readings = questions.filter(question =>
    Number(question.material_id) === Number(materialId) &&
    question.question_type === 'oral_reading' &&
    question.review_status === 'approved' &&
    ['practice', 'both'].includes(question.usage_scope) &&
    String(question.target_text || '').trim(),
  );
  return {material, questions: readings};
}

export function bindDemoRecordButton(button, {state, start, stop, rerecord}) {
  if (!button) return;
  button.onclick = () => {
    const current = state();
    if (current === 'recording') return stop();
    if (current === 'ready') return rerecord();
    if (current === 'idle' || current === 'error') return start();
  };
}

export function demoRecordButtonLabel(state) {
  return ({
    idle: 'Mulai Rekaman',
    loading: 'Menyiapkan mikrofon',
    recording: 'Hentikan Rekaman',
    ready: 'Rekam Ulang',
    error: 'Coba Rekam Lagi',
  })[state] || 'Mulai Rekaman';
}
