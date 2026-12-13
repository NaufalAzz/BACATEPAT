export function studentStimulus(q) {
  const text = String(q.stimulus || '');
  if (q.tipe === 'audio_comprehension' && text.trim()) return 'Dengarkan rekaman, lalu pilih jawaban yang sesuai.';
  if (/^\s*Bunyi yang terdengar\s*:\s*\/[\p{L}]+\/\s*\.?\s*$/iu.test(text)) return 'Dengarkan bunyinya, lalu pilih huruf yang sesuai.';
  return text;
}
