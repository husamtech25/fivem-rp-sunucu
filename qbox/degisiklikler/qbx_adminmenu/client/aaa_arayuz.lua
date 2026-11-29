-- [Huso] Endcore admin arayüzü
-- qbx_adminmenu'nün ox_lib menülerini (lib.registerMenu / showMenu ...) modern bir NUI paneline çizer.
-- Menülerin içeriği ve ne yaptıkları DEĞİŞMEDİ; sadece görünüm değişti.
-- Dosya adı "aaa_" ile başlıyor: client/*.lua içinde ilk yüklensin, diğer dosyalar menülerini buraya kaydetsin.

local menuler = {}
local acikMenu = nil

-- [Huso] Menü açıkken SAĞ TIK basılı tutulursa kamera döner (bırakınca fare yine menüde)
-- Arayüz sağ tuşa basılınca 'kamera' {ac=true}, bırakınca {ac=false} gönderir.
local kameraAcik = false
local function kameraBirak()
    if not kameraAcik then return end
    kameraAcik = false
    SetNuiFocusKeepInput(false)
end
RegisterNUICallback('kamera', function(d, cb)
    cb(1)
    if d.ac ~= true then return kameraBirak() end
    if kameraAcik then return end
    kameraAcik = true
    SetNuiFocusKeepInput(true)   -- fare oyuna da gitsin; aşağıda sadece kamera açık kalır
    CreateThread(function()
        while kameraAcik do
            DisableAllControlActions(0)
            EnableControlAction(0, 1, true)   -- kamera sağ-sol
            EnableControlAction(0, 2, true)   -- kamera yukarı-aşağı
            Wait(0)
        end
    end)
end)

local function degerYazisi(v)
    if type(v) == 'table' then return tostring(v.label or v[1] or '') end
    return tostring(v)
end

local function menuyuGonder(id, baslangic)
    local m = menuler[id]
    if not m then return end
    local secenekler = {}
    for i, s in ipairs(m.veri.options or {}) do
        local degerler
        if s.values then
            degerler = {}
            for k, v in ipairs(s.values) do degerler[k] = degerYazisi(v) end
        end
        secenekler[i] = {
            ad = s.label,
            aciklama = s.description,
            ikon = s.icon,
            degerler = degerler,
            deger = s.defaultIndex or 1,
            isaret = s.checked,
            kapali = s.disabled,
        }
    end
    SendNUIMessage({
        action = 'endAdmin',
        ac = true,
        id = id,
        baslik = m.veri.title,
        anaMenu = id == 'qbx_adminmenu_main_menu',
        secenekler = secenekler,
        secili = baslangic or 1,
    })
end

-- [Huso] Menü ESC ile kapanınca oyun aynı tuşa basılmış sayıp haritayı (duraklatma menüsünü) açmasın
local function escEngelle()
    CreateThread(function()
        local bitis = GetGameTimer() + 600
        while GetGameTimer() < bitis do
            DisableControlAction(0, 200, true)   -- ESC / duraklat
            DisableControlAction(0, 199, true)   -- P / harita
            DisableControlAction(0, 322, true)   -- ESC
            Wait(0)
        end
    end)
end

local function gizle()
    kameraBirak()
    acikMenu = nil
    SetNuiFocus(false, false)
    escEngelle()
    SendNUIMessage({ action = 'endAdmin', ac = false })
end

lib.registerMenu = function(veri, cb)
    menuler[veri.id] = { veri = veri, cb = cb }
end

lib.showMenu = function(id, baslangic)
    if not menuler[id] then return end
    acikMenu = id
    SetNuiFocus(true, true)
    menuyuGonder(id, baslangic)
end

lib.hideMenu = function(cikis)
    local id = acikMenu
    if not id then return end
    gizle()
    local m = menuler[id]
    if cikis and m and m.veri.onClose then m.veri.onClose() end
end

lib.getOpenMenu = function()
    return acikMenu
end

lib.setMenuOptions = function(id, secenekler, sira)
    local m = menuler[id]
    if not m then return end
    if sira then
        m.veri.options = m.veri.options or {}
        m.veri.options[sira] = secenekler
    else
        m.veri.options = secenekler
    end
    if acikMenu == id then menuyuGonder(id) end
end

-- Bir seçeneğe tıklandı
RegisterNUICallback('sec', function(d, cb)
    cb(1)
    local id = acikMenu
    local m = id and menuler[id]
    if not m or d.id ~= id then return end
    local i = tonumber(d.i)
    local s = m.veri.options and m.veri.options[i]
    if not s or s.disabled then return end
    local deger = tonumber(d.deger) or 1
    if s.values then s.defaultIndex = deger end   -- seçilen değer sonraki açılışta hatırlansın

    if m.veri.onSelected then m.veri.onSelected(i, deger, s.args) end

    if s.checked ~= nil then
        s.checked = not s.checked
        if m.veri.onCheck then m.veri.onCheck(i, s.checked, s.args) end
        menuyuGonder(id, i)
        return
    end

    if s.close ~= false then gizle() end
    if m.cb then m.cb(i, deger, s.args) end
end)

-- Değer okları (◀ ▶) değişti
RegisterNUICallback('deger', function(d, cb)
    cb(1)
    local m = acikMenu and menuler[acikMenu]
    if not m or d.id ~= acikMenu then return end
    local i = tonumber(d.i)
    local s = m.veri.options and m.veri.options[i]
    if not s then return end
    s.defaultIndex = tonumber(d.deger) or 1
    if m.veri.onSideScroll then m.veri.onSideScroll(i, s.defaultIndex, s.args) end
end)

-- Geri (Backspace / geri düğmesi) veya kapat (ESC / X)
RegisterNUICallback('kapat', function(d, cb)
    cb(1)
    local id = acikMenu
    local m = id and menuler[id]
    gizle()
    if m and m.veri.onClose then m.veri.onClose(d.tus == 'geri' and 'Backspace' or 'Escape') end
end)

AddEventHandler('onResourceStop', function(ad)
    if ad == GetCurrentResourceName() and acikMenu then SetNuiFocus(false, false) end
end)
