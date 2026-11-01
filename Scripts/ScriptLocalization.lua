LOCALIZATION_TAGS = {
    -- Permission messages
    NoPermission = 1,
    AllPermissionsGranted = 2,
    AllPermissionsRevoked = 3,
    PermissionGranted = 4,
    PermissionRevoked = 5,
    PermissionHostCommand = 6,

    -- Time messages
    TimeOfDaySet = 7,
    TimeProgressEnabled = 8,
    TimeProgressDisabled = 9
}

local LOCALIZATION_TABLE = {
    [LOCALIZATION_TAGS.NoPermission] = {
        English = "#ff0000ERROR#ffffff: You do not have permission to use that command",
        Russian = "#ff0000ОШИБКА#ffffff: У Вас нет разрешения на использование этой команды"
    },
    [LOCALIZATION_TAGS.AllPermissionsGranted] = {
        English = "You have been granted permission to all the commands!",
        Russian = "Вам предоставили доступ ко всем командам!"
    },
    [LOCALIZATION_TAGS.AllPermissionsRevoked] = {
        English = "Your command permissions have been revoked",
        Russian = "У Вас забрали права на использование всех команд"
    },
    [LOCALIZATION_TAGS.PermissionGranted] = {
        English = "You have been granted permission to use #ffff00%s#ffffff command",
        Russian = "Вам разрешили пользоваться командой #ffff00%s#ffffff"
    },
    [LOCALIZATION_TAGS.PermissionRevoked] = {
        English = "Permission to use #ffff00%s#ffffff revoked",
        Russian = "Разрешение на использование #ffff00%s#ffffff отозвано"
    },
    [LOCALIZATION_TAGS.PermissionHostCommand] = {
        English = "You cannot give out permissions to host-only commands",
        Russian = "Вы не можете выдавать разрешения на команды для хоста"
    },
    [LOCALIZATION_TAGS.TimeOfDaySet] = {
        English = "Time of day set to #ffff00%0.3f#ffffff",
        Russian = "Установлено новое время: #ffff00%0.3f#ffffff"
    },
    [LOCALIZATION_TAGS.TimeProgressEnabled] = {
        English = "Time progress is enabled",
        Russian = "Прогрессия времени включена"
    },
    [LOCALIZATION_TAGS.TimeProgressDisabled] = {
        English = "Time progress is disabled",
        Russian = "Прогрессия времени выключена"
    }
}

---@param tag integer
---@param formatTags any[]
function PVPLocalizationGetMessageFromTag(tag, formatTags)
    local tagData = LOCALIZATION_TABLE[tag]
    if tagData == nil then return end

    local originalMsg = tagData[sm.gui.getCurrentLanguage()]
    if originalMsg == nil then
        originalMsg = tagData["English"] -- We fall back to English if the translation for the current language couldn't be found
        if originalMsg == nil then
            return
        end
    end

    if formatTags ~= nil then
        local formatTagsTable = formatTags
        if type(formatTagsTable) ~= "table" then
            formatTagsTable = { formatTagsTable }
        end

        local success, result = pcall(string.format, originalMsg, unpack(formatTagsTable))
        if not success then return end

        return result
    else
        return originalMsg
    end
end