-- Endcore RP · market oyuncu tarafı: harita işaretleri, kasada [E], arayüz

local acik = false
local aktifDukkan = nil

-- Menü ESC ile kapanınca oyun aynı tuşa basılmış sayıp haritayı açmasın
local function escEngelle()
    CreateThread(function()
        local bitis = GetGameTimer() + 600
        while GetGameTimer() < bitis do
            DisableControlAction(0, 200, true)
            DisableControlAction(0, 199, true)
            DisableControlAction(0, 322, true)
            Wait(0)
        end
    end)
end

local function bakiye()
    local veri = exports.qbx_core:GetPlayerData() or {}
    local para = veri.money or {}
    return { nakit = para.cash or 0, banka = para.bank or 0 }
end

-- Arayüze gidecek ürün listesi (resim ox_inventory'den, ad ve fiyat config'ten)
local function katalog(dukkanId)
    local d = Config.Dukkanlar[dukkanId]
    local esyalar = exports.ox_inventory:Items()
    local liste = {}
    for _, ad in ipairs(d.urunler) do
        local u = Config.Urunler[ad]
        if u and esyalar[ad] then
            liste[#liste + 1] = {
                ad = ad,
                etiket = u.ad,
                fiyat = u.fiyat,
                kategori = u.kategori,
                agirlik = esyalar[ad].weight or 0,
                resim = ('nui://ox_inventory/web/images/%s.png'):format(u.resim or ad),
            }
        end
    end
    return liste
end

local function kapat()
    if not acik then return end
    acik = false
    aktifDukkan = nil
    SetNuiFocus(false, false)
    escEngelle()
    SendNUIMessage({ action = 'market', ac = false })
end

local function ac(dukkanId)
    if acik or IsPauseMenuActive() or LocalPlayer.state.invOpen then return end
    acik = true
    aktifDukkan = dukkanId
    lib.hideTextUI()
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'market',
        ac = true,
        dukkan = { id = dukkanId, ad = Config.Dukkanlar[dukkanId].ad },
        kategoriler = Config.Kategoriler,
        urunler = katalog(dukkanId),
        bakiye = bakiye(),
        kartlar = GetResourceState('endkart') == 'started' and exports.endkart:Kartlarim() or {},   -- üzerindeki banka kartları
        kdv = Config.KDV,
        maksAdet = Config.MaksAdet,
    })
end

-- Harita işaretleri ve kasa noktaları
CreateThread(function()
    for dukkanId, d in pairs(Config.Dukkanlar) do
        for _, kasa in ipairs(d.kasalar) do
            local blip = AddBlipForCoord(kasa.x, kasa.y, kasa.z)
            SetBlipSprite(blip, d.blip.sprite)
            SetBlipColour(blip, d.blip.renk)
            SetBlipScale(blip, d.blip.olcek)
            SetBlipAsShortRange(blip, true)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentSubstringPlayerName(d.blip.ad)
            EndTextCommandSetBlipName(blip)

            lib.points.new({
                coords = kasa,
                distance = Config.KasaMesafe,
                onEnter = function()
                    lib.showTextUI(('[E] %s'):format(d.ad))
                end,
                onExit = function()
                    lib.hideTextUI()
                end,
                nearby = function()
                    if not acik and IsControlJustReleased(0, 38) then ac(dukkanId) end
                end,
            })
        end
    end
end)

-- Arayüz istekleri
RegisterNUICallback('kapat', function(_, cb)
    kapat()
    cb(1)
end)

RegisterNUICallback('ode', function(veri, cb)
    if not acik or not aktifDukkan then return cb({ ok = false, hata = 'Market kapalı.' }) end
    local sonuc = lib.callback.await('endmarket:satinAl', false, {
        dukkan = aktifDukkan,
        sepet = veri.sepet,
        odeme = veri.odeme,
        kartNo = veri.kartNo,   -- kartla ödemede seçilen kart
        pin = veri.pin,         -- POS'ta girilen şifre (sunucu kontrol eder)
    })
    cb(sonuc or { ok = false, hata = 'Sunucu yanıt vermedi.' })
end)

AddEventHandler('onResourceStop', function(ad)
    if ad == GetCurrentResourceName() and acik then
        SetNuiFocus(false, false)
        lib.hideTextUI()
    end
end)
