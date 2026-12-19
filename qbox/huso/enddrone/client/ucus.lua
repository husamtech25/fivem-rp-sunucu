-- enddrone istemci: kumanda ile baglanma, drone kamerasi ve ucus.

local ucus = nil -- aktif ucus durumu (tablo) ya da nil

local TUS = {
    ileri = 32, geri = 33, sol = 34, sag = 35, yukari = 22, asagi = 36,
    fareX = 1, fareY = 2, zoomArti = 241, zoomEksi = 242, mod = 38, isik = 182, cikis = 177,
}
local KONUSMA = 249 -- telsiz/sesli sohbet tusu acik kalsin
local KUMANDA_ANIM = { dict = 'amb@world_human_seat_wall_tablet@female@base', clip = 'base' }
local KUMANDA_KEMIK = 28422 -- PH_R_Hand

local function bildir(metin, tur)
    lib.notify({ title = 'Drone', description = metin, type = tur or 'inform' })
end

local function lerp(a, b, t) return a + (b - a) * t end

local function modUygula(mod)
    SetNightvision(mod == 'gece')
    SetSeethrough(mod == 'termal')
end

local function kumandaAl(tur)
    local ped = PlayerPedId()
    local model = joaat(Config.Turler[tur].kumandaModel)
    local prop
    if IsModelInCdimage(model) and lib.requestModel(model, 5000) then
        local c = GetEntityCoords(ped)
        prop = CreateObjectNoOffset(model, c.x, c.y, c.z, true, true, false)
        SetEntityCollision(prop, false, false)
        AttachEntityToEntity(prop, ped, GetPedBoneIndex(ped, KUMANDA_KEMIK), 0.0, 0.0, 0.03, 0.0, 0.0, 0.0,
            true, true, false, true, 1, true)
        SetModelAsNoLongerNeeded(model)
    end
    lib.requestAnimDict(KUMANDA_ANIM.dict, 5000)
    TaskPlayAnim(ped, KUMANDA_ANIM.dict, KUMANDA_ANIM.clip, 3.0, 3.0, -1, 49, 0.0, false, false, false)
    return prop
end

local NEDEN_MESAJ = {
    cikis = 'Bağlantı kapatıldı, drone iniyor',
    pil = 'Pil bitti, drone düşüyor',
    menzil = 'Sinyal kesildi, drone iniyor',
    pilot = 'Bağlantı koptu, drone iniyor',
    kontrol = "Drone'un kontrolü kaybedildi",
}

local function ucusuBitir(neden)
    local u = ucus
    if not u then return end
    ucus = nil
    local ped = PlayerPedId()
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
    if DoesEntityExist(u.drone) then SetEntityVelocity(u.drone, 0.0, 0.0, 0.0) end
    TriggerServerEvent('enddrone:durum', u.netId, u.pil, false, false)
    if neden and NEDEN_MESAJ[neden] then bildir(NEDEN_MESAJ[neden], neden == 'cikis' and 'inform' or 'error') end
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

local function ucusDongusu()
    local u = ucus
    local t = Config.Turler[u.tur]
    local ped = PlayerPedId()
    local sonDurum, sonEkran, kontrolsuzDan = 0, 0, nil

    while ucus == u do
        local dt = GetFrameTime()
        DisableAllControlActions(0)
        EnableControlAction(0, KONUSMA, true)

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
        if IsDisabledControlJustPressed(0, TUS.cikis) then return ucusuBitir('cikis') end

        -- Hareket
        local girdi = {
            ileri = (IsDisabledControlPressed(0, TUS.ileri) and 1 or 0) - (IsDisabledControlPressed(0, TUS.geri) and 1 or 0),
            sag = (IsDisabledControlPressed(0, TUS.sag) and 1 or 0) - (IsDisabledControlPressed(0, TUS.sol) and 1 or 0),
            yukari = (IsDisabledControlPressed(0, TUS.yukari) and 1 or 0) - (IsDisabledControlPressed(0, TUS.asagi) and 1 or 0),
        }
        local hedef = Hesap.Hiz(girdi, u.yaw, t.hiz)
        local yukseklik = GetEntityHeightAboveGround(u.drone)
        hedef.z = Hesap.DikeySinirla(hedef.z, yukseklik, t.azamiYukseklik)
        local k = math.min(1.0, dt * 3.0)
        u.hiz.x, u.hiz.y, u.hiz.z = lerp(u.hiz.x, hedef.x, k), lerp(u.hiz.y, hedef.y, k), lerp(u.hiz.z, hedef.z, k)
        SetEntityRotation(u.drone, 0.0, 0.0, u.yaw, 2, true)
        SetEntityVelocity(u.drone, u.hiz.x, u.hiz.y, u.hiz.z)
        SetCamRot(u.kamera, u.egim, 0.0, u.yaw, 2)
        SetCamFov(u.kamera, 60.0 / u.zoom)
        SetFocusEntity(u.drone)

        -- Pil, sinyal
        u.pil = Hesap.PilAzalt(u.pil, dt, t.pilDakika)
        local dc = GetEntityCoords(u.drone)
        local mesafe = #(dc - GetEntityCoords(ped))
        local sinyal = Hesap.Sinyal(mesafe, t.menzil)
        if sinyal < 0.3 then
            SetTimecycleModifier('CAMERA_secuirity_FUZZ')
            SetTimecycleModifierStrength(1.0 - sinyal / 0.3)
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
        if not IsEntityPlayingAnim(ped, KUMANDA_ANIM.dict, KUMANDA_ANIM.clip, 3) then
            TaskPlayAnim(ped, KUMANDA_ANIM.dict, KUMANDA_ANIM.clip, 3.0, 3.0, -1, 49, 0.0, false, false, false)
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
        prop = kumandaAl(tur), yaw = GetEntityHeading(drone), egim = -10.0, zoom = 1.0,
        modlar = Hesap.Modlar(t.yetenek), mod = 'normal', isik = false, hiz = { x = 0.0, y = 0.0, z = 0.0 },
    }
    SendNUIMessage({ action = 'ac', etiket = t.etiket, modlar = ucus.modlar, isikVar = t.yetenek.isik == true, zoomAzami = t.zoom })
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

AddEventHandler('onResourceStop', function(ad)
    if ad == GetCurrentResourceName() and ucus then ucusuBitir() end
end)
