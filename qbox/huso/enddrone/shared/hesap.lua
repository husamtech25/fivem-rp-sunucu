-- Drone hesaplari: FiveM native'i kullanmaz (konteynerde lua5.4 ile test edilir: tests/hesap_test.lua).
-- Vektorler {x=, y=, z=} tablosu olarak doner.
Hesap = {}

local function kirp(v, a, b)
    if v < a then return a end
    if v > b then return b end
    return v
end

--- Ucus suresince pil azalmasi. pilDakika: dolu pilin dakika cinsinden suresi.
function Hesap.PilAzalt(pil, saniye, pilDakika)
    return kirp(pil - saniye / (pilDakika * 60) * 100, 0, 100)
end

--- Sinyal gucu 0..1: menzilin %80'ine kadar tam, sonra menzile dogru dogrusal duser.
function Hesap.Sinyal(mesafe, menzil)
    local esik = menzil * 0.8
    if mesafe <= esik then return 1 end
    if mesafe >= menzil then return 0 end
    return 1 - (mesafe - esik) / (menzil - esik)
end

function Hesap.Koptu(mesafe, menzil)
    return mesafe > menzil
end

--- Girdiden dunya hizi. yaw: GTA heading (derece); ileri = (-sin h, cos h), sag = (cos h, sin h).
function Hesap.Hiz(girdi, yaw, azami)
    local ileri, sag = girdi.ileri or 0, girdi.sag or 0
    local uzunluk = math.sqrt(ileri * ileri + sag * sag)
    if uzunluk > 1 then
        ileri, sag = ileri / uzunluk, sag / uzunluk
    end
    local h = math.rad(yaw)
    local s, c = math.sin(h), math.cos(h)
    return {
        x = (-s * ileri + c * sag) * azami,
        y = (c * ileri + s * sag) * azami,
        z = (girdi.yukari or 0) * azami * 0.5,
    }
end

--- Azami yukseklikte yukari cikisi keser.
function Hesap.DikeySinirla(vz, yukseklik, azamiYukseklik)
    if yukseklik >= azamiYukseklik and vz > 0 then return 0 end
    return vz
end

function Hesap.Modlar(yetenek)
    local liste = { 'normal' }
    if yetenek.gece then liste[#liste + 1] = 'gece' end
    if yetenek.termal then liste[#liste + 1] = 'termal' end
    return liste
end

function Hesap.SonrakiMod(liste, mevcut)
    for i, m in ipairs(liste) do
        if m == mevcut then return liste[i % #liste + 1] end
    end
    return liste[1]
end

function Hesap.KalkabilirMi(pil)
    return pil > 0
end

--- Envanterdeki drone slotlarindan pili en dusuk olani (dolu olanlar haric). durability yoksa 100 sayilir.
function Hesap.EnDusukPil(slotlar)
    local enSlot, enPil = nil, 100
    for _, s in ipairs(slotlar) do
        local pil = s.durability or 100
        if pil < enPil then
            enSlot, enPil = s.slot, pil
        end
    end
    return enSlot
end

--- Drone zeminden belirgin yuksekte mi (yerde duran drone'a inis bekcisi dokunmasin).
function Hesap.InisGerekli(z, zeminZ)
    return z - zeminZ > 0.3
end

--- Inis: z'yi zemine dogru hiz*dt kadar indirir, zeminin altina gecmez. Doner: yeniZ, bitti
function Hesap.InisAdimi(z, zeminZ, dt, hiz)
    local yeni = z - hiz * dt
    if yeni <= zeminZ then return zeminZ, true end
    return yeni, false
end

--- Ucarken zemin korumasi. z: drone tabani (model tabani Z=0), zeminZ: altindaki zemin.
--- Doner: duzeltilmis dikey hiz, gerekirse drone'un tasinacagi z (zeminin altina dusmusse) ya da nil.
function Hesap.ZeminKoru(z, zeminZ, vz)
    if z < zeminZ then return math.max(0, vz), zeminZ end
    if z <= zeminZ + 0.1 and vz < 0 then return 0, nil end
    return vz, nil
end

--- Serbest dusus adimi (baglanti koptu / pil bitti). Doner: yeniZ, yeniVz, bitti (zemine carpti)
function Hesap.DususAdimi(z, vz, zeminZ, dt)
    local yeniVz = math.max(-30.0, vz - 9.81 * dt)
    local yeniZ = z + yeniVz * dt
    if yeniZ <= zeminZ then return zeminZ, 0, true end
    return yeniZ, yeniVz, false
end

--- Goruntu parazit gucu 0..1: sinyal %60'in ustunde yok, sifira indikce artar.
function Hesap.Parazit(sinyal)
    if sinyal >= 0.6 then return 0 end
    return math.min(1, (0.6 - sinyal) / 0.6)
end

local TURLER = { mikro = true, devriye = true, agir = true }

--- data.json kaydinin bicimi dogru mu (bozuk kayit sunucuyu cokertmesin).
function Hesap.KayitDogrula(k)
    if type(k) ~= 'table' then return false end
    if not TURLER[k.tur] then return false end
    if type(k.sahip) ~= 'string' or k.sahip == '' then return false end
    for _, alan in ipairs({ 'x', 'y', 'z', 'h' }) do
        if type(k[alan]) ~= 'number' then return false end
    end
    return type(k.pil) == 'number' and k.pil >= 0 and k.pil <= 100
end
