local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

-- Создаем/подключаем хранилище данных бана
local BanStore = DataStoreService:GetDataStore("GlobalBanHub_v1")

-- Укажите UserId игроков, у которых есть доступ к командам бана (Ваш UserId и ваших админов)
local Admins = {
    [12345678] = true, -- Замените на ваш UserId
}

-- Функция проверки наличия прав админа
local function isAdmin(player)
    return Admins[player.UserId] == true
end

-- Функция бана игрока по UserId
local function banUser(userIdToBan, reason, bannerName)
    reason = reason or "Причина не указана"
    bannerName = bannerName or "Система"
    
    local banData = {
        Banned = true,
        Reason = reason,
        Banner = bannerName,
        Timestamp = os.time()
    }
    
    -- Сохраняем данные бана в DataStore
    local success, err = pcall(function()
        BanStore:SetAsync(tostring(userIdToBan), banData)
    end)
    
    if success then
        print("[BanHub]: Игрок с UserId " .. userIdToBan .. " забанен.")
        
        -- Если игрок сейчас на сервере — кикаем его
        local targetPlayer = Players:GetPlayerByUserId(userIdToBan)
        if targetPlayer then
            targetPlayer:Kick("\n[Вы забанены]\nПричина: " .. reason .. "\nАдминистратор: " .. bannerName)
        end
        return true
    else
        warn("[BanHub Error]: Не удалось забанить: " .. tostring(err))
        return false
    end
end

-- Функция разбана игрока по UserId
local function unbanUser(userIdToUnban)
    local success, err = pcall(function()
        BanStore:RemoveAsync(tostring(userIdToUnban))
    end)
    
    if success then
        print("[BanHub]: Игрок с UserId " .. userIdToUnban .. " разбанен.")
        return true
    else
        warn("[BanHub Error]: Не удалось разбанить: " .. tostring(err))
        return false
    end
end

-- Проверка игрока при входе на сервер
Players.PlayerAdded:Connect(function(player)
    local userIdKey = tostring(player.UserId)
    
    local success, banData = pcall(function()
        return BanStore:GetAsync(userIdKey)
    end)
    
    if success and banData and banData.Banned then
        -- Кикаем забаненного игрока при подключении
        player:Kick("\n[Вы забанены]\nПричина: " .. (banData.Reason or "Без причины") .. "\nЗабанил: " .. (banData.Banner or "Admin"))
        return
    end

    -- Обработка команд бана из чата для Администраторов
    player.Chatted:Connect(function(message)
        if not isAdmin(player) then return end
        
        local args = string.split(message, " ")
        local command = args[1]:lower()
        
        -- Команда: !ban [Ник_или_UserId] [Причина...]
        if command == "!ban" and args[2] then
            local targetInput = args[2]
            local reason = table.concat(args, " ", 3)
            if reason == "" then reason = "Причина не указана" end
            
            local targetUserId = tonumber(targetInput)
            
            -- Если передан никнейм вместо UserId, пытаемся получить UserId по имени
            if not targetUserId then
                local successGetId, fetchedId = pcall(function()
                    return Players:GetUserIdFromNameAsync(targetInput)
                end)
                if successGetId then
                    targetUserId = fetchedId
                end
            end
            
            if targetUserId then
                banUser(targetUserId, reason, player.Name)
            else
                print("[BanHub]: Игрок не найден.")
            end
            
        -- Команда: !unban [UserId_или_Ник]
        elseif command == "!unban" and args[2] then
            local targetInput = args[2]
            local targetUserId = tonumber(targetInput)
            
            if not targetUserId then
                local successGetId, fetchedId = pcall(function()
                    return Players:GetUserIdFromNameAsync(targetInput)
                end)
                if successGetId then
                    targetUserId = fetchedId
                end
            end
            
            if targetUserId then
                unbanUser(targetUserId)
            end
        end
    end)
end)
