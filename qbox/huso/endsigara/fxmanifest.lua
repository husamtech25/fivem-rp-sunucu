fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'endsigara'
author 'Endcore RP'
description 'Sigara: paket açma, çakmakla yakma, içme animasyonu ve duman, stres azaltma'

shared_script '@ox_lib/init.lua'
client_script 'client.lua'
server_script 'server.lua'

ui_page 'html/index.html'
files { 'html/index.html' }

dependencies { 'ox_lib', 'ox_inventory' }
