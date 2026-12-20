fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'enddrone'
author 'Endcore RP'
description 'Drone sistemi: Mikro Keşif, Taktik Devriye, Ağır Taktik + kumanda ve yedek batarya.'

-- Modeller ayri resource'ta: enddrone_modeller. Boylece bu resource oyuncular oyundayken
-- 'restart enddrone' ile guvenle yeniden baslatilabilir (ytyp kaldirilmaz, oyun cokmez).

shared_scripts { '@ox_lib/init.lua', 'config.lua', 'shared/hesap.lua' }
client_scripts { 'client/yer.lua', 'client/ucus.lua' }
server_script 'server/main.lua'

ui_page 'html/index.html'
files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

dependencies { 'enddrone_modeller', 'ox_lib', 'ox_inventory', 'ox_target', 'qbx_core' }
