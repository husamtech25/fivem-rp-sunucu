fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'aracetkilesim'
author 'Endcore RP'
description 'Araç etkileşim paneli: dışarıdan Sol Alt (kapı, kaput, bagaj, bagaj deposu), içeriden O (cam, kapı, torpido)'

shared_script '@ox_lib/init.lua'
client_script 'client.lua'

ui_page 'html/index.html'
files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

dependencies { 'ox_lib', 'ox_target', 'ox_inventory' }
