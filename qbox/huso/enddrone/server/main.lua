-- enddrone sunucu: drone objelerini yaratir, sahiplik/esya/pil kontrolu ve kalicilik (data.json).
local KAYNAK = GetCurrentResourceName()

local kayitlar = {}  -- citizenid -> { tur, sahip, x, y, z, h, pil, pilot? }
local objeler = {}   -- citizenid -> entity

local function oyuncu(src)
    local p = exports.qbx_core:GetPlayer(src)
    return p and p.PlayerData
end

local function kaydet()
    local liste = {}
    for _, k in pairs(kayitlar) do
        liste[#liste + 1] = { tur = k.tur, sahip = k.sahip, x = k.x, y = k.y, z = k.z, h = k.h, pil = k.pil }
    end
    SaveResourceFile(KAYNAK, 'data.json', json.encode(liste, { indent = true }), -1)
end

local function sayiMi(...)
    for _, v in ipairs({ ... }) do
        if type(v) ~= 'number' or v ~= v then return false end
    end
    return true
end

--- Kayittan drone objesi yaratir; state bag'leri ayarlar.
local function objeYarat(k)
    local t = Config.Turler[k.tur]
    local obj = CreateObjectNoOffset(joaat(t.model), k.x, k.y, k.z, true, true, false)
    local bitis = GetGameTimer() + 3000
    while not DoesEntityExist(obj) and GetGameTimer() < bitis do Wait(0) end
    if not DoesEntityExist(obj) then return nil end
    SetEntityHeading(obj, k.h)
    FreezeEntityPosition(obj, true)
    SetEntityOrphanMode(obj, 2) -- sahibi oyundan ciksa da obje kalsin
    local st = Entity(obj).state
    st:set('enddrone', { tur = k.tur, sahip = k.sahip }, true)
    st:set('pil', k.pil, true)
    st:set('ucuyor', false, true)
    st:set('isik', false, true)
    return obj
end

--- netId'den kayit bulur: citizenid, kayit, entity
local function netIdKayit(netId)
    if type(netId) ~= 'number' then return end
    local ent = NetworkGetEntityFromNetworkId(netId)
    if not ent or ent == 0 then return end
    for cid, o in pairs(objeler) do
        if o == ent then return cid, kayitlar[cid], ent end
    end
end

local function mesafe(src, ent)
    return #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(ent))
end

local function ucusuBitir(k, obj)
    k.pilot = nil
    if obj and DoesEntityExist(obj) then
        local st = Entity(obj).state
        st:set('ucuyor', false, true)
        st:set('isik', false, true)
        st:set('pil', k.pil, true)
    end
end

lib.callback.register('enddrone:yereKoy', function(src, slot, konum)
    local p = oyuncu(src)
    if not p then return false end
    local cid = p.citizenid
    if kayitlar[cid] then return false, "Zaten dışarıda bir drone'un var" end
    if type(slot) ~= 'number' or type(konum) ~= 'table' or not sayiMi(konum.x, konum.y, konum.z) then
        return false, 'Geçersiz istek'
    end
    local esya = exports.ox_inventory:GetSlot(src, slot)
    local tur = esya and Config.EsyaTur[esya.name]
    if not tur then return false, 'Bu bir drone değil' end
    if #(GetEntityCoords(GetPlayerPed(src)) - vec3(konum.x, konum.y, konum.z)) > 2.5 then
        return false, 'Çok uzak'
    end
    local pil = esya.metadata and tonumber(esya.metadata.durability) or 100
    pil = math.max(0, math.min(100, pil))
    if not exports.ox_inventory:RemoveItem(src, esya.name, 1, nil, slot) then
        return false, 'Eşya alınamadı'
    end
    local k = { tur = tur, sahip = cid, x = konum.x, y = konum.y, z = konum.z, h = tonumber(konum.h) or 0.0, pil = pil }
    local obj = objeYarat(k)
    if not obj then
        exports.ox_inventory:AddItem(src, esya.name, 1, { durability = pil })
        return false, 'Drone oluşturulamadı'
    end
    kayitlar[cid], objeler[cid] = k, obj
    kaydet()
    return true
end)

lib.callback.register('enddrone:baglan', function(src)
    local p = oyuncu(src)
    if not p then return end
    local k, obj = kayitlar[p.citizenid], objeler[p.citizenid]
    if not k or not obj or not DoesEntityExist(obj) or mesafe(src, obj) > Config.BaglanmaMesafesi then
        return nil, nil, nil, "Yakında drone'un yok"
    end
    if k.pilot and k.pilot ~= src then return nil, nil, nil, 'Drone zaten kullanımda' end
    if not Hesap.KalkabilirMi(k.pil) then return nil, nil, nil, 'Pil boş' end
    k.pilot = src
    Entity(obj).state:set('ucuyor', true, true)
    return NetworkGetNetworkIdFromEntity(obj), k.tur, k.pil
end)

-- Pilot her Config.DurumAraligi ms'de bildirir. Pil sadece azalabilir.
RegisterNetEvent('enddrone:durum', function(netId, pil, ucuyor, isik)
    local src = source
    local _, k, obj = netIdKayit(netId)
    if not k or k.pilot ~= src then return end
    if sayiMi(pil) and pil < k.pil then k.pil = math.max(0, pil) end
    local st = Entity(obj).state
    st:set('pil', k.pil, true)
    st:set('isik', isik == true and Config.Turler[k.tur].yetenek.isik == true, true)
    if ucuyor == false then
        ucusuBitir(k, obj)
        kaydet()
    end
end)

-- Inis bekcisi (entity'nin sahibi olan istemci) drone yere oturunca bildirir.
RegisterNetEvent('enddrone:indi', function(netId, konum)
    local src = source
    local _, k, obj = netIdKayit(netId)
    if not k or k.pilot or type(konum) ~= 'table' or not sayiMi(konum.x, konum.y, konum.z) then return end
    if NetworkGetEntityOwner(obj) ~= src then return end
    if #(GetEntityCoords(obj) - vec3(konum.x, konum.y, konum.z)) > 5.0 then return end
    k.x, k.y, k.z, k.h = konum.x, konum.y, konum.z, tonumber(konum.h) or k.h
    FreezeEntityPosition(obj, true)
    kaydet()
end)

lib.callback.register('enddrone:topla', function(src, netId)
    local p = oyuncu(src)
    if not p then return false end
    local cid, k, obj = netIdKayit(netId)
    if not k then return false, 'Drone bulunamadı' end
    local polis = Config.PolisIsleri[p.job.name] and p.job.onduty
    if k.sahip ~= p.citizenid and not polis then return false, 'Bu drone senin değil' end
    if k.pilot or Entity(obj).state.ucuyor then return false, 'Drone şu an uçuyor' end
    if mesafe(src, obj) > Config.ToplamaMesafesi + 1.0 then return false, 'Çok uzak' end
    local esya = Config.Turler[k.tur].esya
    if not exports.ox_inventory:CanCarryItem(src, esya, 1) then return false, 'Envanterinde yer yok' end
    DeleteEntity(obj)
    kayitlar[cid], objeler[cid] = nil, nil
    kaydet()
    exports.ox_inventory:AddItem(src, esya, 1, { durability = math.floor(k.pil + 0.5) })
    return true
end)

lib.callback.register('enddrone:bataryaTak', function(src)
    local p = oyuncu(src)
    if not p then return false end
    if exports.ox_inventory:GetItemCount(src, Config.BataryaEsya) < 1 then return false, 'Yedek batarya yok' end
    local k, obj = kayitlar[p.citizenid], objeler[p.citizenid]
    if k and obj and DoesEntityExist(obj) and not k.pilot and mesafe(src, obj) <= Config.ToplamaMesafesi + 1.0 then
        if k.pil >= 100 then return false, "Drone'un pili zaten dolu" end
        exports.ox_inventory:RemoveItem(src, Config.BataryaEsya, 1)
        k.pil = 100
        Entity(obj).state:set('pil', 100, true)
        kaydet()
        return true, "Drone'un pili doldu"
    end
    local slotlar = {}
    for _, s in pairs(exports.ox_inventory:GetInventoryItems(src) or {}) do
        if Config.EsyaTur[s.name] then
            slotlar[#slotlar + 1] = { slot = s.slot, durability = s.metadata and s.metadata.durability }
        end
    end
    local slot = Hesap.EnDusukPil(slotlar)
    if not slot then return false, 'Pili dolacak drone yok' end
    local s = exports.ox_inventory:GetSlot(src, slot)
    exports.ox_inventory:RemoveItem(src, Config.BataryaEsya, 1)
    local md = s.metadata or {}
    md.durability = 100
    exports.ox_inventory:SetMetadata(src, slot, md)
    return true, ('%s pili doldu'):format(s.label)
end)

AddEventHandler('playerDropped', function()
    local src = source
    for cid, k in pairs(kayitlar) do
        if k.pilot == src then
            ucusuBitir(k, objeler[cid]) -- inis bekcisi yeni sahipte indirir
            kaydet()
        end
    end
end)

-- Acilis: kayitli drone'lari geri koy. Bozuk kayit atlanir.
CreateThread(function()
    local veri = LoadResourceFile(KAYNAK, 'data.json')
    local ok, liste = pcall(json.decode, veri or '[]')
    if not ok or type(liste) ~= 'table' then
        lib.print.warn('data.json okunamadı, boş başlanıyor')
        liste = {}
    end
    for _, k in ipairs(liste) do
        if Hesap.KayitDogrula(k) and not kayitlar[k.sahip] then
            local obj = objeYarat(k)
            if obj then kayitlar[k.sahip], objeler[k.sahip] = k, obj end
        else
            lib.print.warn(('Bozuk drone kaydı atlandı: %s'):format(json.encode(k)))
        end
    end
    -- Bir sebeple silinmis (temizlik vb.) yerdeki drone'u kayitli konumda geri yarat: esya kaybolmasin.
    while true do
        Wait(30000)
        for cid, k in pairs(kayitlar) do
            if not k.pilot and (not objeler[cid] or not DoesEntityExist(objeler[cid])) then
                objeler[cid] = objeYarat(k)
            end
        end
    end
end)

AddEventHandler('onResourceStop', function(ad)
    if ad ~= KAYNAK then return end
    kaydet()
    for _, obj in pairs(objeler) do
        if DoesEntityExist(obj) then DeleteEntity(obj) end
    end
end)
