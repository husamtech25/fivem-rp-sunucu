fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'endkart'
author 'Endcore RP'
description 'Fiziksel banka kartı: bankadan çıkarılır, 4 haneli şifre, 3 yanlış şifrede bloke. Market kart ödemesi bunu kullanır.'

shared_script '@ox_lib/init.lua'
client_script 'client.lua'
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }

dependencies { 'ox_lib', 'ox_inventory', 'oxmysql', 'qbx_core' }
