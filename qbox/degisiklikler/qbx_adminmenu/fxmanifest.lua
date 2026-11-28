fx_version 'cerulean'
game 'gta5'

description 'qbx_adminmenu'
repository 'https://github.com/Qbox-project/qbx_adminmenu'
version '0.1.0'

ox_lib 'locale'

shared_scripts {
    '@ox_lib/init.lua',
    '@qbx_core/modules/lib.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/*.lua',
}

client_scripts {
    'client/*.lua',
}

ui_page 'html/index.html' -- [Huso] Endcore admin arayüzü (client/aaa_arayuz.lua)

files {
    'locales/*.json',
    'html/index.html',
    'html/admin.css',
    'html/admin.js',
}

lua54 'yes'
use_experimental_fxv2_oal 'yes'
