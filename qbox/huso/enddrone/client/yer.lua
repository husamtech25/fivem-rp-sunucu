-- enddrone istemci: yere koyma, toplama, pervaneler (herkes gorur), projektor, inis bekcisi.

local MODEL_TUR, DRONE_MODELLER = {}, {}
for tur, t in pairs(Config.Turler) do
    MODEL_TUR[joaat(t.model)] = tur
    DRONE_MODELLER[#DRONE_MODELLER + 1] = t.model
end

DroneDusuyor = DroneDusuyor or {} -- drone entity -> true: serbest dususte (client/ucus.lua), bekci karismasin
local takilanlar = {} -- drone entity -> { tur, pervaneler = { {obj, ofset, yon, aci} } }
local indirildi = {}  -- drone entity -> true (inis bekcisi bu drone'u bir kez indirdi)

local function bildir(metin, tur)
    lib.notify({ title = 'Drone', description = metin, type = tur or 'inform' })
end

local function modelYukle(ad)
    local h = joaat(ad)
    if not IsModelInCdimage(h) then return nil end
    return lib.requestModel(h, 5000) and h or nil
end

--- Oyuncunun 1 m onunde zemin: 1.5 m ustten 3 m asagi isin. Bulunamazsa ya da su varsa nil.
function DroneZeminBul()
    local ped = PlayerPedId()
    local h = GetOffsetFromEntityInWorldCoords(ped, 0.0, 1.0, 0.0)
    local sh = StartShapeTestLosProbe(h.x, h.y, h.z + 1.5, h.x, h.y, h.z - 1.5, 1 | 16, ped, 7)
    local durum, carpti, nokta = 1, 0, nil
    while durum == 1 do
        Wait(0)
        durum, carpti, nokta = GetShapeTestResult(sh)
    end
    if carpti ~= 1 then return nil end
    local suVar, suZ = GetWaterHeight(nokta.x, nokta.y, nokta.z)
    if suVar and suZ > nokta.z then return nil end
    return { x = nokta.x, y = nokta.y, z = nokta.z, h = GetEntityHeading(ped) }
end

exports('droneKullan', function(_, slot)
    local konum = DroneZeminBul()
    if not konum then return bildir('Buraya drone konamaz', 'error') end
    if not lib.progressBar({
        duration = 2000, label = 'Drone yere konuyor...', canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'amb@medic@standing@kneel@base', clip = 'base' },
    }) then return end
    local ok, mesaj = lib.callback.await('enddrone:yereKoy', false, slot.slot, konum)
    if not ok then bildir(mesaj or 'Drone konamadı', 'error') end
end)

exports.ox_target:addModel(DRONE_MODELLER, {
    {
        name = 'enddrone_topla',
        label = "Drone'u topla",
        icon = 'fa-solid fa-hand',
        distance = Config.ToplamaMesafesi,
        canInteract = function(ent)
            local st = Entity(ent).state
            return st.enddrone ~= nil and not st.ucuyor
        end,
        onSelect = function(d)
            if not lib.progressBar({
                duration = 1200, label = 'Drone toplanıyor...', canCancel = true,
                disable = { move = true, car = true, combat = true },
                anim = { dict = 'amb@medic@standing@kneel@base', clip = 'base' },
            }) then return end
            local ok, mesaj = lib.callback.await('enddrone:topla', false, NetworkGetNetworkIdFromEntity(d.entity))
            if not ok then bildir(mesaj or 'Toplanamadı', 'error') end
        end,
    },
})

local function pervaneTak(ent, tur)
    local t = Config.Turler[tur]
    local h = t and modelYukle(t.pervaneModel)
    if not h then return end
    local c = GetEntityCoords(ent)
    local liste = {}
    for i, m in ipairs(t.pervaneler) do
        local p = CreateObjectNoOffset(h, c.x, c.y, c.z, false, false, false)
        SetEntityCollision(p, false, false)
        AttachEntityToEntity(p, ent, 0, m.x, m.y, m.z, 0.0, 0.0, 0.0, false, false, false, false, 2, true)
        liste[#liste + 1] = { obj = p, ofset = m, yon = (i % 2 == 0) and 1 or -1, aci = (i * 37) % 360 }
    end
    SetModelAsNoLongerNeeded(h)
    takilanlar[ent] = { tur = tur, pervaneler = liste }
end

local function pervaneSok(ent)
    local t = takilanlar[ent]
    if not t then return end
    for _, p in ipairs(t.pervaneler) do
        if DoesEntityExist(p.obj) then DeleteEntity(p.obj) end
    end
    takilanlar[ent] = nil
end

--- Drone'un altindaki zeminin Z'si: 1 m ustten asagi isin, drone'un kendisi yok sayilir. Bulunamazsa nil.
--- (GetEntityHeightAboveGround bu objede zemini kacirip deniz seviyesine gore olcuyordu.)
local function zeminZBul(ent)
    local c = GetEntityCoords(ent)
    local sh = StartShapeTestLosProbe(c.x, c.y, c.z + 1.0, c.x, c.y, c.z - 500.0, 1 | 16, ent, 7)
    local durum, carpti, nokta = 1, 0, nil
    while durum == 1 do
        Wait(0)
        durum, carpti, nokta = GetShapeTestResult(sh)
    end
    if carpti ~= 1 then return nil end
    return nokta.z
end

--- Ucmayan ama havada kalan drone'u (pilot cikti, pil bitti, baglanti koptu) entity sahibi indirir.
--- Yerde duran drone'a dokunmaz; konumu adim adim zemine indirir, zeminin altina gecmez.
local function inisBekcisi(ent)
    local st = Entity(ent).state
    if st.ucuyor then indirildi[ent] = nil return end
    if DroneDusuyor[ent] then return end
    if indirildi[ent] or NetworkGetEntityOwner(ent) ~= PlayerId() then return end
    indirildi[ent] = true
    CreateThread(function()
        local zemin = zeminZBul(ent)
        if not zemin or not DoesEntityExist(ent) then
            indirildi[ent] = nil -- zemin henuz yuklenmedi; sonraki taramada yeniden dene
            return
        end
        local c = GetEntityCoords(ent)
        if not Hesap.InisGerekli(c.z, zemin) then return end -- zaten yerde
        FreezeEntityPosition(ent, true)
        local z, bitti = c.z, false
        while not bitti do
            if not DoesEntityExist(ent) or Entity(ent).state.ucuyor then
                indirildi[ent] = nil
                return
            end
            z, bitti = Hesap.InisAdimi(z, zemin, GetFrameTime(), 4.0)
            SetEntityCoordsNoOffset(ent, c.x, c.y, z, false, false, false)
            Wait(0)
        end
        TriggerServerEvent('enddrone:indi', NetworkGetNetworkIdFromEntity(ent),
            { x = c.x, y = c.y, z = z, h = GetEntityHeading(ent) })
    end)
end

-- Kapsamdaki drone'lari tara: pervane tak/sok, inis bekcisi
CreateThread(function()
    while true do
        local gorulen = {}
        for _, ent in ipairs(GetGamePool('CObject')) do
            if MODEL_TUR[GetEntityModel(ent)] and NetworkGetEntityIsNetworked(ent) then
                local bilgi = Entity(ent).state.enddrone
                if bilgi then
                    gorulen[ent] = true
                    if not takilanlar[ent] then pervaneTak(ent, bilgi.tur) end
                    inisBekcisi(ent)
                end
            end
        end
        for ent in pairs(takilanlar) do
            if not gorulen[ent] then
                pervaneSok(ent)
                indirildi[ent] = nil
            end
        end
        Wait(500)
    end
end)

local function isikCiz(ent, tur)
    local o = Config.Turler[tur].isikOfset
    if not o then return end
    local kaynak = GetOffsetFromEntityInWorldCoords(ent, o.x, o.y, o.z - 0.05)
    local ileri = GetOffsetFromEntityInWorldCoords(ent, 0.0, 1.0, 0.0) - GetEntityCoords(ent)
    local yon = norm(vec3(ileri.x, ileri.y, -1.2))
    DrawSpotLightWithShadow(kaynak.x, kaynak.y, kaynak.z, yon.x, yon.y, yon.z, 255, 250, 235,
        60.0, 8.0, 0.0, 22.0, 28.0, 1)
end

-- Her kare: ucan drone'larin pervanelerini dondur, projektoru ciz
CreateThread(function()
    while true do
        local bekle = 250
        for ent, t in pairs(takilanlar) do
            if DoesEntityExist(ent) then
                local st = Entity(ent).state
                if st.ucuyor then
                    bekle = 0
                    local dt = GetFrameTime()
                    for _, p in ipairs(t.pervaneler) do
                        p.aci = (p.aci + p.yon * 1500.0 * dt) % 360.0
                        AttachEntityToEntity(p.obj, ent, 0, p.ofset.x, p.ofset.y, p.ofset.z, 0.0, 0.0, p.aci,
                            false, false, false, false, 2, true)
                    end
                    if st.isik then isikCiz(ent, t.tur) end
                end
            end
        end
        Wait(bekle)
    end
end)

AddEventHandler('onResourceStop', function(ad)
    if ad ~= GetCurrentResourceName() then return end
    for ent in pairs(takilanlar) do pervaneSok(ent) end
end)
