try {
  document.documentElement.dataset.theme = localStorage.getItem('bacatepat.theme') === 'dark' ? 'dark' : 'light';
} catch {
  document.documentElement.dataset.theme = 'light';
}
