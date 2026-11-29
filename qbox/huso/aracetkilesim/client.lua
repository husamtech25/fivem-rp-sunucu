-- Endcore RP · Araç etkileşim paneli
-- Dışarıdan: araca Sol Alt ile bak → "Araç etkileşimi" (kapılar, kaput, bagaj, bagaj deposu)
-- İçeriden:  O tuşu (GTA Ayarlar → Tuş atamaları → FiveM'den değiştirilebilir) → camlar, kapılar, torpido

local KAPILAR = {
    { id = 0, ad = 'Sol ön kapı' },
    { id = 1, ad = 'Sağ ön kapı' },
    { id = 2, ad = 'Sol arka kapı' },
    { id = 3, ad = 'Sağ arka kapı' },
    { id = 4, ad = 'Kaput' },
    { id = 5, ad = 'Bagaj' },
}

local CAMLAR = {
    { id = 0, ad = 'Sol ön cam', kemik = 'window_lf' },
    { id = 1, ad = 'Sağ ön cam', kemik = 'window_rf' },
    { id = 2, ad = 'Sol arka cam', kemik = 'window_lr' },
    { id = 3, ad = 'Sağ arka cam', kemik = 'window_rr' },
}

local MESAFE = 4.0          -- dışarıdan panel açıkken bu kadar uzaklaşınca kapanır
local acik = false
local arac = nil
local camDurum = {}         -- [aracEntity] = { [camId] = true (açık / aşağıda) }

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
            if not cache.vehicle then         -- araç dışındayken yürüyebilsin (WASD + Shift koşma)
                EnableControlAction(0, 30, true)
                EnableControlAction(0, 31, true)
                EnableControlAction(0, 21, true)
            end
            Wait(0)
        end
    end)
end)

local function bildir(yazi, tur)
    lib.notify({ description = yazi, type = tur or 'inform' })
end

-- Kapı / cam değişikliği herkese gitsin diye aracın kontrolünü kısa süre iste
local function kontrolAl(veh)
    if NetworkHasControlOfEntity(veh) then return true end
    NetworkRequestControlOfEntity(veh)
    local bitis = GetGameTimer() + 600
    while not NetworkHasControlOfEntity(veh) and GetGameTimer() < bitis do Wait(0) end
    return NetworkHasControlOfEntity(veh)
end

local function icindeMi(veh)
    return cache.vehicle == veh
end

local function kilitliMi(veh)
    return GetVehicleDoorLockStatus(veh) >= 2
end

local function durum(veh)
    local ic = icindeMi(veh)
    local kapilar = {}
    for _, k in ipairs(KAPILAR) do
        if GetIsDoorValid(veh, k.id) and not IsVehicleDoorDamaged(veh, k.id) then
            kapilar[#kapilar + 1] = { id = k.id, ad = k.ad, acik = GetVehicleDoorAngleRatio(veh, k.id) > 0.05 }
        end
    end

    local camlar = {}
    if ic then
        local d = camDurum[veh] or {}
        for _, c in ipairs(CAMLAR) do
            if GetEntityBoneIndexByName(veh, c.kemik) ~= -1 then
                camlar[#camlar + 1] = { id = c.id, ad = c.ad, acik = d[c.id] == true }
            end
        end
    end

    local model = GetEntityModel(veh)
    local ad = GetLabelText(GetDisplayNameFromVehicleModel(model))
    if ad == 'NULL' then ad = GetDisplayNameFromVehicleModel(model) end

    return {
        ic = ic,
        ad = ad,
        plaka = (GetVehicleNumberPlateText(veh) or ''):gsub('^%s+', ''):gsub('%s+$', ''),
        kilitli = kilitliMi(veh),
        kapilar = kapilar,
        camlar = camlar,
        torpido = ic and (cache.seat == -1 or cache.seat == 0),
        bagajDeposu = not ic,
    }
end

local function gonder()
    if not acik or not arac or not DoesEntityExist(arac) then return end
    SendNUIMessage({ action = 'arac', ac = true, veri = durum(arac) })
end

-- Menü ESC ile kapanınca oyun aynı tuşa basılmış sayıp haritayı (duraklatma menüsünü) açmasın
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

local function kapat()
    if not acik then return end
    kameraBirak()
    acik = false
    arac = nil
    SetNuiFocus(false, false)
    escEngelle()
    SendNUIMessage({ action = 'arac', ac = false })
end

local function ac(veh)
    if acik or not veh or not DoesEntityExist(veh) then return end
    if IsPauseMenuActive() or LocalPlayer.state.invOpen then return end
    acik = true
    arac = veh
    SetNuiFocus(true, true)
    gonder()

    -- Panel açıkken durumu tazele; uzaklaşınca / araçtan inince / araca binince kapat
    CreateThread(function()
        local icerdeAcildi = icindeMi(veh)
        while acik and arac == veh do
            Wait(400)
            if not DoesEntityExist(veh) then break end
            if icerdeAcildi then
                if not icindeMi(veh) then break end
            else
                if cache.vehicle or #(GetEntityCoords(cache.ped) - GetEntityCoords(veh)) > MESAFE then break end
            end
            gonder()
        end
        if arac == veh then kapat() end
    end)
end

-- ================= Dışarıdan: Sol Alt =================
-- Not: ox_target'ın kendi kapı / kaput / bagaj aç-kapat seçenekleri ox.cfg'de kapalı
-- (setr ox_target:defaults 0). Başka script onları silemiyor (ox_target sadece ekleyenin silmesine izin verir).

exports.ox_target:addGlobalVehicle({
    {
        name = 'aracetkilesim:panel',
        icon = 'fa-solid fa-car-side',
        label = 'Araç etkileşimi',
        distance = 2.5,
        canInteract = function(entity)
            return not cache.vehicle and not IsEntityDead(entity)
        end,
        onSelect = function(data)
            ac(data.entity)
        end,
    },
})

-- ================= İçeriden: O tuşu =================
lib.addKeybind({
    name = 'aracmenu',   -- [ilk ad 'aracetkilesim' U idi; U = emote ragdoll ile çakıştı, yeni ad yeni varsayılan için]
    description = 'Araç içi menü (cam, kapı, torpido)',
    defaultKey = 'O',
    onPressed = function()
        if acik then return kapat() end
        if cache.vehicle then ac(cache.vehicle) end
    end,
})

-- ================= Paneldeki düğmeler =================
RegisterNUICallback('kapat', function(_, cb)
    kapat()
    cb(1)
end)

RegisterNUICallback('kapi', function(d, cb)
    cb(1)
    local veh, id = arac, tonumber(d.id)
    if not veh or not id or not GetIsDoorValid(veh, id) then return end
    if not icindeMi(veh) and kilitliMi(veh) then
        return bildir('Araç kilitli.', 'error')
    end
    kontrolAl(veh)
    if GetVehicleDoorAngleRatio(veh, id) > 0.05 then
        SetVehicleDoorShut(veh, id, false)
    else
        SetVehicleDoorOpen(veh, id, false, false)
    end
    SetTimeout(250, gonder)
end)

RegisterNUICallback('cam', function(d, cb)
    cb(1)
    local veh = arac
    if not veh or not icindeMi(veh) then return end
    kontrolAl(veh)
    camDurum[veh] = camDurum[veh] or {}
    local durumlar = camDurum[veh]

    local function ayarla(id, asagi)
        durumlar[id] = asagi
        if asagi then RollDownWindow(veh, id) else RollUpWindow(veh, id) end
    end

    if d.id == 'hepsi' then
        -- biri bile kapalıysa hepsini aç, hepsi açıksa hepsini kapat
        local hepsiAcik = true
        for _, c in ipairs(CAMLAR) do
            if GetEntityBoneIndexByName(veh, c.kemik) ~= -1 and not durumlar[c.id] then hepsiAcik = false end
        end
        for _, c in ipairs(CAMLAR) do
            if GetEntityBoneIndexByName(veh, c.kemik) ~= -1 then ayarla(c.id, not hepsiAcik) end
        end
    else
        local id = tonumber(d.id)
        if id then ayarla(id, not durumlar[id]) end
    end
    gonder()
end)

RegisterNUICallback('torpido', function(_, cb)
    cb(1)
    local veh = arac
    if not veh or not icindeMi(veh) then return end
    if not (cache.seat == -1 or cache.seat == 0) then
        return bildir('Torpidoya sadece ön koltuktan ulaşabilirsin.', 'error')
    end
    kapat()
    Wait(50)
    exports.ox_inventory:openInventory('glovebox', { netid = NetworkGetNetworkIdFromEntity(veh) })
end)

RegisterNUICallback('bagaj', function(_, cb)
    cb(1)
    local veh = arac
    if not veh or icindeMi(veh) then return end
    if kilitliMi(veh) then return bildir('Araç kilitli.', 'error') end
    kapat()
    Wait(50)
    local kapi = GetIsDoorValid(veh, 5) and 5 or 4   -- bazı araçlarda bagaj önde
    local coords = GetEntityCoords(veh)
    TaskTurnPedToFaceCoord(cache.ped, coords.x, coords.y, coords.z, 0)
    if exports.ox_inventory:openInventory('trunk', { netid = NetworkGetNetworkIdFromEntity(veh), entityid = veh, door = kapi }) then
        kontrolAl(veh)
        SetVehicleDoorOpen(veh, kapi, false, false)
    end
end)

AddEventHandler('onResourceStop', function(ad)
    if ad == GetCurrentResourceName() and acik then SetNuiFocus(false, false) end
end)
