Config = {}

-- Drone turleri. Modeller stream/ klasorunde; +Y ileri, +Z yukari, inis takimi tabani Z = 0.
-- Pervane merkezleri ve kamera ofsetleri model donusum raporundan (drone-donusum/cikti/donusum_raporu.json).
Config.Turler = {
    mikro = {
        esya = 'drone_mikro',
        etiket = 'Mikro Keşif Drone',
        model = 'prop_huso_drone_micro',
        pervaneModel = 'prop_huso_drone_micro_rotor',
        kumandaModel = 'prop_huso_ctrl_micro',
        menzil = 180,           -- metre (pilota uzaklik)
        azamiYukseklik = 60,    -- metre (yerden)
        hiz = 14,               -- m/s
        pilDakika = 12,
        yetenek = { gece = true },
        zoom = 2,
        kameraOfset = vec3(0.0, 0.038, 0.0085),
        pervaneler = {
            vec3(-0.0465, 0.0465, 0.0291), vec3(0.0465, 0.0465, 0.0291),
            vec3(-0.0465, -0.0465, 0.0291), vec3(0.0465, -0.0465, 0.0291),
        },
    },
    devriye = {
        esya = 'drone_devriye',
        etiket = 'Taktik Devriye Drone',
        model = 'prop_huso_drone_patrol',
        pervaneModel = 'prop_huso_drone_patrol_rotor',
        kumandaModel = 'prop_huso_ctrl_tactical',
        menzil = 450,
        azamiYukseklik = 180,
        hiz = 20,
        pilDakika = 25,
        yetenek = { gece = true, termal = true },
        zoom = 6,
        kameraOfset = vec3(0.0, 0.133, 0.068),
        pervaneler = {
            vec3(-0.165, 0.165, 0.2019), vec3(0.165, 0.165, 0.2019),
            vec3(-0.165, -0.165, 0.2019), vec3(0.165, -0.165, 0.2019),
        },
    },
    agir = {
        esya = 'drone_agir',
        etiket = 'Ağır Taktik Drone',
        model = 'prop_huso_drone_heavy',
        pervaneModel = 'prop_huso_drone_heavy_rotor',
        kumandaModel = 'prop_huso_ctrl_tactical',
        menzil = 850,
        azamiYukseklik = 300,
        hiz = 17,
        pilDakika = 40,
        yetenek = { gece = true, termal = true, isik = true },
        zoom = 12,
        kameraOfset = vec3(0.0, 0.205, 0.152),
        isikOfset = vec3(-0.205, 0.094, 0.290),
        pervaneler = {
            vec3(0.475, 0.0, 0.4322), vec3(0.2375, 0.4114, 0.4322), vec3(-0.2375, 0.4114, 0.4322),
            vec3(-0.475, 0.0, 0.4322), vec3(-0.2375, -0.4114, 0.4322), vec3(0.2375, -0.4114, 0.4322),
        },
    },
}

-- Esya adi -> tur
Config.EsyaTur = {}
for tur, t in pairs(Config.Turler) do
    Config.EsyaTur[t.esya] = tur
end

Config.KumandaEsya = 'drone_kumanda'
Config.BataryaEsya = 'drone_batarya'

-- Pilotun kumandayi tutusu (iki elle onde, tablet pozu). Oyunda ekran goruntusuyle ince ayar buradan.
-- Kemik 0 = govde merkezi (eksenleri karakterle ayni: X sag, Y ileri, Z yukari). El kemigine takinca
-- kumanda bilege dik takiliyordu; animasyonda eller sabit oldugu icin govdeye takmak iki elin arasina oturtur.
Config.KumandaTutus = {
    kemik = 0,
    ofset = vec3(0.0, 0.33, 0.36),     -- 33 cm onde, 36 cm yukarida (oyunda dronetutus ile bulundu)
    donus = vec3(40.0, 0.0, 0.0),      -- ust yuzu (ekran) yuze dogru 40 derece egik
    -- Tablet pozu: eller gogus onunde, kumanda ikisinin arasinda. (Karakterin yamuk durmasi animasyondan
    -- degil, Ctrl ile acilan gizlilik modundandi; ucus kodu artik onu engelliyor.)
    anim = { dict = 'amb@code_human_in_bus_passenger_idles@female@tablet@base', clip = 'base' },
}

Config.BaglanmaMesafesi = 10.0  -- kumandayla baglanmak icin drone'a en fazla uzaklik
Config.ToplamaMesafesi = 3.0
Config.PolisIsleri = { police = true }  -- gorevdeyken baskasinin drone'una el koyabilir
Config.DurumAraligi = 2000      -- ms, pilotun sunucuya pil/durum bildirme araligi
