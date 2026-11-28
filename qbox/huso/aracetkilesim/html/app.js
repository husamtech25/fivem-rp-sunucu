// Endcore araç etkileşimi
const panel = document.getElementById('panel');
const noktalar = document.getElementById('noktalar');
const camlarEl = document.getElementById('camlar');
const camBolum = document.getElementById('cam-bolum');
const eylemler = document.getElementById('eylemler');

// Üstten çizimde her kapının yeri (sahne 210 x 300 px) ve kısa adı
const YER = {
    4: { x: 105, y: 38, ad: 'Kaput' },
    0: { x: 14, y: 116, ad: 'Sol ön' },
    1: { x: 196, y: 116, ad: 'Sağ ön' },
    2: { x: 14, y: 186, ad: 'Sol arka' },
    3: { x: 196, y: 186, ad: 'Sağ arka' },
    5: { x: 105, y: 266, ad: 'Bagaj' },
};

function post(ad, veri) {
    if (typeof GetParentResourceName !== 'function') { console.log('[post]', ad, veri); return; }
    fetch(`https://${GetParentResourceName()}/${ad}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(veri || {}),
    }).catch(() => {});
}

function dugme(ikon, yazi, durumYazi, acik, tikla) {
    const b = document.createElement('button');
    b.className = 'dugme' + (acik ? ' acik' : '');
    b.innerHTML = `<i class="${ikon}"></i><span></span>${durumYazi ? '<span class="durum"></span>' : ''}`;
    b.children[1].textContent = yazi;
    if (durumYazi) b.querySelector('.durum').textContent = durumYazi;
    b.onclick = tikla;
    return b;
}

function ciz(v) {
    document.getElementById('ad').textContent = v.ad || 'Araç';
    document.getElementById('plaka').textContent = v.plaka || '';
    document.getElementById('mod').textContent = v.ic ? 'Araç içi' : 'Araç etkileşimi';
    document.getElementById('kilit').classList.toggle('gizli', !(v.kilitli && !v.ic));
    document.getElementById('ipucu').textContent = v.ic ? 'Kapı ya da cama tıkla' : 'Kapıya, kaputa ya da bagaja tıkla';

    // Kapılar, kaput, bagaj
    noktalar.innerHTML = '';
    for (const k of v.kapilar || []) {
        const yer = YER[k.id];
        if (!yer) continue;
        const b = document.createElement('button');
        b.className = 'nokta' + (k.acik ? ' acik' : '');
        b.style.left = `${yer.x}px`;
        b.style.top = `${yer.y}px`;
        b.title = `${k.ad}: ${k.acik ? 'kapat' : 'aç'}`;
        b.innerHTML = `<i class="fa-solid ${k.acik ? 'fa-door-open' : 'fa-door-closed'}"></i><span></span>`;
        b.querySelector('span').textContent = yer.ad;
        b.onclick = () => post('kapi', { id: k.id });
        noktalar.appendChild(b);
    }

    // Camlar (sadece araç içinde)
    const camlar = v.camlar || [];
    camBolum.classList.toggle('gizli', !camlar.length);
    camlarEl.innerHTML = '';
    for (const c of camlar) {
        camlarEl.appendChild(dugme('fa-solid fa-up-down', c.ad.replace(' cam', ''), c.acik ? 'Açık' : 'Kapalı', c.acik, () => post('cam', { id: c.id })));
    }

    // Bagaj deposu (dışarıdan) / Torpido (ön koltuktan)
    eylemler.innerHTML = '';
    if (v.bagajDeposu) eylemler.appendChild(dugme('fa-solid fa-box-open', 'Bagaj deposunu aç', '', false, () => post('bagaj')));
    if (v.torpido) eylemler.appendChild(dugme('fa-solid fa-toolbox', 'Torpidoyu aç', '', false, () => post('torpido')));
}

document.getElementById('kapat').onclick = () => post('kapat');
document.getElementById('tum-camlar').onclick = () => post('cam', { id: 'hepsi' });
window.addEventListener('keydown', (olay) => {
    if (olay.key === 'Escape' && !panel.classList.contains('gizli')) post('kapat');
});

window.addEventListener('message', (olay) => {
    const d = olay.data || {};
    if (d.action !== 'arac') return;
    if (!d.ac) { panel.classList.add('gizli'); return; }
    ciz(d.veri || {});
    panel.classList.remove('gizli');
});

// Tarayıcıda deneme: ?deneme (dışarıdan) veya ?deneme&ic (araç içi)
if (location.search.includes('deneme')) {
    const ic = location.search.includes('ic');
    window.postMessage({ action: 'arac', ac: true, veri: {
        ic, ad: 'Sultan RS', plaka: '46ABC123', kilitli: !ic && location.search.includes('kilit'),
        kapilar: [0, 1, 2, 3, 4, 5].map((id) => ({ id, ad: '', acik: id === 1 || id === 5 })),
        camlar: ic ? [0, 1, 2, 3].map((id) => ({ id, ad: ['Sol ön cam', 'Sağ ön cam', 'Sol arka cam', 'Sağ arka cam'][id], acik: id === 0 })) : [],
        torpido: ic, bagajDeposu: !ic,
    } }, '*');
}

// [Huso] Sağ tık basılıyken kamera döner
window.addEventListener('mousedown', (olay) => { if (olay.button === 2) post('kamera', { ac: true }); });
window.addEventListener('mouseup', (olay) => { if (olay.button === 2) post('kamera', { ac: false }); });
window.addEventListener('contextmenu', (olay) => olay.preventDefault());
window.addEventListener('blur', () => post('kamera', { ac: false }));
