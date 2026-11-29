(() => {
  const dialog = document.querySelector('.album-dialog');
  if (!dialog?.showModal) return;

  const universe = dialog.closest('.universe');
  const links = [...universe.querySelectorAll('.universe-image a')];
  const image = dialog.querySelector('img');
  const caption = dialog.querySelector('figcaption');
  const status = dialog.querySelector('.album-status');
  let opener;
  let current = 0;

  function show(index) {
    current = (index + links.length) % links.length;
    const photo = links[current];
    caption.textContent = photo.closest('figure').querySelector('figcaption').textContent;
    status.textContent = `Photo ${current + 1} sur ${links.length}`;
    image.alt = photo.querySelector('img').alt;
    image.hidden = true;
    image.src = photo.href;
    if (image.complete && image.naturalWidth) image.hidden = false;
  }

  image.addEventListener('load', () => { image.hidden = false; });
  image.addEventListener('error', () => { status.textContent = 'Photographie indisponible.'; });

  universe.addEventListener('click', (event) => {
    const link = event.target.closest('.universe-image a');
    if (!link || event.defaultPrevented || event.button !== 0 ||
        event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    opener = link;
    show(links.indexOf(link));
    dialog.showModal();
  });

  for (const button of dialog.querySelectorAll('[data-album-step]')) {
    button.addEventListener('click', () => show(current + Number(button.dataset.albumStep)));
  }
  dialog.querySelector('[data-album-close]').addEventListener('click', () => dialog.close());
  dialog.addEventListener('keydown', (event) => {
    if (event.key !== 'ArrowLeft' && event.key !== 'ArrowRight') return;
    event.preventDefault();
    show(current + (event.key === 'ArrowLeft' ? -1 : 1));
  });
  dialog.addEventListener('close', () => opener?.focus({preventScroll: true}));
})();
