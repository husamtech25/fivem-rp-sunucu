-- Endcore RP · fiziksel banka kartı (sunucu)
-- Kart bilgisi ve şifre özeti veritabanında (endkart_kartlar). Eşyada sadece kart numarası var.
-- Kart kimdeyse o kullanır; para KARTIN SAHİBİNİN banka hesabından çekilir (çalıntı kart + şifre = RP).

local KART_UCRETI = 50
local MAKS_HATA = 3

MySQL.ready(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS endkart_kartlar (
            kart_no VARCHAR(19) NOT NULL PRIMARY KEY,
            citizenid VARCHAR(50) NOT NULL,
            sahip VARCHAR(100) NOT NULL,
            pin_ozet VARCHAR(32) NOT NULL,
            hatali TINYINT NOT NULL DEFAULT 0,
            durum VARCHAR(10) NOT NULL DEFAULT 'aktif',  -- aktif / bloke / iptal
            olusturma TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            INDEX (citizenid)
        )
    ]])
end)

local function ozet(kartNo, pin)
    return tostring(GetHashKey(('endkart:%s:%s:tuz'):format(kartNo, pin)))
end

local function pinGecerli(pin)
    return type(pin) == 'string' and pin:match('^%d%d%d%d$') ~= nil
end

local function yeniKartNo()
    local function dort() return ('%04d'):format(math.random(0, 9999)) end
    for _ = 1, 20 do
        local no = ('5168 %s %s %s'):format(dort(), dort(), dort())
        if not MySQL.scalar.await('SELECT 1 FROM endkart_kartlar WHERE kart_no = ?', { no }) then return no end
    end
end

local function son4(no) return no:sub(-4) end

local function bildir(src, yazi, tur)
    TriggerClientEvent('ox_lib:notify', src, { description = yazi, type = tur or 'inform' })
end

-- Oyuncunun üzerindeki bütün kartlar: envanterde ve cüzdanların içinde
local function tumKartlar(src)
    local ox = exports.ox_inventory
    local liste = {}
    for _, k in ipairs(ox:Search(src, 'slots', 'banka_karti') or {}) do liste[#liste + 1] = k end
    for _, c in ipairs(ox:Search(src, 'slots', 'cuzdan') or {}) do
        local kap = ox:GetContainerFromSlot(src, c.slot)
        if kap then
            for _, k in ipairs(ox:Search(kap.id, 'slots', 'banka_karti') or {}) do liste[#liste + 1] = k end
        end
    end
    return liste
end

-- Oyuncunun üzerinde (envanter / cüzdan) bu numaralı kart var mı?
local function kartElinde(src, kartNo)
    for _, k in ipairs(tumKartlar(src)) do
        if k.metadata and k.metadata.kartNo == kartNo then return k end
    end
end

-- Market / şifre değiştirme: üzerindeki kartlar (son 4 hane + sahip)
lib.callback.register('endkart:kartlarim', function(src)
    local liste, gorulen = {}, {}
    for _, k in ipairs(tumKartlar(src)) do
        local no = k.metadata and k.metadata.kartNo
        if no and not gorulen[no] then
            gorulen[no] = true
            liste[#liste + 1] = { kartNo = no, son4 = no:sub(-4), sahip = k.metadata.sahip }
        end
    end
    return liste
end)

-- ================= Bankada =================

-- Yeni kart: eski kartlar iptal olur, $50 bankadan çekilir
lib.callback.register('endkart:kartCikar', function(src, pin)
    if not pinGecerli(pin) then return false, 'Şifre 4 rakam olmalı.' end
    local oyuncu = exports.qbx_core:GetPlayer(src)
    if not oyuncu then return false end
    local cid = oyuncu.PlayerData.citizenid
    local ad = ('%s %s'):format(oyuncu.PlayerData.charinfo.firstname, oyuncu.PlayerData.charinfo.lastname)

    if (exports.qbx_core:GetMoney(src, 'bank') or 0) < KART_UCRETI then
        return false, ('Kart ücreti $%d, banka bakiyen yetmiyor.'):format(KART_UCRETI)
    end
    if not exports.ox_inventory:CanCarryItem(src, 'banka_karti', 1) then return false, 'Envanterin dolu.' end

    local no = yeniKartNo()
    if not no then return false, 'Kart oluşturulamadı, tekrar dene.' end
    if not exports.qbx_core:RemoveMoney(src, 'bank', KART_UCRETI, 'endkart: kart ücreti') then return false, 'Ödeme alınamadı.' end

    MySQL.update.await("UPDATE endkart_kartlar SET durum = 'iptal' WHERE citizenid = ? AND durum <> 'iptal'", { cid })
    MySQL.insert.await('INSERT INTO endkart_kartlar (kart_no, citizenid, sahip, pin_ozet) VALUES (?, ?, ?, ?)',
        { no, cid, ad, ozet(no, pin) })

    exports.ox_inventory:AddItem(src, 'banka_karti', 1, {
        kartNo = no,
        sahip = ad,
        label = ('Banka kartı · **** %s'):format(son4(no)),
        description = ('%s\nSahibi: %s'):format(no, ad),
    })
    return true, ('Yeni kartın hazır (**** %s). Eski kartların iptal edildi.'):format(son4(no))
end)

-- Şifre değiştir (kart elinde olmalı, eski şifre doğru olmalı)
lib.callback.register('endkart:sifreDegistir', function(src, kartNo, eski, yeni)
    if not pinGecerli(eski) or not pinGecerli(yeni) then return false, 'Şifreler 4 rakam olmalı.' end
    if not kartElinde(src, kartNo) then return false, 'Kart üzerinde değil.' end
    local k = MySQL.single.await('SELECT * FROM endkart_kartlar WHERE kart_no = ?', { kartNo })
    if not k or k.durum == 'iptal' then return false, 'Bu kart iptal edilmiş.' end
    local oyuncu = exports.qbx_core:GetPlayer(src)
    if not oyuncu or oyuncu.PlayerData.citizenid ~= k.citizenid then return false, 'Sadece kartın sahibi şifre değiştirebilir.' end
    if k.pin_ozet ~= ozet(kartNo, eski) then return false, 'Eski şifre yanlış.' end
    MySQL.update.await("UPDATE endkart_kartlar SET pin_ozet = ?, hatali = 0, durum = 'aktif' WHERE kart_no = ?", { ozet(kartNo, yeni), kartNo })
    return true, 'Şifren değişti.'
end)

-- Blokeyi kaldır (sadece kart sahibi, bankada)
lib.callback.register('endkart:blokeKaldir', function(src)
    local oyuncu = exports.qbx_core:GetPlayer(src)
    if not oyuncu then return false end
    local n = MySQL.update.await("UPDATE endkart_kartlar SET durum = 'aktif', hatali = 0 WHERE citizenid = ? AND durum = 'bloke'", { oyuncu.PlayerData.citizenid })
    if (n or 0) > 0 then return true, 'Kartının blokesi kaldırıldı.' end
    return false, 'Bloke kartın yok.'
end)

-- ================= Ödeme (diğer scriptler kullanır) =================
-- exports.endkart:KartlaOde(src, kartNo, pin, tutar, aciklama)
--   → true, { kartNo, son4, sahipCid }   |   false, hataYazisi
local function KartlaOde(src, kartNo, pin, tutar, aciklama)
    tutar = math.floor(tonumber(tutar) or 0)
    if tutar <= 0 then return false, 'Geçersiz tutar.' end
    if type(kartNo) ~= 'string' or not kartElinde(src, kartNo) then return false, 'Kart üzerinde değil.' end
    if not pinGecerli(pin) then return false, 'Şifre 4 rakam olmalı.' end

    local k = MySQL.single.await('SELECT * FROM endkart_kartlar WHERE kart_no = ?', { kartNo })
    if not k or k.durum == 'iptal' then return false, 'Bu kart geçersiz (iptal edilmiş).' end
    if k.durum == 'bloke' then return false, 'Kart bloke. Bankadan blokeyi kaldırman gerekiyor.' end

    if k.pin_ozet ~= ozet(kartNo, pin) then
        local hatali = (k.hatali or 0) + 1
        if hatali >= MAKS_HATA then
            MySQL.update.await("UPDATE endkart_kartlar SET hatali = ?, durum = 'bloke' WHERE kart_no = ?", { hatali, kartNo })
            return false, 'Şifre 3 kez yanlış girildi. Kart bloke edildi.'
        end
        MySQL.update.await('UPDATE endkart_kartlar SET hatali = ? WHERE kart_no = ?', { hatali, kartNo })
        return false, ('Şifre yanlış. Kalan hak: %d'):format(MAKS_HATA - hatali)
    end
    if (k.hatali or 0) > 0 then MySQL.update('UPDATE endkart_kartlar SET hatali = 0 WHERE kart_no = ?', { kartNo }) end

    local bakiye = exports.qbx_core:GetMoney(k.citizenid, 'bank') or 0
    if bakiye < tutar then return false, 'Yetersiz bakiye. İşlem reddedildi.' end
    if not exports.qbx_core:RemoveMoney(k.citizenid, 'bank', tutar, aciklama or 'endkart: kartla ödeme') then
        return false, 'Banka işlemi gerçekleştirilemedi.'
    end
    return true, { kartNo = kartNo, son4 = son4(kartNo), sahipCid = k.citizenid }
end
exports('KartlaOde', KartlaOde)

-- İade (ör. ürün verilemezse) — parayı kart sahibine geri yatırır
exports('KartaIade', function(sahipCid, tutar, aciklama)
    tutar = math.floor(tonumber(tutar) or 0)
    if tutar > 0 and sahipCid then exports.qbx_core:AddMoney(sahipCid, 'bank', tutar, aciklama or 'endkart: iade') end
end)
