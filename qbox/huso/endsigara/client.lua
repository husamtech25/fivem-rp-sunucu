-- Endcore RP · sigara: yak, elinde tut, tuşlarla kullan
--   E  nefes çek   (elde: el ağza gider; ağızda: doğrudan)
--   G  ağza al / ele al
--   X  sigarayı at
-- Sigara elindeyken yürüyebilir, koşabilir, araç kullanabilirsin.
-- Her nefes stresi biraz düşürür (toplam, sigara bitince / atınca sunucuya gider).

local NEFES = 12             -- bir sigaradaki nefes sayısı
local YANMA = 4 * 60000      -- nefes çekmesen de bu kadar sürede yanıp biter
local NEFES_STRES = 1        -- her nefeste düşen stres
local CEK_DUMAN_ORAN = 0.55  -- nefes animasyonunun neresinde ağızdan duman çıksın (0-1)

local TUS_CEK, TUS_AGIZ, TUS_AT = 38, 47, 73   -- E, G, X

local sigara = nil   -- { prop, agizda, kalan, bitis, stres, mesgul, duman }

local ANIM = {
    yak   = { 'amb@world_human_smoking@male@male_a@enter', 'enter' },
    tut   = { 'amb@world_human_smoking@male@male_a@base', 'base' },
    cek   = { 'amb@world_human_aa_smoke@male@idle_a', 'idle_c' },   -- sağ el ağza (emote "smoke2")
    at    = { 'amb@world_human_smoking@male@male_a@exit', 'exit' },
}

-- Pozisyonlar (emote menüsündeki ayarlar)
local EL   = { kemik = 28422, poz = vec3(0.0, 0.0, 0.0),        don = vec3(0.0, 0.0, 0.0) }
local AGIZ = { kemik = 47419, poz = vec3(0.015, -0.009, 0.003), don = vec3(55.0, 0.0, 110.0) }

local function bildir(yazi, tur)
    lib.notify({ description = yazi, type = tur or 'inform' })
end

local function animOynat(a, bayrak, sure)
    if not DoesAnimDictExist(a[1]) then return end   -- animasyon yoksa sessizce geç
    lib.requestAnimDict(a[1])
    TaskPlayAnim(cache.ped, a[1], a[2], 4.0, 4.0, sure or -1, bayrak, 0.0, false, false, false)
end

local function animDurdur(a)
    StopAnimTask(cache.ped, a[1], a[2], 2.0)
end

local function yerlestir(nerede)
    local ped = cache.ped
    DetachEntity(sigara.prop, true, false)
    AttachEntityToEntity(sigara.prop, ped, GetPedBoneIndex(ped, nerede.kemik),
        nerede.poz.x, nerede.poz.y, nerede.poz.z, nerede.don.x, nerede.don.y, nerede.don.z,
        true, true, false, true, 1, true)
end

-- Sağ altta küçük, yarı şeffaf tuş ipucu (html/index.html); araçta hız göstergesinin üstüne çıkar
local function ipucu()
    if not sigara then return SendNUIMessage({ action = 'sigaraIpucu', goster = false }) end
    SendNUIMessage({
        action = 'sigaraIpucu', goster = true,
        agizda = sigara.agizda, kalan = sigara.kalan, toplam = NEFES,
        aracta = cache.vehicle ~= nil,
    })
end
lib.onCache('vehicle', function() SetTimeout(0, ipucu) end)

-- Yanan uçta ince duman
local function ucDumani()
    lib.requestNamedPtfxAsset('core')
    UseParticleFxAssetNextCall('core')
    sigara.duman = StartNetworkedParticleFxLoopedOnEntity('ent_anim_cig_smoke', sigara.prop, -0.07, 0.0, 0.0, 0.0, 0.0, 0.0, 0.6, false, false, false)
end

-- Ağızdan duman üfleme
local function nefesVer()
    lib.requestNamedPtfxAsset('core')
    UseParticleFxAssetNextCall('core')
    StartNetworkedParticleFxNonLoopedOnPedBone('ent_anim_cig_exhale_mth', cache.ped, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 20279, 1.0, false, false, false)
end

local function birak(neden)
    if not sigara then return end
    local s = sigara
    sigara = nil
    SendNUIMessage({ action = 'sigaraIpucu', goster = false })
    if s.duman then StopParticleFxLooped(s.duman, false) end
    animDurdur(ANIM.tut)
    animDurdur(ANIM.cek)

    if DoesEntityExist(s.prop) then
        -- yere düşsün, birkaç saniye sonra silinsin
        DetachEntity(s.prop, true, true)
        SetEntityCollision(s.prop, true, true)
        ApplyForceToEntity(s.prop, 1, 0.0, 0.6, 0.2, 0.0, 0.0, 0.0, 0, true, true, true, false, true)
        SetTimeout(8000, function() if DoesEntityExist(s.prop) then DeleteEntity(s.prop) end end)
    end

    if s.stres > 0 then TriggerServerEvent('hud:server:RelieveStress', s.stres) end
    if neden then bildir(neden, 'inform') end
end

local function nefesCek()
    if not sigara or sigara.mesgul then return end
    sigara.mesgul = true
    local s = sigara
    CreateThread(function()
        if not s.agizda then
            -- sağ elle (sigaranın durduğu el) ağza götürür; animasyon süresine göre duman zamanlanır
            animDurdur(ANIM.tut)
            lib.requestAnimDict(ANIM.cek[1])
            local sure = math.floor((GetAnimDuration(ANIM.cek[1], ANIM.cek[2]) or 5.0) * 1000)
            if sure < 1500 or sure > 15000 then sure = 5000 end
            animOynat(ANIM.cek, 49, sure)
            Wait(math.floor(sure * CEK_DUMAN_ORAN))
            if sigara ~= s then return end
            nefesVer()
            s.kalan = s.kalan - 1
            s.stres = s.stres + NEFES_STRES
            Wait(sure - math.floor(sure * CEK_DUMAN_ORAN))
            if sigara ~= s then return end
            animOynat(ANIM.tut, 49)
            s.mesgul = false
            ipucu()
            if s.kalan <= 0 then birak('Sigaran bitti.') end
            return
        else
            Wait(900)
        end
        if sigara ~= s then return end
        nefesVer()
        s.kalan = s.kalan - 1
        s.stres = s.stres + NEFES_STRES
        Wait(s.agizda and 400 or 1500)
        if sigara ~= s then return end
        if not s.agizda then animOynat(ANIM.tut, 49) end
        s.mesgul = false
        ipucu()
        if s.kalan <= 0 then birak('Sigaran bitti.') end
    end)
end

-- G: el ağza gider, sigarayı ağza bırakır / ağızdan alır
local function agizEl()
    if not sigara or sigara.mesgul then return end
    sigara.mesgul = true
    local s = sigara
    CreateThread(function()
        animDurdur(ANIM.tut)
        lib.requestAnimDict(ANIM.cek[1])
        local sure = math.floor((GetAnimDuration(ANIM.cek[1], ANIM.cek[2]) or 5.0) * 1000)
        if sure < 1500 or sure > 15000 then sure = 5000 end
        local degis = math.floor(sure * 0.5)          -- el ağızdayken değiştir
        animOynat(ANIM.cek, 49, degis + 700)
        Wait(degis)
        if sigara ~= s then return end
        s.agizda = not s.agizda
        yerlestir(s.agizda and AGIZ or EL)
        Wait(700)
        if sigara ~= s then return end
        animDurdur(ANIM.cek)
        if not s.agizda then animOynat(ANIM.tut, 49) end
        s.mesgul = false
        ipucu()
    end)
end

local function at()
    if not sigara or sigara.mesgul then return end
    sigara.mesgul = true
    if sigara.agizda then yerlestir(EL) end
    animDurdur(ANIM.tut)
    animOynat(ANIM.at, 48, 1800)
    Wait(1100)
    birak()
end

-- Yak ve eline al
local function yak()
    local ped = cache.ped
    local model = `prop_cs_ciggy_01`
    lib.requestModel(model)
    local prop = CreateObject(model, 0.0, 0.0, 0.0, true, true, false)
    SetModelAsNoLongerNeeded(model)
    SetEntityCollision(prop, false, false)

    sigara = { prop = prop, agizda = true, kalan = NEFES, bitis = GetGameTimer() + YANMA, stres = 0, mesgul = true }
    local s = sigara

    -- 1) Sigarayı ağzına alır (el ağza gider)
    yerlestir(EL)
    lib.requestAnimDict(ANIM.cek[1])
    local cekSure = math.floor((GetAnimDuration(ANIM.cek[1], ANIM.cek[2]) or 5.0) * 1000)
    if cekSure < 1500 or cekSure > 15000 then cekSure = 5000 end
    animOynat(ANIM.cek, 49, math.floor(cekSure * 0.5) + 300)
    Wait(math.floor(cekSure * 0.5))
    if sigara ~= s then return end
    yerlestir(AGIZ)
    Wait(300)

    -- 2) Çakmağı çıkarır, çakar, ucu yakar (GTA'nın sigara yakma hareketi)
    local cakmakModel = `p_cs_lighter_01`
    lib.requestModel(cakmakModel)
    local cakmak = CreateObject(cakmakModel, 0.0, 0.0, 0.0, true, true, false)
    SetModelAsNoLongerNeeded(cakmakModel)
    SetEntityCollision(cakmak, false, false)
    AttachEntityToEntity(cakmak, ped, GetPedBoneIndex(ped, 57005), 0.13, 0.03, -0.02, -90.0, 0.0, 0.0, true, true, false, true, 1, true)

    lib.requestAnimDict(ANIM.yak[1])
    local yakSure = math.floor((GetAnimDuration(ANIM.yak[1], ANIM.yak[2]) or 6.0) * 1000)
    if yakSure < 2000 or yakSure > 12000 then yakSure = 6000 end
    animOynat(ANIM.yak, 48, yakSure)

    Wait(math.floor(yakSure * 0.32))          -- çakmak ağza gelir
    if sigara ~= s then if DoesEntityExist(cakmak) then DeleteEntity(cakmak) end return end
    lib.requestNamedPtfxAsset('core')
    UseParticleFxAssetNextCall('core')
    local alev = StartNetworkedParticleFxLoopedOnEntity('ent_anim_lighter_flame', cakmak, 0.0, 0.0, 0.05, 0.0, 0.0, 0.0, 1.0, false, false, false)

    Wait(math.floor(yakSure * 0.22))          -- alev ucu tutuşturur
    if alev and alev ~= 0 then StopParticleFxLooped(alev, false) end
    if sigara ~= s then if DoesEntityExist(cakmak) then DeleteEntity(cakmak) end return end
    ucDumani()

    Wait(math.floor(yakSure * 0.2))           -- çakmak cebe gider
    if DoesEntityExist(cakmak) then DeleteEntity(cakmak) end
    Wait(yakSure - math.floor(yakSure * 0.74))
    if sigara ~= s then return end

    -- 3) İlk dumanı üfler, sigarayı eline alır
    nefesVer()
    sigara.agizda = false
    yerlestir(EL)
    animOynat(ANIM.tut, 49)
    sigara.mesgul = false
    ipucu()

    -- Elde tutarken tuşlar ve kontroller
    CreateThread(function()
        while sigara do
            Wait(0)
            DisableControlAction(0, TUS_CEK, true)
            DisableControlAction(0, TUS_AGIZ, true)
            DisableControlAction(0, TUS_AT, true)
            if IsDisabledControlJustPressed(0, TUS_CEK) then nefesCek() end
            if IsDisabledControlJustPressed(0, TUS_AGIZ) then agizEl() end
            if IsDisabledControlJustPressed(0, TUS_AT) then at() end

            local p = cache.ped
            if sigara and (IsEntityDead(p) or IsPedRagdoll(p) or IsPedSwimming(p) or IsPedFalling(p)) then
                birak('Sigaran düştü.')
            elseif sigara and GetGameTimer() > sigara.bitis then
                birak('Sigaran yanıp bitti.')
            elseif sigara and not sigara.agizda and not sigara.mesgul
                and not IsEntityPlayingAnim(p, ANIM.tut[1], ANIM.tut[2], 3) then
                animOynat(ANIM.tut, 49)   -- başka bir şey animasyonu bozduysa tutuşu geri al
            end
        end
    end)
end

-- Paketi aç (envanterden kullanınca)
exports('paketAc', function(_, slot)
    TriggerServerEvent('endsigara:paketAc', slot and slot.slot)
end)

-- Sigarayı kullan (envanterden)
exports('sigaraIc', function(data)
    if sigara then return bildir('Elinde zaten yanan bir sigara var.', 'error') end
    if IsEntityDead(cache.ped) or IsPedSwimming(cache.ped) or IsPedRagdoll(cache.ped) then return end
    if (exports.ox_inventory:Search('count', 'lighter') or 0) < 1 then
        return bildir('Yakmak için çakmak lazım.', 'error')
    end
    exports.ox_inventory:useItem(data, function(kullanildi)
        if kullanildi then CreateThread(yak) end
    end)
end)

AddEventHandler('onResourceStop', function(ad)
    if ad ~= GetCurrentResourceName() or not sigara then return end
    SendNUIMessage({ action = 'sigaraIpucu', goster = false })
    if sigara.duman then StopParticleFxLooped(sigara.duman, false) end
    if DoesEntityExist(sigara.prop) then DeleteEntity(sigara.prop) end
    ClearPedSecondaryTask(cache.ped)
end)
