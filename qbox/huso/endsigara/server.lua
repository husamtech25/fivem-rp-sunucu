-- Endcore RP · sigara: paketi açma (sunucu kontrol eder)

local PAKET_ADET = 20

RegisterNetEvent('endsigara:paketAc', function(slot)
    local src = source
    local ox = exports.ox_inventory

    -- Önce kullanılan slot, olmazsa envanterdeki ilk paket
    local esya = tonumber(slot) and ox:GetSlot(src, tonumber(slot))
    if not esya or esya.name ~= 'sigara_paketi' then
        local bulunan = ox:Search(src, 'slots', 'sigara_paketi')
        esya = bulunan and bulunan[1]
    end
    if not esya then return end

    if not ox:CanCarryItem(src, 'sigara', PAKET_ADET) then
        return TriggerClientEvent('ox_lib:notify', src, { description = 'Çantanda sigaralar için yer yok.', type = 'error' })
    end
    if ox:RemoveItem(src, 'sigara_paketi', 1, nil, esya.slot) then
        ox:AddItem(src, 'sigara', PAKET_ADET)
        TriggerClientEvent('ox_lib:notify', src, { description = ('Paketi açtın: %d sigara.'):format(PAKET_ADET), type = 'success' })
    end
end)
