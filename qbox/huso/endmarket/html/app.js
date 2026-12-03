// Endcore RP · market arayüzü
const $ = (id) => document.getElementById(id);
const para = (n) => '$' + Math.round(n).toLocaleString('tr-TR');

const durum = {
    dukkan: null, kategoriler: [], urunler: [], bakiye: { nakit: 0, banka: 0 },
    kdv: 0.2, maksAdet: 50, kategori: 'tumu', sepet: new Map(), odeme: 'nakit', mesgul: false,
    kartlar: [],   // üzerindeki banka kartları { kartNo, son4, sahip }
};

function post(ad, veri) {
    if (typeof GetParentResourceName !== 'function') return window.onizlemePost ? window.onizlemePost(ad, veri) : Promise.resolve({});
    return fetch(`https://${GetParentResourceName()}/${ad}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(veri || {}),
    }).then((r) => r.json()).catch(() => ({ ok: false, hata: 'Bağlantı hatası.' }));
}

const urunBul = (ad) => durum.urunler.find((u) => u.ad === ad);
const sepetToplam = () => { let t = 0; durum.sepet.forEach((adet, ad) => { const u = urunBul(ad); if (u) t += u.fiyat * adet; }); return t; };

// ---------- Kategoriler ----------
function kategorileriCiz() {
    const nav = $('kategoriler');
    nav.innerHTML = '';
    const ekle = (id, ad, ikon, sayi) => {
        if (id !== 'tumu' && !sayi) return;
        const b = document.createElement('button');
        b.className = durum.kategori === id ? 'secili' : '';
        b.innerHTML = `<i class="${ikon}"></i><span></span><span class="sayi">${sayi}</span>`;
        b.children[1].textContent = ad;
        b.onclick = () => { durum.kategori = id; $('ara').value = ''; kategorileriCiz(); urunleriCiz(); };
        nav.appendChild(b);
    };
    ekle('tumu', 'Tümü', 'fa-solid fa-table-cells-large', durum.urunler.length);
    for (const k of durum.kategoriler) ekle(k.id, k.ad, k.ikon, durum.urunler.filter((u) => u.kategori === k.id).length);
}

// ---------- Vitrin ----------
function urunleriCiz() {
    const aranan = $('ara').value.trim().toLocaleLowerCase('tr');
    let liste = durum.urunler;
    if (aranan) liste = liste.filter((u) => u.etiket.toLocaleLowerCase('tr').includes(aranan));
    else if (durum.kategori !== 'tumu') liste = liste.filter((u) => u.kategori === durum.kategori);

    const kat = durum.kategoriler.find((k) => k.id === durum.kategori);
    $('bolum').textContent = aranan ? `"${$('ara').value.trim()}" için sonuçlar` : (kat ? kat.ad : 'Tümü');
    $('sayi').textContent = `${liste.length} ürün`;

    const kap = $('urunler');
    kap.innerHTML = '';
    if (!liste.length) { kap.innerHTML = '<div class="bos"><i class="fa-solid fa-magnifying-glass"></i>Ürün bulunamadı.</div>'; return; }
    for (const u of liste) {
        const kart = document.createElement('div');
        kart.className = 'urun';
        const adet = durum.sepet.get(u.ad) || 0;
        kart.innerHTML = `${adet ? `<span class="rozet">${adet}</span>` : ''}<img alt=""><div class="ad"></div>
            <div class="agirlik">${u.agirlik >= 1000 ? (u.agirlik / 1000).toLocaleString('tr-TR') + ' kg' : u.agirlik + ' g'}</div>
            <div class="alt"><span class="fiyat">${para(u.fiyat)}</span><button class="ekle" title="Sepete ekle"><i class="fa-solid fa-plus"></i></button></div>`;
        kart.querySelector('img').src = u.resim;
        kart.querySelector('img').onerror = function () { this.style.visibility = 'hidden'; };
        kart.querySelector('.ad').textContent = u.etiket;
        kart.onclick = () => sepeteEkle(u.ad, 1);
        kap.appendChild(kart);
    }
}

// ---------- Sepet ----------
function sepeteEkle(ad, fark) {
    const yeni = Math.max(0, Math.min(durum.maksAdet, (durum.sepet.get(ad) || 0) + fark));
    if (yeni === 0) durum.sepet.delete(ad); else durum.sepet.set(ad, yeni);
    sepetiCiz();
    urunleriCiz();
}

function sepetiCiz() {
    const kap = $('sepetListe');
    kap.innerHTML = '';
    if (!durum.sepet.size) {
        kap.innerHTML = '<div class="sepet-bos"><i class="fa-solid fa-basket-shopping"></i>Sepetin boş.<br>Bir ürüne tıklayarak ekle.</div>';
    }
    durum.sepet.forEach((adet, ad) => {
        const u = urunBul(ad);
        if (!u) return;
        const s = document.createElement('div');
        s.className = 'sepet-satir';
        s.innerHTML = `<img alt=""><div class="bilgi"><b></b><small>${para(u.fiyat)} / adet</small></div>
            <div class="adet"><button data-f="-1"><i class="fa-solid fa-minus"></i></button><span>${adet}</span><button data-f="1"><i class="fa-solid fa-plus"></i></button></div>
            <span class="tutar">${para(u.fiyat * adet)}</span>`;
        s.querySelector('img').src = u.resim;
        s.querySelector('b').textContent = u.etiket;
        s.querySelectorAll('.adet button').forEach((b) => { b.onclick = () => sepeteEkle(ad, Number(b.dataset.f)); });
        kap.appendChild(s);
    });

    const toplam = sepetToplam();
    const kdv = toplam - toplam / (1 + durum.kdv);
    $('araToplam').textContent = para(toplam - kdv);
    $('kdv').textContent = para(kdv);
    $('kdvYazi').textContent = `KDV (%${Math.round(durum.kdv * 100)}, dahil)`;
    $('toplam').textContent = para(toplam);
    odemeyiGuncelle();
}

function odemeyiGuncelle() {
    const toplam = sepetToplam();
    const { nakit, banka } = durum.bakiye;
    $('bNakit').textContent = para(nakit);
    $('bBanka').textContent = para(banka);
    $('oNakit').textContent = para(nakit);
    $('oBanka').textContent = para(banka);
    document.querySelectorAll('.odeme').forEach((b) => {
        b.classList.toggle('secili', b.dataset.odeme === durum.odeme);
        const kasa = b.dataset.odeme === 'kart' ? banka : nakit;
        b.classList.toggle('yetersiz', toplam > 0 && kasa < toplam);
    });

    const kasa = durum.odeme === 'kart' ? banka : nakit;
    const dugme = $('ode');
    if (!toplam) {
        dugme.disabled = true;
        dugme.innerHTML = '<i class="fa-solid fa-lock"></i> Sepet boş';
        uyari('');
    } else if (durum.odeme === 'kart') {
        // Kart: bakiyeyi banka (sunucu) kontrol eder; burada sadece kart var mı
        const kartVar = durum.kartlar.length > 0;
        dugme.disabled = !kartVar;
        dugme.innerHTML = `<i class="fa-solid fa-${kartVar ? 'credit-card' : 'lock'}"></i> ${para(toplam)} öde`;
        uyari(kartVar ? '' : 'Üzerinde banka kartı yok. Bankadaki memurdan kart çıkarabilirsin.');
    } else if (kasa < toplam) {
        dugme.disabled = true;
        dugme.innerHTML = `<i class="fa-solid fa-lock"></i> ${para(toplam)} öde`;
        uyari(durum.odeme === 'kart' ? 'Banka bakiyen yetmiyor. Nakit ile ödemeyi dene.' : 'Üzerindeki nakit yetmiyor. Banka kartıyla ödemeyi dene.');
    } else {
        dugme.disabled = false;
        dugme.innerHTML = `<i class="fa-solid fa-${durum.odeme === 'kart' ? 'credit-card' : 'money-bill-wave'}"></i> ${para(toplam)} öde`;
        uyari('');
    }
}

function uyari(yazi) {
    $('uyari').textContent = yazi;
    $('uyari').classList.toggle('gizli', !yazi);
}

// ---------- POS (kartla ödeme: kart seç + şifre) ----------
const pos = { acik: false, kart: null, pin: '' };

function posCiz() {
    $('posTutar').textContent = para(sepetToplam());
    const kap = $('posKartlar');
    kap.innerHTML = '';
    for (const k of durum.kartlar) {
        const b = document.createElement('button');
        b.className = 'pos-kart' + (pos.kart === k.kartNo ? ' secili' : '');
        b.innerHTML = `<i class="fa-solid fa-credit-card"></i><b>**** ${k.son4}</b><small></small>`;
        b.querySelector('small').textContent = k.sahip || '';
        b.onclick = () => { pos.kart = k.kartNo; posCiz(); };
        kap.appendChild(b);
    }
    $('posNoktalar').querySelectorAll('i').forEach((n, i) => n.classList.toggle('dolu', i < pos.pin.length));
}

function posYazi(yazi, hata) {
    $('posYazi').textContent = yazi;
    $('posYazi').classList.toggle('hata', !!hata);
}

function posAc() {
    if (!durum.kartlar.length) return;
    pos.acik = true;
    pos.kart = pos.kart && durum.kartlar.some((k) => k.kartNo === pos.kart) ? pos.kart : durum.kartlar[0].kartNo;
    pos.pin = '';
    posYazi('Kart şifrenizi girin');
    posCiz();
    $('pos').classList.remove('gizli');
}

function posKapat() {
    pos.acik = false;
    pos.pin = '';
    $('pos').classList.add('gizli');
}

function posTus(t) {
    if (!pos.acik || durum.mesgul) return;
    if (t === 'sil') pos.pin = pos.pin.slice(0, -1);
    else if (t === 'onay') { if (pos.pin.length === 4) ode(); else posYazi('Şifre 4 haneli olmalı', true); return; }
    else if (pos.pin.length < 4) pos.pin += t;
    posYazi('Kart şifrenizi girin');
    posCiz();
}

(() => {   // tuş takımı
    const kap = $('posTuslar');
    for (const t of ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'sil', '0', 'onay']) {
        const b = document.createElement('button');
        if (t === 'sil') { b.className = 'sil'; b.innerHTML = '<i class="fa-solid fa-delete-left"></i>'; }
        else if (t === 'onay') { b.className = 'onay'; b.innerHTML = '<i class="fa-solid fa-check"></i>'; }
        else b.textContent = t;
        b.onclick = () => posTus(t);
        kap.appendChild(b);
    }
})();
$('posIptal').onclick = posKapat;

// ---------- Ödeme ve fiş ----------
async function ode() {
    if (durum.mesgul || !durum.sepet.size) return;
    if (durum.odeme === 'kart' && !pos.acik) return posAc();   // önce POS'ta şifre
    durum.mesgul = true;
    const sepet = [...durum.sepet.entries()].map(([ad, adet]) => ({ ad, adet }));
    const istek = { sepet, odeme: durum.odeme };
    if (durum.odeme === 'kart') { istek.kartNo = pos.kart; istek.pin = pos.pin; posYazi('Bankaya bağlanılıyor...'); }
    $('isleniyorYazi').textContent = durum.odeme === 'kart' ? 'Bankadan onay bekleniyor...' : 'Nakit ödeme alınıyor...';
    $('isleniyor').classList.remove('gizli');
    const [sonuc] = await Promise.all([post('ode', istek), new Promise((r) => setTimeout(r, 900))]);
    $('isleniyor').classList.add('gizli');
    durum.mesgul = false;

    if (!sonuc || !sonuc.ok) {
        const hata = (sonuc && sonuc.hata) || 'Ödeme başarısız.';
        if (pos.acik) {
            pos.pin = '';
            posYazi(hata, true);
            posCiz();
            const n = $('posNoktalar');
            n.classList.remove('salla'); void n.offsetWidth; n.classList.add('salla');
        } else uyari(hata);
        return;
    }
    posKapat();
    if (sonuc.bakiye) durum.bakiye = sonuc.bakiye;
    durum.sepet.clear();
    sepetiCiz();
    urunleriCiz();
    fisGoster(sonuc.fis);
}

function barkod(metin) {
    let h = 2166136261;
    for (const c of String(metin)) h = Math.imul(h ^ c.charCodeAt(0), 16777619);
    const r = () => ((h = Math.imul(h ^ (h >>> 15), 2246822507) ^ Math.imul(h ^ (h >>> 13), 3266489909)) >>> 0) / 4294967296;
    let x = 0, s = '';
    while (x < 200) { const w = 1 + Math.floor(r() * 3); if (r() > 0.42) s += `<rect x="${x}" y="0" width="${w}" height="34"/>`; x += w + 1; }
    return `<g fill="#1d1d1f">${s}</g>`;
}

function fisGoster(f) {
    $('fMagaza').textContent = f.magaza;
    $('fNo').textContent = f.no;
    $('fZaman').textContent = f.zaman;
    $('fOdeme').textContent = f.odeme;
    $('fKdv').textContent = para(f.kdv);
    $('fToplam').textContent = para(f.toplam);
    const kap = $('fSatirlar');
    kap.innerHTML = '';
    for (const s of f.satirlar) {
        const d = document.createElement('div');
        d.className = 'k-satir' + (s.verilmedi ? ' iptal' : '');
        d.innerHTML = `<div><span></span><small>${s.adet} x ${para(s.birim)}</small></div><span>${para(s.tutar)}</span>`;
        d.querySelector('span').textContent = s.etiket;
        kap.appendChild(d);
    }
    $('fIade').classList.toggle('gizli', !f.iade);
    $('fIade').textContent = f.iade ? `Taşıyamadığın ürünler iade edildi: ${para(f.iade)}` : '';
    $('fBarkod').innerHTML = barkod(f.no);
    $('fisKatman').classList.remove('gizli');
}

// ---------- Olaylar ----------
$('ara').addEventListener('input', urunleriCiz);
$('temizle').onclick = () => { durum.sepet.clear(); sepetiCiz(); urunleriCiz(); };
$('ode').onclick = ode;
$('kapat').onclick = () => post('kapat');
$('fisKapat').onclick = () => post('kapat');
$('yeniAlisveris').onclick = () => $('fisKatman').classList.add('gizli');
document.querySelectorAll('.odeme').forEach((b) => { b.onclick = () => { durum.odeme = b.dataset.odeme; odemeyiGuncelle(); }; });
window.addEventListener('keydown', (e) => {
    if (pos.acik) {   // POS açıkken klavyeden şifre
        if (/^[0-9]$/.test(e.key)) posTus(e.key);
        else if (e.key === 'Backspace') posTus('sil');
        else if (e.key === 'Enter') posTus('onay');
        else if (e.key === 'Escape' && !durum.mesgul) posKapat();
        return;
    }
    if (e.key !== 'Escape' || $('market').classList.contains('gizli') || durum.mesgul) return;
    if (!$('fisKatman').classList.contains('gizli')) $('fisKatman').classList.add('gizli');
    post('kapat');
});

window.addEventListener('message', (e) => {
    const d = e.data || {};
    if (d.action !== 'market') return;
    if (!d.ac) { $('market').classList.add('gizli'); return; }
    Object.assign(durum, {
        dukkan: d.dukkan, kategoriler: d.kategoriler || [], urunler: d.urunler || [], bakiye: d.bakiye || durum.bakiye,
        kdv: d.kdv ?? 0.2, maksAdet: d.maksAdet || 50, kategori: 'tumu', mesgul: false, kartlar: d.kartlar || [],
    });
    durum.sepet.clear();
    $('magaza').textContent = d.dukkan ? d.dukkan.ad : 'Market';
    $('ara').value = '';
    $('fisKatman').classList.add('gizli');
    $('isleniyor').classList.add('gizli');
    kategorileriCiz();
    urunleriCiz();
    sepetiCiz();
    $('market').classList.remove('gizli');
});
