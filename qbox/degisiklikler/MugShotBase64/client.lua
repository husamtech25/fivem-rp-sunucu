local id = 0
local MugshotsCache = {}
local Answers = {}

function GetMugShotBase64(Ped,Tasparent)
  if not Ped then return "" end
  id = id + 1

  -- [Huso] Yüksek çözünürlüklü kafa fotoğrafı (kimlik kartında bulanık olmasın); yoksa / olmazsa normal
  local Handle = RegisterPedheadshotHires and RegisterPedheadshotHires(Ped) or 0
  if not Handle or Handle == 0 then Handle = RegisterPedheadshot(Ped) end

  local timer = 3000
  while ((not Handle or not IsPedheadshotReady(Handle) or not IsPedheadshotValid(Handle)) and timer > 0) do
    Citizen.Wait(10)
    timer = timer - 10
  end

  local MugShotTxd = 'none'
  if (IsPedheadshotReady(Handle) and IsPedheadshotValid(Handle)) then
    MugshotsCache[id] = Handle
    MugShotTxd = GetPedheadshotTxdString(Handle)
  end

  SendNUIMessage({
    type = 'convert',
    pMugShotTxd = MugShotTxd,
    removeImageBackGround = Tasparent or false,
    id = id,
  })

  local p = promise.new()
  Answers[id] = p

  return Citizen.Await(p)
end
exports("GetMugShotBase64", GetMugShotBase64)

-- ================= [Huso] Yüksek çözünürlüklü kimlik fotoğrafı =================
-- Kamerayı kısa süre karakterin yüzüne çevirir, screencapture ile oyun görüntüsünü alır,
-- NUI'de yüz + omuz kesitini 336x426 JPEG yapar. Olmazsa eski GetMugShotBase64'e düşer.
local kirpCevap = {}
local kirpId = 0

RegisterNUICallback('endKirpSonuc', function(data, cb)
  cb(1)
  local p = kirpCevap[data.id]
  if p then kirpCevap[data.id] = nil; p:resolve(data.veri or '') end
end)

local function ekranGoruntusu()
  if GetResourceState('screencapture') ~= 'started' then return nil end
  local p = promise.new()
  exports.screencapture:requestScreenshot({ encoding = 'jpg', quality = 0.95, maxWidth = 1920, maxHeight = 1200 }, function(veri)
    p:resolve(veri)
  end)
  SetTimeout(4000, function() if p.state == 0 then p:resolve(nil) end end)
  return Citizen.Await(p)
end

function GetMugShotHD(Ped)
  Ped = Ped or PlayerPedId()
  if not DoesEntityExist(Ped) or GetResourceState('screencapture') ~= 'started' then
    return GetMugShotBase64(Ped, false)
  end

  -- Kafanın önüne kamera (karakterin baktığı yönde, ~1 m)
  local kafa = GetPedBoneCoords(Ped, 31086, 0.0, 0.0, 0.0)          -- SKEL_Head
  local ileri = GetEntityForwardVector(Ped)
  local kamPos = kafa + ileri * 1.05 + vector3(0.0, 0.0, 0.02)
  local hedef = kafa - vector3(0.0, 0.0, 0.07)                       -- biraz aşağı: omuzlar da girsin

  local radarAcik = not IsRadarHidden()
  DisplayRadar(false)
  local kam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', kamPos.x, kamPos.y, kamPos.z, 0.0, 0.0, 0.0, 30.0, false, 0)
  PointCamAtCoord(kam, hedef.x, hedef.y, hedef.z)
  SetCamActive(kam, true)
  RenderScriptCams(true, false, 0, true, true)
  Wait(450)   -- görüntü otursun

  local resim = ekranGoruntusu()

  RenderScriptCams(false, false, 0, true, true)
  DestroyCam(kam, false)
  if radarAcik then DisplayRadar(true) end

  if type(resim) ~= 'string' or not resim:find('^data:image/') then
    return GetMugShotBase64(Ped, false)
  end

  kirpId = kirpId + 1
  local p = promise.new()
  kirpCevap[kirpId] = p
  SendNUIMessage({ type = 'endKirp', id = kirpId, resim = resim, oran = 0.78, en = 0.79, cikisEn = 336 })
  SetTimeout(4000, function() if p.state == 0 then kirpCevap[kirpId] = nil; p:resolve('') end end)
  local sonuc = Citizen.Await(p)
  if type(sonuc) ~= 'string' or sonuc == '' then
    return GetMugShotBase64(Ped, false)
  end
  return sonuc
end
exports("GetMugShotHD", GetMugShotHD)

RegisterNUICallback('Answer', function(data)
  if MugshotsCache[data.Id] then
    UnregisterPedheadshot(MugshotsCache[data.Id])
    MugshotsCache[data.Id] = nil
  end
  Answers[data.Id]:resolve(data.Answer)
  Answers[data.Id] = nil
end)

AddEventHandler('onResourceStop', function(resourceName)
  if (GetCurrentResourceName() ~= resourceName) then
    return
  end
  for k,v in pairs(MugshotsCache) do
    UnregisterPedheadshot(v)
  end
  MugshotsCache = {}
  id = 0
end)

RegisterCommand("base64mugshotNormal",function(source,args,rawCommand)
  print(GetMugShotBase64(GetPlayerPed(-1),false))
end,false)

RegisterCommand("base64mugshotTrasParent",function(source,args,rawCommand)
  print(GetMugShotBase64(GetPlayerPed(-1),true))
end,false)