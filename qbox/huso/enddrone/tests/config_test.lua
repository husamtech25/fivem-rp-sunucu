-- config.lua testleri. Calistir (enddrone klasorunde): lua5.4 tests/config_test.lua
function vec3(x, y, z) return { x = x, y = y, z = z } end
dofile('config.lua')

local sayac = 0
local function test(ad, fn)
    local ok, hata = pcall(fn)
    if not ok then error(('TEST DUSTU: %s\n  %s'):format(ad, hata), 0) end
    sayac = sayac + 1
end

local ZORUNLU = { 'esya', 'etiket', 'model', 'pervaneModel', 'kumandaModel', 'menzil', 'azamiYukseklik',
    'hiz', 'pilDakika', 'yetenek', 'zoom', 'kameraOfset', 'pervaneler' }

test('her turde zorunlu alanlar var', function()
    for _, tur in ipairs({ 'mikro', 'devriye', 'agir' }) do
        local t = Config.Turler[tur]
        assert(t, tur .. ' yok')
        for _, alan in ipairs(ZORUNLU) do
            assert(t[alan] ~= nil, tur .. '.' .. alan .. ' eksik')
        end
    end
end)
test('spec degerleri', function()
    local m, d, a = Config.Turler.mikro, Config.Turler.devriye, Config.Turler.agir
    assert(m.menzil == 180 and m.azamiYukseklik == 60 and m.hiz == 14 and m.pilDakika == 12 and m.zoom == 2)
    assert(d.menzil == 450 and d.azamiYukseklik == 180 and d.hiz == 20 and d.pilDakika == 25 and d.zoom == 6)
    assert(a.menzil == 850 and a.azamiYukseklik == 300 and a.hiz == 17 and a.pilDakika == 40 and a.zoom == 12)
end)
test('yetenekler', function()
    assert(Config.Turler.mikro.yetenek.gece == true and Config.Turler.mikro.yetenek.termal ~= true)
    assert(Config.Turler.devriye.yetenek.termal == true and Config.Turler.devriye.yetenek.isik ~= true)
    assert(Config.Turler.agir.yetenek.isik == true and Config.Turler.agir.isikOfset ~= nil)
end)
test('pervane sayilari', function()
    assert(#Config.Turler.mikro.pervaneler == 4 and #Config.Turler.devriye.pervaneler == 4)
    assert(#Config.Turler.agir.pervaneler == 6)
end)
test('modeller ve kumandalar', function()
    assert(Config.Turler.mikro.model == 'prop_huso_drone_micro')
    assert(Config.Turler.agir.pervaneModel == 'prop_huso_drone_heavy_rotor')
    assert(Config.Turler.mikro.kumandaModel == 'prop_huso_ctrl_micro')
    assert(Config.Turler.devriye.kumandaModel == 'prop_huso_ctrl_tactical')
end)
test('esya -> tur eslemesi', function()
    assert(Config.EsyaTur.drone_mikro == 'mikro' and Config.EsyaTur.drone_devriye == 'devriye')
    assert(Config.EsyaTur.drone_agir == 'agir' and Config.EsyaTur.drone_kumanda == nil)
end)
test('genel ayarlar', function()
    assert(Config.BaglanmaMesafesi == 10.0 and Config.ToplamaMesafesi == 3.0)
    assert(Config.PolisIsleri.police == true and Config.DurumAraligi == 2000)
    assert(Config.KumandaEsya == 'drone_kumanda' and Config.BataryaEsya == 'drone_batarya')
end)

test('kumanda tutusu ayari', function()
    local k = Config.KumandaTutus
    assert(k and type(k.kemik) == 'number' and k.ofset and k.donus, 'KumandaTutus eksik')
    assert(k.anim and type(k.anim.dict) == 'string' and type(k.anim.clip) == 'string', 'KumandaTutus.anim eksik')
end)

print(('TAMAM %d test'):format(sayac))
