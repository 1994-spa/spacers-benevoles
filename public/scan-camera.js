/* ============================================================
   scan-camera.js — Spacers Bénévoles
   Lecture des QR d'accréditation, partagée par scan.html et pilote.html.
   - Caméra : QR seulement, zone de lecture large, détecteur natif du
     téléphone quand il existe, zoom x2 si possible (les iPhone récents
     ne font pas la mise au point de près : on vise à 20-30 cm).
   - Secours : photo du QR prise avec l'appareil photo du téléphone.
   ============================================================ */
(function (global) {
  'use strict'
  var LIB = 'https://unpkg.com/html5-qrcode@2.3.8/html5-qrcode.min.js'
  var LIB2 = 'https://cdn.jsdelivr.net/npm/html5-qrcode@2.3.8/html5-qrcode.min.js'

  function loadOne(src) {
    return new Promise(function (resolve, reject) {
      if (global.Html5Qrcode) return resolve()
      var s = document.createElement('script'); s.src = src
      s.onload = function () { resolve() }
      s.onerror = function () { s.remove(); reject(new Error('Chargement impossible : ' + src)) }
      document.head.appendChild(s)
    })
  }
  function load() {
    if (global.Html5Qrcode) return Promise.resolve()
    return loadOne(LIB).catch(function () { return loadOne(LIB2) })
  }

  function options() {
    var F = global.Html5QrcodeSupportedFormats
    return {
      verbose: false,
      formatsToSupport: F ? [F.QR_CODE] : undefined,
      experimentalFeatures: { useBarCodeDetectorIfSupported: true }
    }
  }

  function config() {
    return {
      fps: 15,
      // Zone de lecture = 80 % du plus petit côté de l'image
      qrbox: function (w, h) { var m = Math.max(160, Math.floor(Math.min(w, h) * 0.8)); return { width: m, height: m } },
      disableFlip: false
    }
  }

  // Zoom x2 et mise au point continue quand le téléphone le permet
  async function reglerCamera(s) {
    try {
      var cap = s.getRunningTrackCapabilities ? s.getRunningTrackCapabilities() : null
      if (!cap) return
      var adv = []
      if (cap.focusMode && cap.focusMode.indexOf && cap.focusMode.indexOf('continuous') >= 0) adv.push({ focusMode: 'continuous' })
      if (cap.zoom && cap.zoom.max >= 1.5) adv.push({ zoom: Math.min(2, cap.zoom.max) })
      if (adv.length) await s.applyVideoConstraints({ advanced: adv })
    } catch (e) { /* réglage facultatif */ }
  }

  // Démarre la caméra arrière dans l'élément elId ; onText(texte) à chaque QR lu
  async function start(elId, onText) {
    await load()
    var s = new global.Html5Qrcode(elId, options())
    await s.start({ facingMode: 'environment' }, config(), function (t) { onText(t) }, function () {})
    reglerCamera(s)
    return s
  }

  async function stop(s) {
    try { if (s) { await s.stop(); s.clear() } } catch (e) {}
  }

  // Secours : lit le QR d'une photo (fichier choisi / pris avec l'appareil)
  async function lirePhoto(file) {
    await load()
    var id = 'scan-photo-tmp'
    var el = document.getElementById(id)
    if (!el) { el = document.createElement('div'); el.id = id; el.style.display = 'none'; document.body.appendChild(el) }
    var s = new global.Html5Qrcode(id, options())
    try { return await s.scanFile(file, false) }
    finally { try { s.clear() } catch (e) {} }
  }

  // Bouton « photo du QR » : à insérer sous la caméra
  function boutonPhoto(onText, onErreur) {
    var wrap = document.createElement('div')
    wrap.style.cssText = 'display:flex;flex-direction:column;gap:6px;align-items:center;'
    wrap.innerHTML = '<div style="font-size:11px;color:rgba(255,255,255,0.6);text-align:center;line-height:1.4;">Tiens le QR à 20-30 cm, bien éclairé. Si rien ne se passe :</div>'
      + '<label style="display:inline-block;background:#F5C842;color:#042C53;border-radius:50px;padding:10px 16px;font-family:Sora,sans-serif;font-size:12px;font-weight:700;cursor:pointer;">'
      + '📸 Prendre le QR en photo<input type="file" accept="image/*" capture="environment" style="display:none;"></label>'
    var inp = wrap.querySelector('input')
    inp.onchange = async function () {
      var f = inp.files && inp.files[0]; inp.value = ''
      if (!f) return
      try { onText(await lirePhoto(f)) }
      catch (e) { if (onErreur) onErreur('Aucun QR trouvé sur la photo. Reprends-la plus près et bien nette.') }
    }
    return wrap
  }

  global.ScanCamera = { start: start, stop: stop, lirePhoto: lirePhoto, boutonPhoto: boutonPhoto }
})(window);
