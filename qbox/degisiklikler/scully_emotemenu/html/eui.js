// [Huso] Endcore emote arayüzü
const panel = document.getElementById('panel');
const sekmelerEl = document.getElementById('sekmeler');
const izgara = document.getElementById('izgara');
const araEl = document.getElementById('ara');
const bolumAd = document.getElementById('bolum-ad');
const bolumSayi = document.getElementById('bolum-sayi');

let kategoriler = [];
let seciliKat = 'fav';
let favoriler = new Set();
try { favoriler = new Set(JSON.parse(localStorage.getItem('endEmoteFav') || '[]')); } catch (_) {}
let onizleZaman = null;
let onizlenen = null;

function post(ad, veri) {
    if (typeof GetParentResourceName !== 'function') { console.log('[post]', ad, veri); return; }
    fetch(`https://${GetParentResourceName()}/${ad}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(veri || {}),
    }).catch(() => {});
}

const anahtar = (kat, i) => `${kat}:${i}`;
const kaydetFav = () => { try { localStorage.setItem('endEmoteFav', JSON.stringify([...favoriler])); } catch (_) {} };

function favoriListesi() {
    const liste = [];
    for (const k of kategoriler) for (const e of k.liste) if (favoriler.has(anahtar(k.id, e.i))) liste.push({ ...e, kat: k.id });
    return liste;
}

function sekmeleriCiz() {
    sekmelerEl.innerHTML = '';
    const ekle = (id, ad, ikon, sayi) => {
        const b = document.createElement('button');
        b.className = id === seciliKat && !araEl.value ? 'secili' : '';
        b.innerHTML = `<i class="${ikon || 'fa-solid fa-circle'}"></i><span class="ad"></span><span class="sayi">${sayi}</span>`;
        b.querySelector('.ad').textContent = ad;
        b.onclick = () => { seciliKat = id; araEl.value = ''; ciz(); };
        sekmelerEl.appendChild(b);
    };
    ekle('fav', 'Favoriler', 'fa-solid fa-star', favoriler.size);
    const ayrac = document.createElement('div');
    ayrac.className = 'ayrac';
    sekmelerEl.appendChild(ayrac);
    for (const k of kategoriler) ekle(k.id, k.ad, k.ikon, k.liste.length);
}

function kartlariCiz() {
    const aranan = araEl.value.trim().toLocaleLowerCase('tr');
    let liste;
    if (aranan) {
        liste = [];
        for (const k of kategoriler) for (const e of k.liste)
            if (e.ad.toLocaleLowerCase('tr').includes(aranan) || e.komut.toLocaleLowerCase('tr').includes(aranan)) liste.push({ ...e, kat: k.id });
        bolumAd.textContent = `"${araEl.value.trim()}" için sonuçlar`;
    } else if (seciliKat === 'fav') {
        liste = favoriListesi();
        bolumAd.textContent = 'Favoriler';
    } else {
        const k = kategoriler.find((x) => x.id === seciliKat) || kategoriler[0];
        liste = k ? k.liste.map((e) => ({ ...e, kat: k.id })) : [];
        bolumAd.textContent = k ? k.ad : '';
    }
    bolumSayi.textContent = `${liste.length} adet`;

    izgara.innerHTML = '';
    if (!liste.length) {
        izgara.innerHTML = seciliKat === 'fav' && !aranan
            ? '<div class="bos"><i class="fa-regular fa-star"></i>Henüz favorin yok.<br>Bir emote kartındaki yıldıza tıkla.</div>'
            : '<div class="bos"><i class="fa-solid fa-magnifying-glass"></i>Sonuç bulunamadı.</div>';
        izgara.scrollTop = 0;
        return;
    }
    const parca = document.createDocumentFragment();
    for (const e of liste) {
        const kart = document.createElement('div');
        kart.className = 'kart';
        const fav = favoriler.has(anahtar(e.kat, e.i));
        const isaretler = [
            e.dongu ? '<i class="fa-solid fa-repeat" title="Sürekli"></i>' : '',
            e.esya ? '<i class="fa-solid fa-box" title="Eşyalı"></i>' : '',
            e.grup ? '<i class="fa-solid fa-user-group" title="Grup"></i>' : '',
        ].join('');
        kart.innerHTML = `<div class="ad"></div><div class="komut"></div><span class="isaretler">${isaretler}</span>
            <button class="yildiz ${fav ? 'dolu' : ''}" title="Favori"><i class="fa-${fav ? 'solid' : 'regular'} fa-star"></i></button>`;
        kart.querySelector('.ad').textContent = e.ad;
        kart.querySelector('.komut').textContent = e.komut;

        kart.querySelector('.yildiz').onclick = (olay) => {
            olay.stopPropagation();
            const a = anahtar(e.kat, e.i);
            favoriler.has(a) ? favoriler.delete(a) : favoriler.add(a);
            kaydetFav();
            ciz(true);
        };
        kart.onclick = () => post('oynat', { kat: e.kat, i: e.i });
        if (e.onizleme) {
            kart.onmouseenter = () => {
                clearTimeout(onizleZaman);
                onizleZaman = setTimeout(() => {
                    document.querySelectorAll('.kart.onizleniyor').forEach((x) => x.classList.remove('onizleniyor'));
                    kart.classList.add('onizleniyor');
                    onizlenen = anahtar(e.kat, e.i);
                    post('onizle', { kat: e.kat, i: e.i });
                }, 220);
            };
        }
        kart.onmouseleave = () => clearTimeout(onizleZaman);
        parca.appendChild(kart);
    }
    izgara.appendChild(parca);
}

function ciz(kaydirmaKalsin) {
    const kaydirma = izgara.scrollTop;
    sekmeleriCiz();
    kartlariCiz();
    izgara.scrollTop = kaydirmaKalsin ? kaydirma : 0;
}

function onizlemeyiBitir() {
    clearTimeout(onizleZaman);
    if (onizlenen) post('onizleBitir');
    onizlenen = null;
    document.querySelectorAll('.kart.onizleniyor').forEach((x) => x.classList.remove('onizleniyor'));
}

izgara.addEventListener('mouseleave', onizlemeyiBitir);
araEl.addEventListener('input', () => { onizlemeyiBitir(); ciz(); });
document.getElementById('kapat').onclick = () => post('kapat');
document.querySelectorAll('[data-iptal]').forEach((b) => { b.onclick = () => post('iptal', { tur: b.dataset.iptal }); });

window.addEventListener('keydown', (olay) => {
    if (olay.key === 'Escape') post('kapat');
});

window.addEventListener('message', (olay) => {
    const d = olay.data || {};
    if (d.action !== 'endEmote') return;
    if (d.ac) {
        kategoriler = d.kategoriler || [];
        if (seciliKat !== 'fav' && !kategoriler.some((k) => k.id === seciliKat)) seciliKat = 'fav';
        if (seciliKat === 'fav' && favoriler.size === 0 && kategoriler[0]) seciliKat = kategoriler[0].id;
        araEl.value = '';
        ciz();
        panel.classList.remove('gizli');
        setTimeout(() => araEl.focus(), 50);
    } else {
        onizlenen = null;
        panel.classList.add('gizli');
    }
});

// Tarayıcıda deneme: ?deneme ile örnek veri
if (location.search.includes('deneme')) {
    const ornek = (ad, n, kat) => Array.from({ length: n }, (_, j) => ({ i: j + 1, ad: `${ad} ${j + 1}`, komut: `/e ${ad.toLowerCase()}${j + 1}`, dongu: j % 2 === 0, esya: j % 3 === 0, grup: j % 4 === 0, onizleme: kat }));
    window.postMessage({ action: 'endEmote', ac: true, kategoriler: [
        { id: 'e1', ad: 'Danslar', ikon: 'fa-solid fa-person-running', liste: ornek('Dance', 40, true) },
        { id: 'e2', ad: 'Genel', ikon: 'fa-solid fa-person-walking', liste: ornek('Sit', 60, true) },
        { id: 'e3', ad: 'Eşyalı', ikon: 'fa-solid fa-person-hiking', liste: ornek('Phone', 30, true) },
        { id: 'senaryo', ad: 'Senaryolar', ikon: 'fa-solid fa-person-walking-with-cane', liste: ornek('ATM', 12, false) },
        { id: 'yuruyus', ad: 'Yürüyüş stilleri', ikon: 'fa-solid fa-person-walking', liste: ornek('Alien', 20, false) },
        { id: 'ifade', ad: 'Yüz ifadeleri', ikon: 'fa-solid fa-face-smile', liste: ornek('Angry', 15, false) },
    ] }, '*');
}

// [Huso] Sağ tık basılıyken kamera döner
window.addEventListener('mousedown', (olay) => { if (olay.button === 2) post('kamera', { ac: true }); });
window.addEventListener('mouseup', (olay) => { if (olay.button === 2) post('kamera', { ac: false }); });
window.addEventListener('contextmenu', (olay) => olay.preventDefault());
window.addEventListener('blur', () => post('kamera', { ac: false }));
