// enddrone ekrani: Lua'dan gelen 'ac' / 'guncelle' / 'kapat' mesajlarini cizer (geri cagri yok).
const $ = (id) => document.getElementById(id);
const MOD_AD = { normal: 'NORMAL', gece: 'GECE', termal: 'TERMAL' };

function ac(v) {
    $('etiket').textContent = v.etiket || 'Drone';
    $('ipucu-isik').style.display = v.isikVar ? '' : 'none';
    $('isik-kutu').style.display = v.isikVar ? '' : 'none';
    $('mod').textContent = MOD_AD.normal;
    $('parazit').classList.remove('gorunur');
    $('ekran').classList.add('acik');
}

function guncelle(v) {
    const pil = Math.max(0, Math.min(100, Number(v.pil) || 0));
    $('pil').textContent = '%' + Math.round(pil);
    $('pil-dolu').style.width = pil + '%';
    $('pil-kutu').classList.toggle('uyari', pil <= 20);

    $('yukseklik').textContent = Math.round(v.yukseklik || 0) + ' m';
    $('mesafe').textContent = Math.round(v.mesafe || 0) + ' / ' + Math.round(v.menzil || 0) + ' m';
    $('hiz').textContent = Math.round((v.hiz || 0) * 3.6) + ' km/sa';
    $('zoom').textContent = (Number(v.zoom) || 1).toFixed(1) + 'x';
    $('mod').textContent = MOD_AD[v.mod] || MOD_AD.normal;
    $('isik').textContent = v.isik ? 'AÇIK' : 'KAPALI';
    $('isik').classList.toggle('acik', !!v.isik);

    const sinyal = Math.max(0, Math.min(1, Number(v.sinyal) || 0));
    const dolu = Math.ceil(sinyal * 5 - 1e-9);
    document.querySelectorAll('#sinyal .cubuk').forEach((c, i) => c.classList.toggle('dolu', i < dolu));
    $('sinyal').classList.toggle('zayif', sinyal < 0.3);
    $('parazit').classList.toggle('gorunur', sinyal < 0.6);
}

window.addEventListener('message', (e) => {
    const v = e.data || {};
    if (v.action === 'ac') ac(v);
    else if (v.action === 'guncelle') guncelle(v);
    else if (v.action === 'kapat') $('ekran').classList.remove('acik');
});
