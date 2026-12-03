-- Endcore RP · market sunucu tarafı
-- Arayüzden sadece "hangi üründen kaç tane" ve "nakit / kart" gelir.
-- Fiyat, toplam, mesafe, taşıma kapasitesi ve para hep burada kontrol edilir.

local ox = exports.ox_inventory

-- Oyuncu bu dükkânın bir kasasının yakınında mı?
local function kasadaMi(src, dukkanId)
    local d = Config.Dukkanlar[dukkanId]
    if not d then return false end
    local konum = GetEntityCoords(GetPlayerPed(src))
    for _, k in ipairs(d.kasalar) do
        if #(konum - k) <= 6.0 then return true end
    end
    return false
end

local function dukkandaVarMi(d, urun)
    for _, ad in ipairs(d.urunler) do
        if ad == urun then return true end
    end
    return false
end

local function fisNo()
    return ('%s-%04d'):format(os.date('%y%m%d'), math.random(0, 9999))
end

lib.callback.register('endmarket:satinAl', function(src, veri)
    if type(veri) ~= 'table' then return { ok = false, hata = 'Geçersiz istek.' } end

    local dukkanId = veri.dukkan
    local d = Config.Dukkanlar[dukkanId]
    if not d then return { ok = false, hata = 'Dükkân bulunamadı.' } end
    if not kasadaMi(src, dukkanId) then return { ok = false, hata = 'Kasadan uzaktasın.' } end

    local hesap = veri.odeme == 'kart' and 'bank' or 'cash'
    local esyalar = ox:Items()

    -- Sepeti doğrula ve toplamı sunucuda hesapla
    local satirlar, toplam, agirlik = {}, 0, 0
    if type(veri.sepet) ~= 'table' or #veri.sepet == 0 or #veri.sepet > 30 then
        return { ok = false, hata = 'Sepet boş.' }
    end
    for _, s in ipairs(veri.sepet) do
        local ad = type(s) == 'table' and s.ad
        local adet = math.floor(tonumber(type(s) == 'table' and s.adet) or 0)
        local u = ad and Config.Urunler[ad]
        if not u or not dukkandaVarMi(d, ad) or not esyalar[ad] then
            return { ok = false, hata = 'Bu dükkânda olmayan bir ürün var.' }
        end
        if adet < 1 or adet > Config.MaksAdet then
            return { ok = false, hata = ('Bir üründen en fazla %d adet alabilirsin.'):format(Config.MaksAdet) }
        end
        local tutar = u.fiyat * adet
        satirlar[#satirlar + 1] = { ad = ad, etiket = u.ad, adet = adet, birim = u.fiyat, tutar = tutar }
        toplam = toplam + tutar
        agirlik = agirlik + (esyalar[ad].weight or 0) * adet
    end

    -- Taşıyabilir mi?
    if agirlik > 0 and not ox:CanCarryWeight(src, agirlik) then
        return { ok = false, hata = 'Çantan bu kadar ağırlığı taşıyamaz.' }
    end

    -- Ödeme: nakit üzerinden; kart ise fiziksel banka kartı + şifre (endkart), para kart sahibinin hesabından
    local kartBilgi
    if hesap == 'bank' then
        if GetResourceState('endkart') ~= 'started' then return { ok = false, hata = 'Kart sistemi şu an çalışmıyor.' } end
        local ok, sonuc = exports.endkart:KartlaOde(src, veri.kartNo, tostring(veri.pin or ''), toplam, ('endmarket: %s'):format(d.ad))
        if not ok then return { ok = false, hata = sonuc, pinHata = true } end
        kartBilgi = sonuc
    else
        local bakiye = exports.qbx_core:GetMoney(src, 'cash') or 0
        if bakiye < toplam then return { ok = false, hata = 'Üzerindeki nakit yetersiz.' } end
        if not exports.qbx_core:RemoveMoney(src, 'cash', toplam, ('endmarket: %s'):format(d.ad)) then
            return { ok = false, hata = 'Ödeme alınamadı.' }
        end
    end

    -- Ürünleri ver; verilemeyen olursa parasını iade et
    local iade = 0
    for _, s in ipairs(satirlar) do
        local basarili = ox:AddItem(src, s.ad, s.adet)
        if not basarili then
            iade = iade + s.tutar
            s.verilmedi = true
        end
    end
    if iade > 0 then
        if kartBilgi then
            exports.endkart:KartaIade(kartBilgi.sahipCid, iade, 'endmarket: iade')
        else
            exports.qbx_core:AddMoney(src, 'cash', iade, 'endmarket: iade')
        end
    end

    local odenen = toplam - iade
    return {
        ok = true,
        fis = {
            no = fisNo(),
            magaza = d.ad,
            zaman = os.date('%d.%m.%Y %H:%M'),
            odeme = kartBilgi and ('Kart **** %s'):format(kartBilgi.son4) or 'Nakit',
            satirlar = satirlar,
            toplam = odenen,
            kdv = math.floor(odenen - odenen / (1 + Config.KDV) + 0.5),
            iade = iade,
        },
        bakiye = {
            nakit = exports.qbx_core:GetMoney(src, 'cash') or 0,
            banka = exports.qbx_core:GetMoney(src, 'bank') or 0,
        },
    }
end)
