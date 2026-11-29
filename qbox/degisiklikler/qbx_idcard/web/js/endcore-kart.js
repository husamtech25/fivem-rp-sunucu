// [Huso] Endcore kimlik kartı: main.js kartı doldurduktan sonra
// tarih biçimi, meslek, geçerlilik, fotoğraf yoksa silüet, barkod ve kare kodu ekler.
(() => {
    const $ = (id) => document.getElementById(id);

    const tarih = (s) => {
        const m = String(s || '').match(/^(\d{4})-(\d{1,2})-(\d{1,2})/);
        return m ? `${m[3].padStart(2, '0')}.${m[2].padStart(2, '0')}.${m[1]}` : (s || '');
    };

    // Metinden sabit "rastgele" sayılar (aynı kişi hep aynı kodu görsün)
    const tohum = (metin) => {
        let h = 2166136261;
        for (const c of String(metin)) h = Math.imul(h ^ c.charCodeAt(0), 16777619);
        return () => ((h = Math.imul(h ^ (h >>> 15), 2246822507) ^ Math.imul(h ^ (h >>> 13), 3266489909)) >>> 0) / 4294967296;
    };

    const barkod = (metin) => {
        const r = tohum('barkod' + metin);
        let x = 0, s = '';
        while (x < 240) {
            const w = 1 + Math.floor(r() * 3);
            if (r() > 0.42) s += `<rect x="${x}" y="0" width="${w}" height="46"/>`;
            x += w + 1;
        }
        $('kBarkod').innerHTML = `<g fill="#0b1222">${s}</g>`;
    };

    const kare = (metin) => {
        const r = tohum('kare' + metin);
        const n = 21;
        const bulucu = (x, y) => (x < 7 && y < 7) || (x >= n - 7 && y < 7) || (x < 7 && y >= n - 7);
        let s = '';
        for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
            if (bulucu(x, y)) continue;
            if (r() > 0.52) s += `<rect x="${x}" y="${y}" width="1" height="1"/>`;
        }
        const goz = (ox, oy) => `<rect x="${ox}" y="${oy}" width="7" height="7"/><rect x="${ox + 1}" y="${oy + 1}" width="5" height="5" fill="#e8ecf4"/><rect x="${ox + 2}" y="${oy + 2}" width="3" height="3"/>`;
        $('kKare').innerHTML = `<g fill="#0b1222">${s}${goz(0, 0)}${goz(n - 7, 0)}${goz(0, n - 7)}</g>`;
    };

    window.addEventListener('message', (olay) => {
        const d = olay.data || {};
        if (d.type !== 'playerData') return;
        const p = d.playerData || {};
        setTimeout(() => {   // main.js alanları doldurduktan sonra
            $('dob').textContent = tarih(p.birthdate);
            $('kMeslek').textContent = p.job || '-';
            $('kGecerlilik').textContent = `31.12.${new Date().getFullYear() + 5}`;
            $('kFoto').classList.toggle('bos', !p.mugShot);
            $('um-idcard').dataset.tur = p.cardtype || 'id_card';
            // ehliyet: mühür yazısı ve kategoriler (kategoriler veride yoksa B ve A)
            const ehliyet = p.cardtype === 'driver_license';
            $('kMuhurYazi').textContent = ehliyet ? 'CITY OF LOS SANTOS · SAN ANDREAS ·' : 'CITY OF LOS SANTOS · EST. 1781 ·';
            const kategoriler = Array.isArray(p.kategoriler) ? p.kategoriler : ['B', 'A'];
            document.querySelectorAll('.e-satir').forEach((s) => s.classList.toggle('var', kategoriler.includes(s.dataset.kat)));
            barkod(p.citizenid || '');
            kare(p.citizenid || '');
        }, 0);
    });
})();
