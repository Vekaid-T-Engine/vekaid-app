'use strict';
// The site displays genuine screenshots; it does not simulate logged-in application state.
const dialog = document.querySelector('#image-dialog');
if (dialog && typeof dialog.showModal === 'function') {
  const img = document.querySelector('#dialog-image');
  const error = document.querySelector('#dialog-error');
  const heading = document.querySelector('#dialog-title');
  const closer = dialog.querySelector('.close');
  let opener = null;
  let generation = 0;
  document.querySelectorAll('a.zoomable').forEach(link => link.addEventListener('click', event => {
    if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey || event.button > 0) return;
    if (dialog.open) return;
    event.preventDefault();
    opener = link;
    const token = ++generation;
    heading.textContent = link.dataset.caption || 'Aperçu de l’application';
    const target = new URL(link.href, location.href);
    // Link targets are fixed local assets; only accept the six expected names.
    const expected = new Set(['welcome.webp','home.webp','academy.webp','workspace.webp','briefing.webp','studio.webp']);
    if (target.origin !== location.origin || !expected.has(target.pathname.split('/').pop())) {
      location.href = link.href;
      return;
    }
    error.hidden = true;
    img.hidden = false;
    img.alt = heading.textContent;
    img.onload = () => { if (token === generation) error.hidden = true; };
    img.onerror = () => { if (token === generation) { img.hidden = true; error.hidden = false; } };
    img.src = target.href;
    dialog.showModal();
    closer.focus();
  }));
  closer.addEventListener('click', () => dialog.close());
  dialog.addEventListener('click', event => { if (event.target === dialog) dialog.close(); });
  dialog.addEventListener('close', () => {
    generation++;
    img.onload = null; img.onerror = null; img.removeAttribute('src');
    if (opener?.isConnected) opener.focus({preventScroll:true});
  });
}
const bar = document.querySelector('.progress');
if (bar) {
  // Set through a stylesheet-independent transform property; no external resources.
  let frame = 0;
  function paint() {
    frame = 0;
    const total = document.documentElement.scrollHeight - innerHeight;
    bar.style.transform = 'scaleX(' + (total > 0 ? Math.max(0, Math.min(1, scrollY / total)) : 0) + ')';
  }
  function queue() { if (!frame) frame = requestAnimationFrame(paint); }
  addEventListener('scroll', queue, {passive:true});
  addEventListener('resize', queue);
  queue();
}
