-- Endcore RP · fiziksel banka kartı (oyuncu tarafı)
-- Bankadaki memurlara Sol Alt: kart çıkar / şifre değiştir / blokeyi kaldır.

local MEMURLAR = { `u_m_m_bankman`, `ig_barry` }

local function bildir(yazi, tur)
    lib.notify({ description = yazi, type = tur or 'inform' })
end

local function sifreSor(baslik, alanlar)
    local satirlar = {}
    for i, a in ipairs(alanlar) do
        satirlar[i] = { type = 'input', label = a, password = true, required = true, min = 4, max = 4, icon = 'lock' }
    end
    return lib.inputDialog(baslik, satirlar)
end

-- Üzerindeki kartlar (envanter + cüzdanlar); sunucu bakar → { kartNo, son4, sahip }
local function kartlarim()
    return lib.callback.await('endkart:kartlarim', false) or {}
end

local function kartCikar()
    local onay = lib.alertDialog({
        header = 'Banka kartı',
        content = 'Yeni banka kartı **$50**. Eski kartların iptal edilir.\n\nDevam edersen 4 haneli bir şifre belirleyeceksin.',
        centered = true, cancel = true,
        labels = { confirm = 'Devam', cancel = 'Vazgeç' },
    })
    if onay ~= 'confirm' then return end
    local g = sifreSor('Kart şifresi belirle', { 'Şifre (4 rakam)', 'Şifre tekrar' })
    if not g then return end
    if g[1] ~= g[2] then return bildir('Şifreler aynı değil.', 'error') end
    if not tostring(g[1]):match('^%d%d%d%d$') then return bildir('Şifre 4 rakam olmalı.', 'error') end
    local ok, yazi = lib.callback.await('endkart:kartCikar', false, g[1])
    bildir(yazi or (ok and 'Kartın hazır.' or 'İşlem yapılamadı.'), ok and 'success' or 'error')
end

local function sifreDegistir()
    local kartlar = kartlarim()
    if #kartlar == 0 then return bildir('Üzerinde banka kartı yok.', 'error') end
    local kart = kartlar[1]
    local g = sifreSor(('Şifre değiştir · **** %s'):format(kart.son4 or ''), { 'Eski şifre', 'Yeni şifre', 'Yeni şifre tekrar' })
    if not g then return end
    if g[2] ~= g[3] then return bildir('Yeni şifreler aynı değil.', 'error') end
    local ok, yazi = lib.callback.await('endkart:sifreDegistir', false, kart.kartNo, g[1], g[2])
    bildir(yazi or 'İşlem yapılamadı.', ok and 'success' or 'error')
end

local function blokeKaldir()
    local ok, yazi = lib.callback.await('endkart:blokeKaldir', false)
    bildir(yazi or 'İşlem yapılamadı.', ok and 'success' or 'error')
end

exports.ox_target:addModel(MEMURLAR, {
    { name = 'endkart:cikar', icon = 'fa-solid fa-credit-card', label = 'Banka kartı çıkar ($50)', distance = 2.5, onSelect = kartCikar },
    { name = 'endkart:sifre', icon = 'fa-solid fa-key', label = 'Kart şifresini değiştir', distance = 2.5, onSelect = sifreDegistir },
    { name = 'endkart:bloke', icon = 'fa-solid fa-lock-open', label = 'Kart blokesini kaldır', distance = 2.5, onSelect = blokeKaldir },
})

-- Envanterden karta "kullan" denirse kart bilgisini göster
exports('kartBak', function(_, slot)
    local m = slot and slot.metadata or {}
    bildir(('%s\nSahibi: %s'):format(m.kartNo or '?', m.sahip or '?'), 'inform')
end)

-- Markete: üzerindeki kartların listesi (numara gizli, son 4 hane)
exports('Kartlarim', kartlarim)   -- envanter + cüzdanlardaki kartlar
