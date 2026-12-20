fx_version 'cerulean'
game 'gta5'

name 'enddrone_modeller'
author 'Endcore RP'
description 'enddrone modelleri (drone, pervane, kumanda). Kod enddrone resource\'unda.'

-- Modeller stream/ klasorunden otomatik yuklenir; ytyp modellerin oyundaki tanimidir.
-- ONEMLI: Bu resource oyuncular oyundayken yeniden baslatilmamali. Modeller sahnedeyken ytyp
-- kaldirilirsa GTA coker. Kod degisikliklerinde sadece 'restart enddrone' yeterli.
data_file 'DLC_ITYP_REQUEST' 'stream/huso_drones.ytyp'
