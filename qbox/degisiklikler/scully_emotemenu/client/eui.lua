-- [Huso] Endcore emote arayüzü (NUI)
-- Eski ox_lib listesinin yerine: kategoriler, arama, favoriler, fareyle üzerine gelince önizleme.
-- Emote oynatma / iptal mantığı scully_emotemenu'nün kendi fonksiyonlarıyla (PlayEmote, SetWalk, ...) yapılır.

local preview = require 'client.modules.preview'
local acik = false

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

local function onizlemeBitir()
    if preview.ped and DoesEntityExist(preview.ped) then
        preview.finish()
    end
    preview.ped = nil
end

-- Arayüze gidecek liste (sadece ad / komut / küçük işaretler; animasyon verisi Lua'da kalır)
local function veriHazirla()
    local kategoriler = {}
    local emoteKomut = Config.emoteCommands[1] or 'e'

    for i = 1, #Emotes do
        local kat = Emotes[i]
        local liste = {}
        for j = 1, #(kat.options or {}) do
            local e = kat.options[j]
            if not e.Hide then
                local secenek = e.Options or {}
                liste[#liste + 1] = {
                    i = j,
                    ad = e.Label,
                    komut = ('/%s %s'):format(emoteKomut, e.Command),
                    dongu = secenek.Flags and secenek.Flags.Loop or false,
                    esya = secenek.Props ~= nil,
                    grup = e.CanGroupEmote or false,
                    onizleme = true,
                }
            end
        end
        kategoriler[#kategoriler + 1] = { id = 'e' .. i, ad = kat.name, ikon = kat.icon, liste = liste }
    end

    local function basit(id, ad, ikon, tablo, komut, onizleme)
        local liste = {}
        for j = 1, #tablo do
            liste[j] = { i = j, ad = tablo[j].Label, komut = ('/%s %s'):format(komut, tablo[j].Command), onizleme = onizleme }
        end
        kategoriler[#kategoriler + 1] = { id = id, ad = ad, ikon = ikon, liste = liste }
    end

    basit('senaryo', locale('scenarios'), 'fa-solid fa-person-walking-with-cane', Scenarios, emoteKomut, false)
    basit('yuruyus', locale('walking_styles'), 'fa-solid fa-person-walking', Walks, Config.walkCommands[1] or 'w', false)
    basit('ifade', locale('facial_expressions'), 'fa-solid fa-face-smile', Expressions, Config.expressionCommands[1] or 'f', false)

    return kategoriler
end

local function emoteBul(kat, i)
    local n = tonumber(tostring(kat):match('^e(%d+)$'))
    if n and Emotes[n] and Emotes[n].options then return Emotes[n].options[i] end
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

local function kapat()
    if not acik then return end
    kameraBirak()
    acik = false
    onizlemeBitir()
    SetNuiFocus(false, false)
    escEngelle()
    SendNUIMessage({ action = 'endEmote', ac = false })
end

local function ac()
    if acik then return end
    acik = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'endEmote', ac = true, kategoriler = veriHazirla() })
end

-- scully'nin kendi fonksiyonlarını bizimkiyle değiştir (komut, F5 tuşu ve export'lar bunu çağırır)
function ToggleMenu()
    if PlayerState.isLimited or IsPauseMenuActive() then return end
    if acik then kapat() else ac() end
end

function CloseMenu()
    kapat()
end

exports('toggleMenu', ToggleMenu)
exports('closeMenu', CloseMenu)
RegisterNetEvent('scully_emotemenu:toggleMenu', ToggleMenu)
RegisterNetEvent('scully_emotemenu:closeMenu', CloseMenu)

RegisterNUICallback('kapat', function(_, cb)
    kapat()
    cb(1)
end)

RegisterNUICallback('oynat', function(d, cb)
    cb(1)
    local kat, i = d.kat, tonumber(d.i)
    onizlemeBitir()
    if kat == 'yuruyus' then
        if Walks[i] then SetWalk(Walks[i].Walk) end
    elseif kat == 'ifade' then
        if Expressions[i] then SetExpression(Expressions[i].Expression) end
    elseif kat == 'senaryo' then
        if Scenarios[i] then kapat() PlayEmote(Scenarios[i]) end
    else
        local e = emoteBul(kat, i)
        if e then kapat() PlayEmote(e) end
    end
end)

RegisterNUICallback('onizle', function(d, cb)
    cb(1)
    if not acik then return end
    local e = emoteBul(d.kat, tonumber(d.i))
    if e then preview.showEmote(e) end
end)

RegisterNUICallback('onizleBitir', function(_, cb)
    cb(1)
    onizlemeBitir()
end)

RegisterNUICallback('iptal', function(d, cb)
    cb(1)
    if d.tur == 'emote' or d.tur == 'hepsi' then CancelEmote() end
    if d.tur == 'yuruyus' or d.tur == 'hepsi' then ResetWalk() end
    if d.tur == 'ifade' or d.tur == 'hepsi' then ResetExpression() end
end)

AddEventHandler('onResourceStop', function(ad)
    if ad == GetCurrentResourceName() and acik then
        onizlemeBitir()
        SetNuiFocus(false, false)
    end
end)
