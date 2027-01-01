'use strict';
/* iPad app version of the unlock and of saving. Replaces the website's license-key code when the app is built (see prepare.py). */
(function () {
  const $ = GR.$, E = GR.exp, L = GR.lic = { unlocked: false };
  const call = (who, msg) => window.webkit.messageHandlers[who].postMessage(msg);

  /* ---------- saving ---------- */
  const b64 = (blob) => new Promise((ok, no) => { const r = new FileReader(); r.onload = () => ok(String(r.result).split(',')[1] || ''); r.onerror = () => no(r.error); r.readAsDataURL(blob); });
  let busy = false;
  async function send(name, blob, how) {
    if (busy) { GR.toast('One moment\u2026'); return 'busy'; }
    busy = true;
    try {
      await call('files', { op: 'begin', name });
      for (let i = 0, N = 3 * 1048576; i < blob.size; i += N) await call('files', { op: 'chunk', data: await b64(blob.slice(i, i + N)) });
      return await call('files', { op: how });
    } finally { busy = false; }
  }
  E.toPhotos = (name, blob) => send(name, blob, 'photos');
  E.share = async function (name, blob) {
    try {
      const r = await send(name, blob, 'photos');
      if (r === 'saved') { GR.toast('Saved to Photos'); return true; }
      if (r === 'denied') GR.toast('To save here, allow Photos for GlowReel in Settings. You can also tap Share.', 5000);
    } catch (e) { GR.toast('Couldn\u2019t save to Photos. Try Share instead.', 3500); }
    return false;
  };
  E.save = async function (name, blob) {
    try { return (await send(name, blob, 'share')) === 'shared'; }
    catch (e) { GR.toast('Couldn\u2019t open the share sheet', 3500); return false; }
  };
  try { Object.defineProperty(navigator, 'canShare', { value: () => false, configurable: true }); } catch (e) { }   // backups go through E.save too

  /* ---------- unlock ---------- */
  L.set = function (on) {
    L.unlocked = !!on; document.body.classList.toggle('pro', L.unlocked); $('btnUnlock').hidden = L.unlocked;
    $('licDemo').hidden = L.unlocked; $('licPro').hidden = !L.unlocked; GR.emit('license', L.unlocked);
  };
  L.mark = function (ctx, w, h) {
    if (L.unlocked) return;
    const fs = Math.max(11, Math.min(w, h) * 0.034), pad = fs * 0.9, x = w / 2 - pad, y = h / 2 - pad;
    ctx.save(); ctx.font = '800 ' + fs + 'px system-ui, -apple-system, sans-serif'; ctx.textAlign = 'right'; ctx.textBaseline = 'alphabetic';
    ctx.shadowColor = 'rgba(0,0,0,.75)'; ctx.shadowBlur = fs * 0.35; ctx.fillStyle = 'rgba(255,255,255,.88)'; ctx.fillText('Made with GlowReel', x, y); ctx.restore();
  };
  const say = (t, c) => { $('licMsg').className = 'note' + (c ? ' ' + c : ''); $('licMsg').textContent = t || ''; };
  const close = () => $('licModal').classList.remove('on');
  async function refresh() {
    try { const s = await call('shop', 'status'); L.set(s.owned); $('licGo').textContent = s.price ? 'Unlock for ' + s.price : 'Unlock'; } catch (e) { L.set(false); }
  }
  L.open = function () { if (GR.ui && GR.ui.closePops) GR.ui.closePops(); say(''); $('licModal').classList.add('on'); refresh(); };
  async function act(op) {
    const b = [$('licGo'), $('licRestore')]; b.forEach(x => x.disabled = true); say('One moment\u2026');
    let r = 'failed'; try { r = await call('shop', op); } catch (e) { }
    b.forEach(x => x.disabled = false);
    if (r === 'owned') { L.set(true); say('Unlocked. Thank you!', 'ok'); setTimeout(close, 900); }
    else say({ pending: 'Waiting for approval. It unlocks by itself once approved.', cancelled: '', none: 'No earlier purchase was found for this Apple Account.', unavailable: 'The App Store isn\u2019t reachable right now. Try again in a moment.' }[r] ?? 'That didn\u2019t go through. Please try again.', r === 'cancelled' || r === 'pending' ? '' : 'bad');
  }
  $('btnUnlock').onclick = L.open; $('licClose').onclick = close;
  $('licGo').onclick = () => act('buy'); $('licRestore').onclick = () => act('restore');
  $('exUnlock').onclick = () => { E.closePreview(); L.open(); };
  L.set(false); refresh();

  /* ---------- gallery drawings that ship inside the app, for the first launch without internet ---------- */
  const K = 'glowreel.drops.v1';
  try { if (!localStorage.getItem(K)) fetch('drops.json').then(r => r.text()).then(t => { if (!localStorage.getItem(K)) localStorage.setItem(K, t); }).catch(() => { }); } catch (e) { }
})();
