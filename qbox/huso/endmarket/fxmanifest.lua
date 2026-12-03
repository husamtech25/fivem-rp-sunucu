fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'endmarket'
author 'Endcore RP'
description 'Market ve tekel: kategoriler, sepet, nakit / kart ödeme, fiş. Kasada [E].'

shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_script 'client.lua'
server_script 'server.lua'

ui_page 'html/index.html'
files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

dependencies { 'ox_lib', 'ox_inventory', 'qbx_core' }
