try{document.documentElement.dataset.theme=localStorage.getItem('bacatepat.theme')==='dark'?'dark':'light';}catch{document.documentElement.dataset.theme='light';}
document.documentElement.dataset.role=location.hash.includes('/guru')?'teacher':'student';
