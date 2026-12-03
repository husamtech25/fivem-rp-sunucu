-- Endcore RP · market ayarları
-- Fiyatlar SADECE burada; arayüz fiyat gönderemez, sunucu hep buradan hesaplar.

Config = {}

Config.KDV = 0.20            -- fişte "KDV dahil" olarak gösterilir (fiyatlara eklenmez)
Config.MaksAdet = 50         -- bir üründen tek seferde en fazla
Config.KasaMesafe = 2.0      -- kasaya bu kadar yaklaşınca [E]

-- Kategoriler (sıra ve ikon)
Config.Kategoriler = {
    { id = 'yiyecek',    ad = 'Yiyecek',    ikon = 'fa-solid fa-burger' },
    { id = 'icecek',     ad = 'İçecek',     ikon = 'fa-solid fa-mug-hot' },
    { id = 'alkol',      ad = 'Alkol',      ikon = 'fa-solid fa-wine-bottle' },
    { id = 'saglik',     ad = 'Sağlık',     ikon = 'fa-solid fa-kit-medical' },
    { id = 'elektronik', ad = 'Elektronik', ikon = 'fa-solid fa-mobile-screen' },
    { id = 'tutun',      ad = 'Tütün',      ikon = 'fa-solid fa-smoking' },
    { id = 'arac',       ad = 'Araç',       ikon = 'fa-solid fa-car' },
    { id = 'diger',      ad = 'Diğer',      ikon = 'fa-solid fa-box' },
}

-- Ürünler: eşya adı = { ad (Türkçe), fiyat, kategori }
Config.Urunler = {
    sandwich    = { ad = 'Sandviç',          fiyat = 12,  kategori = 'yiyecek' },
    burger      = { ad = 'Hamburger',        fiyat = 15,  kategori = 'yiyecek' },
    water       = { ad = 'Su',               fiyat = 5,   kategori = 'icecek' },
    sprunk      = { ad = 'Sprunk',           fiyat = 8,   kategori = 'icecek' },
    coffee      = { ad = 'Kahve',            fiyat = 10,  kategori = 'icecek' },
    grapejuice  = { ad = 'Üzüm suyu',        fiyat = 9,   kategori = 'icecek' },
    beer        = { ad = 'Bira',             fiyat = 15,  kategori = 'alkol' },
    wine        = { ad = 'Şarap',            fiyat = 40,  kategori = 'alkol' },
    vodka       = { ad = 'Votka',            fiyat = 60,  kategori = 'alkol' },
    whiskey     = { ad = 'Viski',            fiyat = 75,  kategori = 'alkol' },
    bandage     = { ad = 'Bandaj',           fiyat = 35,  kategori = 'saglik' },
    painkillers = { ad = 'Ağrı kesici',      fiyat = 60,  kategori = 'saglik' },
    phone       = { ad = 'Telefon',          fiyat = 450, kategori = 'elektronik' },
    radio       = { ad = 'Telsiz',           fiyat = 300, kategori = 'elektronik' },
    binoculars  = { ad = 'Dürbün',           fiyat = 250, kategori = 'elektronik' },
    jerry_can   = { ad = 'Benzin bidonu',    fiyat = 120, kategori = 'arac' },
    cleaningkit = { ad = 'Temizlik kiti',    fiyat = 80,  kategori = 'arac' },
    repairkit   = { ad = 'Tamir kiti',       fiyat = 400, kategori = 'arac' },
    sigara_paketi = { ad = 'Sigara paketi (20)', fiyat = 25, kategori = 'tutun', resim = 'cigarettes_redwood' },
    lighter     = { ad = 'Çakmak',           fiyat = 5,   kategori = 'tutun' },
    cuzdan      = { ad = 'Cüzdan',           fiyat = 40,  kategori = 'diger' },
    stickynote  = { ad = 'Yapışkan not',     fiyat = 3,   kategori = 'diger' },
    paperbag    = { ad = 'Kağıt poşet',      fiyat = 2,   kategori = 'diger' },
}

-- Dükkânlar: kasalar = [E] noktaları (ox_inventory'deki eski kasa konumları)
Config.Dukkanlar = {
    market = {
        ad = '24/7 Market',
        blip = { sprite = 59, renk = 69, olcek = 0.8, ad = 'Market' },
        urunler = { 'sandwich', 'burger', 'water', 'sprunk', 'coffee', 'grapejuice', 'beer', 'bandage', 'painkillers',
                    'phone', 'radio', 'binoculars', 'jerry_can', 'cleaningkit', 'repairkit', 'sigara_paketi', 'lighter', 'cuzdan', 'stickynote', 'paperbag' },
        kasalar = {
            vec3(25.06, -1347.32, 29.5), vec3(-3039.18, 585.13, 7.91), vec3(-3242.2, 1000.58, 12.83),
            vec3(1728.39, 6414.95, 35.04), vec3(1698.37, 4923.43, 42.06), vec3(1960.54, 3740.28, 32.34),
            vec3(548.5, 2671.25, 42.16), vec3(2678.29, 3279.94, 55.24), vec3(2557.19, 381.4, 108.62),
            vec3(373.13, 326.29, 103.57),
        },
    },
    tekel = {
        ad = 'Tekel Bayii',
        blip = { sprite = 93, renk = 69, olcek = 0.8, ad = 'Tekel' },
        urunler = { 'water', 'sprunk', 'coffee', 'grapejuice', 'beer', 'wine', 'vodka', 'whiskey', 'sandwich', 'sigara_paketi', 'lighter', 'paperbag' },
        kasalar = {
            vec3(1134.9, -982.34, 46.41), vec3(-1222.33, -907.82, 12.43), vec3(-1486.67, -378.46, 40.26),
            vec3(-2967.0, 390.9, 15.14), vec3(1165.95, 2710.20, 38.26), vec3(1393.0, 3605.95, 35.11),
        },
    },
}
