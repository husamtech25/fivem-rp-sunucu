// [Huso] Endcore admin arayüzü: Lua'daki ox_lib menülerini blok blok çizer
const panel = document.getElementById('panel');
const izgara = document.getElementById('izgara');
const baslikEl = document.getElementById('baslik');
const geriEl = document.getElementById('geri');
const aramaEl = document.getElementById('arama');
const araEl = document.getElementById('ara');

let menu = null;          // { id, baslik, anaMenu, secenekler, secili }
let degerler = {};        // seçenek sırası -> seçili değer (1'den başlar)
let sonFare = { x: -1, y: -1 };

function post(ad, veri) {
    if (typeof GetParentResourceName !== 'function') { console.log('[post]', ad, veri); return; }
    fetch(`https://${GetParentResourceName()}/${ad}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(veri || {}),
    }).catch(() => {});
}

// Font Awesome 5 sınıflarını (fas fa-x) olduğu gibi kullanır; boşsa varsayılan
const ikonSinif = (ikon) => (ikon && typeof ikon === 'string' ? (ikon.includes('fa-') ? ikon : `fa-solid fa-${ikon}`) : 'fa-solid fa-circle-dot');

function ciz() {
    if (!menu) return;
    const aranan = araEl.value.trim().toLocaleLowerCase('tr');
    izgara.className = menu.anaMenu ? 'ana' : '';
    izgara.innerHTML = '';
    const parca = document.createDocumentFragment();
    let sayi = 0;

    menu.secenekler.forEach((s, sira) => {
        const i = sira + 1;
        if (aranan && !`${s.ad || ''} ${s.aciklama || ''}`.toLocaleLowerCase('tr').includes(aranan)) return;
        sayi++;
        const kart = document.createElement('div');
        kart.dataset.i = i;
        kart.className = 'kart' + (s.kapali ? ' kapali' : '') + (i === menu.secili ? ' secili' : '');
        kart.innerHTML = `<span class="ikon"><i class="${ikonSinif(s.ikon)}"></i></span>
            <div class="metin"><div class="ad"></div>${s.aciklama ? '<div class="aciklama"></div>' : ''}</div>`;
        kart.querySelector('.ad').textContent = s.ad || '';
        if (s.aciklama) kart.querySelector('.aciklama').textContent = s.aciklama;

        if (Array.isArray(s.degerler) && s.degerler.length) {
            if (!degerler[i]) degerler[i] = Math.min(s.deger || 1, s.degerler.length);
            const secici = document.createElement('div');
            secici.className = 'secici';
            secici.innerHTML = `<button data-y="-1"><i class="fa-solid fa-chevron-left"></i></button><span class="deger"></span>
                <button data-y="1"><i class="fa-solid fa-chevron-right"></i></button><span class="sira"></span>`;
            const yaz = () => {
                secici.querySelector('.deger').textContent = s.degerler[degerler[i] - 1];
                secici.querySelector('.sira').textContent = `${degerler[i]}/${s.degerler.length}`;
            };
            secici.querySelectorAll('button').forEach((b) => {
                b.onclick = (olay) => {
                    olay.stopPropagation();
                    kart._degistir(Number(b.dataset.y));
                };
            });
            kart._degistir = (y) => {   // ok düğmeleri ve klavye ◀ ▶
                const n = s.degerler.length;
                degerler[i] = ((degerler[i] - 1 + y + n) % n) + 1;
                yaz();
                post('deger', { id: menu.id, i, deger: degerler[i] });
            };
            secici.querySelector('.deger').onclick = (olay) => olay.stopPropagation();
            yaz();
            kart.querySelector('.metin').appendChild(secici);
        } else if (typeof s.isaret === 'boolean') {
            const a = document.createElement('span');
            a.className = 'anahtar' + (s.isaret ? ' acik' : '');
            kart.appendChild(a);
        } else {
            kart.insertAdjacentHTML('beforeend', '<i class="ok fa-solid fa-chevron-right"></i>');
        }

        kart.onmousemove = (olay) => {   // sadece fare gerçekten oynayınca seç (liste kayınca değil)
            if (olay.clientX === sonFare.x && olay.clientY === sonFare.y) return;
            sonFare = { x: olay.clientX, y: olay.clientY };
            if (menu.secili !== i) secimYap(i, false);
        };
        kart.onclick = () => post('sec', { id: menu.id, i, deger: degerler[i] || 1 });
        parca.appendChild(kart);
    });

    if (!sayi) izgara.innerHTML = '<div class="bos">Sonuç bulunamadı.</div>';
    else izgara.appendChild(parca);
}

function geri() { if (menu && !menu.anaMenu) post('kapat', { tus: 'geri' }); }
function kapat() { post('kapat', { tus: 'esc' }); }

geriEl.onclick = geri;
document.getElementById('kapat').onclick = kapat;
araEl.addEventListener('input', ciz);

// Seçili kartı işaretle (klavyeyle gelince görünür alana kaydır)
const kartlar = () => [...izgara.querySelectorAll('.kart:not(.kapali)')];
function secimYap(i, kaydir) {
    if (!menu) return;
    menu.secili = i;
    let secili = null;
    izgara.querySelectorAll('.kart').forEach((k) => {
        const bu = Number(k.dataset.i) === i;
        k.classList.toggle('secili', bu);
        if (bu) secili = k;
    });
    if (kaydir && secili) secili.scrollIntoView({ block: 'nearest' });
}

window.addEventListener('keydown', (olay) => {
    if (panel.classList.contains('gizli')) return;
    const yaziyor = document.activeElement === araEl;
    const liste = kartlar();
    const sira = liste.findIndex((k) => Number(k.dataset.i) === menu?.secili);
    const secili = liste[sira];
    const git = (adim) => {
        if (!liste.length) return;
        const yeni = sira < 0 ? 0 : Math.max(0, Math.min(liste.length - 1, sira + adim));
        secimYap(Number(liste[yeni].dataset.i), true);
    };

    switch (olay.key) {
        case 'Escape': kapat(); break;
        case 'Backspace': if (!yaziyor) geri(); break;
        case 'ArrowDown': olay.preventDefault(); git(2); break;   // 2 sütun: bir satır aşağı
        case 'ArrowUp': olay.preventDefault(); git(-2); break;
        case 'ArrowRight':
        case 'ArrowLeft': {
            if (yaziyor) break;
            olay.preventDefault();
            const y = olay.key === 'ArrowRight' ? 1 : -1;
            if (secili && secili._degistir) secili._degistir(y);   // seçenekli kartta değeri değiştir
            else git(y);                                           // değilse yandaki karta geç
            break;
        }
        case 'Enter':
            olay.preventDefault();
            if (secili) secili.click();
            break;
    }
});

window.addEventListener('message', (olay) => {
    const d = olay.data || {};
    if (d.action !== 'endAdmin') return;
    if (!d.ac) { panel.classList.add('gizli'); return; }

    const ayniMenu = menu && menu.id === d.id && !panel.classList.contains('gizli');
    const kaydirma = izgara.scrollTop;
    menu = { id: d.id, baslik: d.baslik, anaMenu: d.anaMenu, secenekler: d.secenekler || [], secili: d.secili || 1 };
    if (!ayniMenu) { degerler = {}; araEl.value = ''; }

    baslikEl.textContent = menu.baslik || 'Admin';
    geriEl.classList.toggle('yok', !!menu.anaMenu);
    aramaEl.classList.toggle('yok', menu.secenekler.length < 9);
    ciz();
    izgara.scrollTop = ayniMenu ? kaydirma : 0;

    panel.classList.remove('degisiyor');
    void panel.offsetWidth;
    if (!ayniMenu) panel.classList.add('degisiyor');
    panel.classList.remove('gizli');
});

// Tarayıcıda deneme: ?deneme
if (location.search.includes('deneme')) {
    const ana = { action: 'endAdmin', ac: true, id: 'qbx_adminmenu_main_menu', baslik: 'Admin Menüsü', anaMenu: true, secenekler: [
        { ad: 'Admin Seçenekleri', aciklama: 'Noclip, ölümsüzlük, görünmezlik...', ikon: 'fas fa-hammer' },
        { ad: 'Oyuncu Yönetimi', aciklama: 'Oyuncuları yönet', ikon: 'fas fa-user' },
        { ad: 'Sunucu Yönetimi', aciklama: 'Hava durumu, saat', ikon: 'fas fa-server' },
        { ad: 'Araçlar', aciklama: 'Araç çıkar, tamir et', ikon: 'fas fa-car' },
        { ad: 'Geliştirici', aciklama: 'Koordinatlar, varlıklar', ikon: 'fas fa-toolbox' },
        { ad: 'Raporlar', aciklama: 'Oyuncu raporları', ikon: 'fas fa-list' },
    ] };
    const alt = { action: 'endAdmin', ac: true, id: 'qbx_adminmenu_admin_menu', baslik: 'Admin Seçenekleri', secenekler: [
        { ad: 'Noclip', aciklama: 'Duvarlardan geç, uç', ikon: 'fab fa-fly' },
        { ad: 'Canlan', aciklama: 'Kendini diriltir', ikon: 'fas fa-hospital' },
        { ad: 'Görünmez', aciklama: 'Görünmezliği aç / kapa', ikon: 'fas fa-ghost', isaret: true },
        { ad: 'Ölümsüzlük', aciklama: 'Hasar almazsın', ikon: 'fas fa-bolt', isaret: false },
        { ad: 'Kıyafet menüsü', aciklama: 'Karakter görünümü', ikon: 'fas fa-person-half-dress', degerler: ['Erkek', 'Kadın'] },
        { ad: 'Silah ver', aciklama: 'Seçilen türdeki tüm silahlar', ikon: 'fas fa-gun', degerler: ['Tabanca', 'SMG', 'Pompalı', 'Taarruz', 'Hafif makineli', 'Keskin nişancı', 'Ağır'] },
        { ad: 'Kelepçe', aciklama: 'Kendini kelepçele', ikon: 'fas fa-handcuffs' },
        { ad: 'İşaret noktasına ışınlan', aciklama: 'Haritadaki işarete', ikon: 'fas fa-map-pin' },
        { ad: 'Kapalı seçenek', aciklama: 'Kullanılamaz', ikon: 'fas fa-ban', kapali: true },
    ] };
    window.postMessage(location.search.includes('alt') ? alt : ana, '*');
}

// [Huso] Sağ tık basılıyken kamera döner
window.addEventListener('mousedown', (olay) => { if (olay.button === 2) post('kamera', { ac: true }); });
window.addEventListener('mouseup', (olay) => { if (olay.button === 2) post('kamera', { ac: false }); });
window.addEventListener('contextmenu', (olay) => olay.preventDefault());
window.addEventListener('blur', () => post('kamera', { ac: false }));
