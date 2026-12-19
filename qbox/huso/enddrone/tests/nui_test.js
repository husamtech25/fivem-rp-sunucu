// Drone ekrani (NUI) testi. Calistir (enddrone klasorunde): node tests/nui_test.js
// Gercek html/index.html acilir; Lua'nin SendNUIMessage mesajlari window.postMessage ile taklit edilir.
const { chromium } = require('playwright');
const path = require('path');

(async () => {
  const tarayici = await chromium.launch();
  const sayfa = await tarayici.newPage({ viewport: { width: 1920, height: 1200 } });
  const hatalar = [];
  sayfa.on('pageerror', (e) => hatalar.push(e.message));
  sayfa.on('console', (m) => { if (m.type() === 'error') hatalar.push(m.text()); });

  const kontrol = (kosul, mesaj) => { if (!kosul) throw new Error('TEST DUSTU: ' + mesaj); };
  const yolla = (veri) => sayfa.evaluate((v) => window.postMessage(v, '*'), veri);
  const metin = async (sec) => {
    const el = await sayfa.$(sec);
    kontrol(el, sec + ' bulunamadi');
    return (await el.innerText()).trim();
  };

  try {
    await sayfa.goto('file://' + path.resolve(__dirname, '../html/index.html'));
    const ekran = await sayfa.$('#ekran');
    kontrol(ekran, '#ekran bulunamadi');
    kontrol(!(await ekran.isVisible()), 'acilista ekran gizli olmali');

    await yolla({ action: 'ac', etiket: 'Ağır Taktik Drone', modlar: ['normal', 'gece', 'termal'], isikVar: true, zoomAzami: 12 });
    await sayfa.waitForTimeout(100);
    kontrol(await ekran.isVisible(), 'ac sonrasi ekran gorunur olmali');
    kontrol((await metin('#etiket')) === 'Ağır Taktik Drone', '#etiket');
    kontrol(await (await sayfa.$('#ipucu-isik')).isVisible(), 'isikVar iken L ipucu gorunur');
    const vIpucu = await sayfa.$('#ipucu-gorus');
    kontrol(vIpucu && (await vIpucu.isVisible()), 'V Karakter ipucu gorunur');

    await yolla({ action: 'guncelle', pil: 15.4, yukseklik: 42.3, mesafe: 120, menzil: 850, sinyal: 0.2,
                  hiz: 10, mod: 'termal', zoom: 4, isik: true });
    await sayfa.waitForTimeout(100);
    kontrol((await metin('#pil')) === '%15', '#pil metni: ' + (await metin('#pil')));
    kontrol(await sayfa.$eval('#pil-kutu', (e) => e.classList.contains('uyari')), 'pil <= 20 iken uyari sinifi');
    kontrol((await metin('#yukseklik')) === '42 m', '#yukseklik: ' + (await metin('#yukseklik')));
    kontrol((await metin('#mesafe')) === '120 / 850 m', '#mesafe: ' + (await metin('#mesafe')));
    kontrol((await metin('#hiz')) === '36 km/sa', '#hiz: ' + (await metin('#hiz')));
    kontrol((await metin('#mod')) === 'TERMAL', '#mod: ' + (await metin('#mod')));
    kontrol((await metin('#zoom')) === '4.0x', '#zoom: ' + (await metin('#zoom')));
    kontrol(await (await sayfa.$('#parazit')).isVisible(), 'sinyal < 0.3 iken parazit gorunur');
    const dolu = await sayfa.$$eval('#sinyal .cubuk.dolu', (l) => l.length);
    kontrol(dolu === 1, 'sinyal 0.2 -> 1 dolu cubuk, gelen ' + dolu);
    await sayfa.screenshot({ path: path.resolve(__dirname, 'nui_termal.png') });

    await yolla({ action: 'guncelle', pil: 88, yukseklik: 12.6, mesafe: 30, menzil: 180, sinyal: 1,
                  hiz: 5, mod: 'normal', zoom: 1, isik: false });
    await sayfa.waitForTimeout(100);
    kontrol(!(await sayfa.$eval('#pil-kutu', (e) => e.classList.contains('uyari'))), 'pil 88 iken uyari yok');
    kontrol(!(await (await sayfa.$('#parazit')).isVisible()), 'sinyal 1 iken parazit gizli');
    kontrol((await sayfa.$$eval('#sinyal .cubuk.dolu', (l) => l.length)) === 5, 'tam sinyal 5 cubuk');
    await sayfa.screenshot({ path: path.resolve(__dirname, 'nui_normal.png') });

    await yolla({ action: 'ac', etiket: 'Mikro Keşif Drone', modlar: ['normal', 'gece'], isikVar: false, zoomAzami: 2 });
    await sayfa.waitForTimeout(100);
    kontrol(!(await (await sayfa.$('#ipucu-isik')).isVisible()), 'isikVar false iken L ipucu gizli');

    await yolla({ action: 'kapat' });
    await sayfa.waitForTimeout(100);
    kontrol(!(await ekran.isVisible()), 'kapat sonrasi ekran gizli');
    kontrol(hatalar.length === 0, 'konsol hatasi: ' + hatalar.join(' | '));
    console.log('NUI TAMAM');
  } catch (e) {
    console.log(e.message);
    process.exitCode = 1;
  } finally {
    await tarayici.close();
  }
})();
