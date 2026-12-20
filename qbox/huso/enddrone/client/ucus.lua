-- enddrone istemci: kumanda ile baglanma, drone kamerasi ve ucus.

local ucus = nil -- aktif ucus durumu (tablo) ya da nil

local TUS = {
    ileri = 32, geri = 33, sol = 34, sag = 35, yukari = 22, asagi = 36,
    fareX = 1, fareY = 2, zoomArti = 241, zoomEksi = 242, mod = 38, isik = 182, cikis = 177,
    gorus = 0, -- V: karakter gozu <-> drone kamerasi
}
local KONUSMA = 249 -- telsiz/sesli sohbet tusu acik kalsin
local SOHBET = 245
local YURUME = { 30, 31, 32, 33, 34, 35, 21 } -- karakter gozunde yuruyebilsin (yon tuslari + Shift kosma)
local KUMANDA_ANIM = Config.KumandaTutus.anim

--- scully_emotemenu'nun durus tusu (sol Ctrl) ucarken karakteri egmesin: scully'nin kendi kisitlamasi.
local function emoteKisitla(acik)
    if GetResourceState('scully_emotemenu') ~= 'started' then return end
    pcall(function() exports.scully_emotemenu:setLimitation(acik) end)
end

local function bildir(metin, tur)
    lib.notify({ title = 'Drone', description = metin, type = tur or 'inform' })
end

local function lerp(a, b, t) return a + (b - a) * t end

local function modUygula(mod)
    SetNightvision(mod == 'gece')
    SetSeethrough(mod == 'termal')
end

local function kumandaTak(prop, o, d)
    local ped = PlayerPedId()
    if IsEntityAttached(prop) then DetachEntity(prop, false, false) end -- yeniden takarken eski baglanti kalmasin
    AttachEntityToEntity(prop, ped, GetPedBoneIndex(ped, Config.KumandaTutus.kemik), o.x, o.y, o.z, d.x, d.y, d.z,
        true, true, false, true, 1, true)
end

local function kumandaAl(tur)
    local ped = PlayerPedId()
    local model = joaat(Config.Turler[tur].kumandaModel)
    local prop
    if IsModelInCdimage(model) and lib.requestModel(model, 5000) then
        local c = GetEntityCoords(ped)
        prop = CreateObjectNoOffset(model, c.x, c.y, c.z, true, true, false)
        SetEntityCollision(prop, false, false)
        kumandaTak(prop, Config.KumandaTutus.ofset, Config.KumandaTutus.donus)
        SetModelAsNoLongerNeeded(model)
    end
    lib.requestAnimDict(KUMANDA_ANIM.dict, 5000)
    TaskPlayAnim(ped, KUMANDA_ANIM.dict, KUMANDA_ANIM.clip, 3.0, 3.0, -1, 49, 0.0, false, false, false)
    return prop
end

local NEDEN_MESAJ = {
    cikis = 'Bağlantı kapatıldı, drone iniyor',
    pil = 'Pil bitti, drone düşüyor',
    menzil = 'Sinyal kesildi, drone düşüyor',
    pilot = 'Bağlantı koptu, drone iniyor',
    kontrol = "Drone'un kontrolü kaybedildi",
}

--- Baglanti koptu / pil bitti: drone yer cekimiyle duser, zemine carpinca kalir (sunucuya 'indi').
local function serbestDusus(drone, netId)
    DroneDusuyor[drone] = true
    CreateThread(function()
        local c = GetEntityCoords(drone)
        local sh = StartShapeTestLosProbe(c.x, c.y, c.z + 0.5, c.x, c.y, c.z - 1000.0, 1 | 16, drone, 7)
        local durum, carpti, nokta = 1, 0, nil
        while durum == 1 do
            Wait(0)
            durum, carpti, nokta = GetShapeTestResult(sh)
        end
        local zemin = c.z
        if carpti == 1 then
            zemin = nokta.z
            local suVar, suZ = GetWaterHeight(c.x, c.y, nokta.z)
            if suVar and suZ > zemin then zemin = suZ end -- suya duserse su yuzeyinde kalsin
        end
        FreezeEntityPosition(drone, true)
        local z, vz, bitti = c.z, 0.0, false
        while not bitti and DoesEntityExist(drone) do
            z, vz, bitti = Hesap.DususAdimi(z, vz, zemin, GetFrameTime())
            SetEntityCoordsNoOffset(drone, c.x, c.y, z, false, false, false)
            Wait(0)
        end
        DroneDusuyor[drone] = nil
        if DoesEntityExist(drone) then
            TriggerServerEvent('enddrone:indi', netId, { x = c.x, y = c.y, z = z, h = GetEntityHeading(drone) })
        end
    end)
end

local function ucusuBitir(neden)
    local u = ucus
    if not u then return end
    ucus = nil
    local ped = PlayerPedId()
    emoteKisitla(false)
    RenderScriptCams(false, true, 400, true, true)
    if u.kamera then DestroyCam(u.kamera, false) end
    ClearFocus()
    modUygula('normal')
    ClearTimecycleModifier()
    if u.ses then
        StopSound(u.ses)
        ReleaseSoundId(u.ses)
    end
    if u.prop and DoesEntityExist(u.prop) then DeleteEntity(u.prop) end
    if not IsPedDeadOrDying(ped, true) then StopAnimTask(ped, KUMANDA_ANIM.dict, KUMANDA_ANIM.clip, 2.0) end
    SendNUIMessage({ action = 'kapat' })
    if DoesEntityExist(u.drone) then
        SetEntityVelocity(u.drone, 0.0, 0.0, 0.0)
        if neden == 'menzil' or neden == 'pil' then serbestDusus(u.drone, u.netId) end
    end
    TriggerServerEvent('enddrone:durum', u.netId, u.pil, false, false)
    if neden and NEDEN_MESAJ[neden] then bildir(NEDEN_MESAJ[neden], neden == 'cikis' and 'inform' or 'error') end
end

--- Drone'un altindaki zemini bekletmeden olcer (her karede bir isin; sonuc gelince u.zeminZ guncellenir).
--- GetEntityHeightAboveGround bu objede zemini kacirip deniz seviyesine gore olctugu icin kullanilmaz.
local function zeminGuncelle(u)
    if u.isin then
        local durum, carpti, nokta = GetShapeTestResult(u.isin)
        if durum == 1 then return end
        u.isin = nil
        if carpti == 1 then u.zeminZ = nokta.z end
    end
    local c = GetEntityCoords(u.drone)
    u.isin = StartShapeTestLosProbe(c.x, c.y, c.z + 0.5, c.x, c.y, c.z - 500.0, 1 | 16, u.drone, 7)
end

local function kontrolAl(ent)
    local bitis = GetGameTimer() + 2000
    NetworkRequestControlOfEntity(ent)
    while not NetworkHasControlOfEntity(ent) and GetGameTimer() < bitis do
        NetworkRequestControlOfEntity(ent)
        Wait(0)
    end
    return NetworkHasControlOfEntity(ent)
end

--- V: karakter gozu (oyun kamerasi) ile drone kamerasi arasinda gecis. Drone ucmaya devam eder (havada bekler).
local function gorusDegistir(u, karakter)
    u.karakter = karakter
    if karakter then
        RenderScriptCams(false, true, 300, true, true)
        ClearFocus()
        modUygula('normal')
        ClearTimecycleModifier()
        u.parazit = false
        SendNUIMessage({ action = 'kapat' })
    else
        RenderScriptCams(true, true, 300, true, true)
        modUygula(u.mod)
        SendNUIMessage(u.acMesaj)
    end
end

local function ucusDongusu()
    local u = ucus
    local t = Config.Turler[u.tur]
    local ped = PlayerPedId()
    local sonDurum, sonEkran, kontrolsuzDan = 0, 0, nil

    while ucus == u do
        local dt = GetFrameTime()
        DisableAllControlActions(0)
        EnableControlAction(0, KONUSMA, true)
        -- Ctrl gizlilik (egilerek yurume) moduna sokmasin; karakteri yamuk gosteriyordu
        if GetPedStealthMovement(ped) then SetPedStealthMovement(ped, false, 'DEFAULT_ACTION') end

        if IsDisabledControlJustPressed(0, TUS.gorus) then gorusDegistir(u, not u.karakter) end
        if IsDisabledControlJustPressed(0, TUS.cikis) then return ucusuBitir('cikis') end

        local girdi = { ileri = 0, sag = 0, yukari = 0 }
        if u.karakter then
            -- Karakter gozu: yurunebilir, etrafa bakilabilir, sohbet acilabilir; drone yerinde havada bekler.
            EnableControlAction(0, TUS.fareX, true)
            EnableControlAction(0, TUS.fareY, true)
            EnableControlAction(0, SOHBET, true)
            for _, c in ipairs(YURUME) do EnableControlAction(0, c, true) end
        else
            -- Kamera: fare ile yon ve egim, tekerlek ile yakinlastirma
            u.yaw = (u.yaw - GetDisabledControlNormal(0, TUS.fareX) * 8.0) % 360.0
            u.egim = math.max(-89.0, math.min(30.0, u.egim - GetDisabledControlNormal(0, TUS.fareY) * 8.0))
            if IsDisabledControlJustPressed(0, TUS.zoomArti) then u.zoom = math.min(t.zoom, u.zoom * 1.2) end
            if IsDisabledControlJustPressed(0, TUS.zoomEksi) then u.zoom = math.max(1.0, u.zoom / 1.2) end
            if IsDisabledControlJustPressed(0, TUS.mod) then
                u.mod = Hesap.SonrakiMod(u.modlar, u.mod)
                modUygula(u.mod)
            end
            if t.yetenek.isik and IsDisabledControlJustPressed(0, TUS.isik) then u.isik = not u.isik end
            girdi = {
                ileri = (IsDisabledControlPressed(0, TUS.ileri) and 1 or 0) - (IsDisabledControlPressed(0, TUS.geri) and 1 or 0),
                sag = (IsDisabledControlPressed(0, TUS.sag) and 1 or 0) - (IsDisabledControlPressed(0, TUS.sol) and 1 or 0),
                yukari = (IsDisabledControlPressed(0, TUS.yukari) and 1 or 0) - (IsDisabledControlPressed(0, TUS.asagi) and 1 or 0),
            }
        end
        local hedef = Hesap.Hiz(girdi, u.yaw, t.hiz)
        zeminGuncelle(u)
        local oc = GetEntityCoords(u.drone)
        local yukseklik = u.zeminZ and math.max(0.0, oc.z - u.zeminZ) or 0.0
        hedef.z = Hesap.DikeySinirla(hedef.z, yukseklik, t.azamiYukseklik)
        local k = math.min(1.0, dt * 3.0)
        u.hiz.x, u.hiz.y, u.hiz.z = lerp(u.hiz.x, hedef.x, k), lerp(u.hiz.y, hedef.y, k), lerp(u.hiz.z, hedef.z, k)
        if u.zeminZ then
            local vz, duzeltZ = Hesap.ZeminKoru(oc.z, u.zeminZ, u.hiz.z)
            u.hiz.z = vz
            if duzeltZ then SetEntityCoordsNoOffset(u.drone, oc.x, oc.y, duzeltZ, false, false, false) end
        end
        SetEntityRotation(u.drone, 0.0, 0.0, u.yaw, 2, true)
        SetEntityVelocity(u.drone, u.hiz.x, u.hiz.y, u.hiz.z)
        SetCamRot(u.kamera, u.egim, 0.0, u.yaw, 2)
        SetCamFov(u.kamera, 60.0 / u.zoom)
        if not u.karakter then SetFocusEntity(u.drone) end

        -- Pil, sinyal
        u.pil = Hesap.PilAzalt(u.pil, dt, t.pilDakika)
        local dc = GetEntityCoords(u.drone)
        local mesafe = #(dc - GetEntityCoords(ped))
        local sinyal = Hesap.Sinyal(mesafe, t.menzil)
        local parazit = Hesap.Parazit(sinyal)
        if parazit > 0 and not u.karakter then
            SetTimecycleModifier('CAMERA_secuirity_FUZZ')
            SetTimecycleModifierStrength(parazit)
            u.parazit = true
        elseif u.parazit then
            ClearTimecycleModifier()
            u.parazit = false
        end

        -- Cikis nedenleri
        if not Hesap.KalkabilirMi(u.pil) then return ucusuBitir('pil') end
        if Hesap.Koptu(mesafe, t.menzil) then return ucusuBitir('menzil') end
        if IsPedDeadOrDying(ped, true) or IsPedRagdoll(ped) or IsPedInAnyVehicle(ped, true) then
            return ucusuBitir('pilot')
        end
        if not DoesEntityExist(u.drone) then return ucusuBitir('kontrol') end
        if not NetworkHasControlOfEntity(u.drone) then
            NetworkRequestControlOfEntity(u.drone)
            kontrolsuzDan = kontrolsuzDan or GetGameTimer()
            if GetGameTimer() - kontrolsuzDan > 1500 then return ucusuBitir('kontrol') end
        else
            kontrolsuzDan = nil
        end
        -- Animasyon saniyede bir kontrol edilir (her karede yeniden baslatmak yurumeyi engelleyebilir)
        if GetGameTimer() >= (u.animKontrol or 0) then
            u.animKontrol = GetGameTimer() + 1000
            if not IsEntityPlayingAnim(ped, KUMANDA_ANIM.dict, KUMANDA_ANIM.clip, 3) then
                TaskPlayAnim(ped, KUMANDA_ANIM.dict, KUMANDA_ANIM.clip, 3.0, 3.0, -1, 49, 0.0, false, false, false)
            end
        end

        local simdi = GetGameTimer()
        if simdi - sonDurum >= Config.DurumAraligi then
            sonDurum = simdi
            TriggerServerEvent('enddrone:durum', u.netId, u.pil, true, u.isik)
        end
        if simdi - sonEkran >= 100 then
            sonEkran = simdi
            local hizMs = #(vec3(u.hiz.x, u.hiz.y, u.hiz.z))
            SendNUIMessage({
                action = 'guncelle', pil = u.pil, yukseklik = yukseklik, mesafe = mesafe, menzil = t.menzil,
                sinyal = sinyal, hiz = hizMs, mod = u.mod, zoom = u.zoom, isik = u.isik,
            })
        end
        Wait(0)
    end
end

local function ucusuBaslat(netId, tur, pil)
    local t = Config.Turler[tur]
    local bitis = GetGameTimer() + 3000
    while not NetworkDoesNetworkIdExist(netId) and GetGameTimer() < bitis do Wait(0) end
    local drone = NetworkDoesNetworkIdExist(netId) and NetToObj(netId) or 0
    if drone == 0 or not kontrolAl(drone) then
        TriggerServerEvent('enddrone:durum', netId, pil, false, false)
        return bildir("Drone'a bağlanılamadı", 'error')
    end

    FreezeEntityPosition(drone, false)
    SetEntityHasGravity(drone, false)
    SetEntityDynamic(drone, true)
    ActivatePhysics(drone)

    local kamera = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    local o = t.kameraOfset
    AttachCamToEntity(kamera, drone, o.x, o.y, o.z, true)
    SetCamFov(kamera, 60.0)
    RenderScriptCams(true, true, 400, true, true)

    local ses = GetSoundId()
    PlaySoundFromEntity(ses, 'Flight_Loop', drone, 'DLC_BTL_Drone_Sounds', true, 0)

    ucus = {
        netId = netId, drone = drone, tur = tur, pil = pil, kamera = kamera, ses = ses,
        prop = kumandaAl(tur), yaw = GetEntityHeading(drone), egim = -10.0, zoom = 1.0, kisitli = emoteKisitla(true),
        modlar = Hesap.Modlar(t.yetenek), mod = 'normal', isik = false, hiz = { x = 0.0, y = 0.0, z = 0.0 },
    }
    ucus.acMesaj = { action = 'ac', etiket = t.etiket, modlar = ucus.modlar, isikVar = t.yetenek.isik == true, zoomAzami = t.zoom }
    SendNUIMessage(ucus.acMesaj)
    CreateThread(ucusDongusu)
end

exports('kumandaKullan', function()
    if ucus then return end
    local netId, tur, pil, hata = lib.callback.await('enddrone:baglan', false)
    if not netId then return bildir(hata or 'Bağlanılamadı', 'error') end
    ucusuBaslat(netId, tur, pil)
end)

exports('bataryaKullan', function()
    local ok, mesaj = lib.callback.await('enddrone:bataryaTak', false)
    bildir(mesaj or (ok and 'Pil doldu' or 'Batarya takılamadı'), ok and 'success' or 'error')
end)

-- Kumanda tutusu ince ayari (F8): dronetutus ofX ofY ofZ donX donY donZ [kemik]
-- Ucarken eldeki kumandayi yeniden takar; bulunan degerler config.lua -> Config.KumandaTutus'a yazilir.
RegisterCommand('dronetutus', function(_, a)
    if not ucus or not ucus.prop or not DoesEntityExist(ucus.prop) then
        return print('[enddrone] Once kumandayla drone\'a baglan.')
    end
    local s = {}
    for i = 1, 7 do s[i] = tonumber(a[i]) end
    if s[7] then Config.KumandaTutus.kemik = math.floor(s[7]) end
    local o, d = Config.KumandaTutus.ofset, Config.KumandaTutus.donus
    local yeniO = vec3(s[1] or o.x, s[2] or o.y, s[3] or o.z)
    local yeniD = vec3(s[4] or d.x, s[5] or d.y, s[6] or d.z)
    kumandaTak(ucus.prop, yeniO, yeniD)
    Config.KumandaTutus.ofset, Config.KumandaTutus.donus = yeniO, yeniD
    print(('[enddrone] kemik = %d, ofset = vec3(%.3f, %.3f, %.3f), donus = vec3(%.1f, %.1f, %.1f)'):format(
        Config.KumandaTutus.kemik, yeniO.x, yeniO.y, yeniO.z, yeniD.x, yeniD.y, yeniD.z))
end, false)

AddEventHandler('onResourceStop', function(ad)
    if ad == GetCurrentResourceName() and ucus then ucusuBitir() end
end)
