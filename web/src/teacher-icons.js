const paths={
  'guru-nav-home':'<rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/>',
  'guru-nav-classes':'<path d="M3 21V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2v16H3Z"/><path d="M8 21v-6h8v6M8 8h2m4 0h2M8 11h2m4 0h2"/>',
  'guru-nav-students':'<circle cx="9" cy="8" r="3"/><path d="M3 20v-2a6 6 0 0 1 12 0v2H3ZM17 5a3 3 0 0 1 0 6m1 3a5 5 0 0 1 3 5v1h-3"/>',
  'guru-nav-book':'<path d="M12 6c-2-2-5-3-9-2v15c4-1 7 0 9 2 2-2 5-3 9-2V4c-4-1-7 0-9 2ZM12 6v15"/>',
  'menu-questions':'<rect x="4" y="3" width="16" height="18" rx="2"/><path d="M8 8h8M8 12h8M8 16h5"/>',
  'menu-studio':'<path d="M3 6c3-1 6-.8 9 1.5C15 5.2 18 5 21 6v13c-3-1-6-.8-9 1.5C9 18.2 6 18 3 19V6Z"/><path d="M12 7.5v13M6 10h3m6 0h2M6 13h3m6 0h2"/>',
  'menu-tasks':'<path d="M8 4h8m-8-1v3m8-3v3M5 5h14a2 2 0 0 1 2 2v13H3V7a2 2 0 0 1 2-2Z"/><path d="m8 13 2 2 5-5"/>',
  'menu-diagnostic':'<path d="M3 20h18M6 17V9m6 8V4m6 13v-5"/><circle cx="6" cy="6" r="1"/><circle cx="18" cy="9" r="1"/>',
  'menu-recording':'<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M6 11a6 6 0 0 0 12 0M12 17v4m-4 0h8"/>',
  'menu-essay':'<path d="M4 20h16M7 16l10-10 2 2-10 10-3 1 1-3ZM16 7l2 2"/>',
  'menu-progress':'<path d="M3 20h18M5 16l5-5 4 3 5-7"/><path d="M16 7h3v3"/>',
  'menu-report':'<path d="M7 3h8l4 4v14H5V3h2Z"/><path d="M15 3v5h4M8 12h8M8 16h8"/>',
  'menu-support':'<circle cx="12" cy="7" r="3"/><path d="M5 21v-2a7 7 0 0 1 14 0v2M3 12l2 2m16-2-2 2"/>',
  'menu-profile':'<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>',
};

export function teacherIcon(name){
  return `<svg class="icon teacher-nav-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${paths[name]||paths['menu-questions']}</svg>`;
}
