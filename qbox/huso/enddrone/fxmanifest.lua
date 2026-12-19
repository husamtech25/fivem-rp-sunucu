fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'enddrone'
author 'Endcore RP'
description 'Drone sistemi: Mikro Keşif, Taktik Devriye, Ağır Taktik + kumanda ve yedek batarya.'

-- Modeller stream/ klasorunden otomatik yuklenir; ytyp modellerin oyundaki tanimidir.
data_file 'DLC_ITYP_REQUEST' 'stream/huso_drones.ytyp'

shared_scripts { '@ox_lib/init.lua', 'config.lua', 'shared/hesap.lua' }
client_scripts { 'client/yer.lua', 'client/ucus.lua' }
server_script 'server/main.lua'

ui_page 'html/index.html'
files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

dependencies { 'ox_lib', 'ox_inventory', 'ox_target', 'qbx_core' }
