LOCALIZATION_TAGS = {
    -- Permission messages
    NoPermission          = 1,
    AllPermissionsGranted = 2,
    AllPermissionsRevoked = 3,
    PermissionGranted     = 4,
    PermissionRevoked     = 5,
    PermissionHostCommand = 6,

    -- Time messages
    TimeOfDaySet         = 7,
    TimeProgressEnabled  = 8,
    TimeProgressDisabled = 9,

    -- Weather command
    WeatherSetTo = 10,

    -- Some generic error messages
    CommandNotAllowedOnSelf = 11,
    CommandNotAllowedOnHost = 12,
    
    -- Player management commands
    PlayerNotFound = 13,
    PlayerKicked = 14,
    PlayerBanned = 15,
    PlayerUnbanned = 16,
    PlayerFreeze = 17,
    PlayerUnfreeze = 18,

    -- World cleanup commands
    CleanupDynamicBodies = 19,
    Cleanup = 20,

    -- World cleanup confirmation dialogue
    CleanupGuiTitle = 21,
    CleanupGuiMessage = 22,
    CleanupGuiDynamicBodiesMessage = 23,

    -- Team management commands
    TeamCreated = 24,
    TeamDeleted = 25,
    TeamColorSet = 26,
    OnlyTeamLeaderOrHostCanAssignTeamColor = 27,
    TeamNotFound = 28,
    TeamAlreadyExists = 29,
    TeamLeaderAssigned = 30,
    TeamMemberAssigned = 31,
    OnlyTeamLeaderOrHostCanAssign = 32,
    MemberFromOtherTeamsNotAllowed = 33,

    SafeZoneNotFound = 34,
    SafeZoneCreated = 35,
    SafeZoneDeleted = 36,
    SafeZoneTeamAssigned = 37,
    SafeZoneDeleteAlreadyAssignedOnlyHostOrLeader = 38,
    SafeZoneDeleteOnlyHostOrLeader = 39,
    SafeZoneAssignAlreadyAssignedOnlyHostOrLeader = 40,
    SafeZoneAssignOnlyHostOrLeader = 41,
    SafeZoneCommandCanBeUsedOnlyByHostOrLeader = 42,

    -- Death messages
    DeathFromExplosion = 43,
    DeathFromShapeProjectile = 44,
    DeathFromPlayerProjectile = 45,
    DeathFromDrowning = 46,
    DeathFromBurning = 47,
    DeathFromFatigue = 48,
    DeathFromPoison = 49,
    DeathFromRadiation = 50,
    DeathFromImpact = 51,
    DeathFromFall = 52,
    DeathFromCollisionPlayer = 53,
    DeathFromCollision = 54,
    DeathFromUnknownCauses = 55,

    PVPEnabled = 56,
    PVPDisabled = 57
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
    },
    [LOCALIZATION_TAGS.WeatherSetTo] = {
        English = "Weather set to #ffff00%s#ffffff",
        Russian = "Установлена погода: #ffff00%s#ffffff",
        arg_replacer_English = function (argIdx, argValue)
            local args = { ["clear"] = "Clear", ["cloudy"] = "Cloudy", ["drizzle"] = "Drizzle", ["rain"] = "Rain", ["thunder"] = "Thunder" }
            return args[argValue]
        end,
        arg_replacer_Russian = function (argIdx, argValue)
            local args = { ["clear"] = "Ясно", ["cloudy"] = "Облачно", ["drizzle"] = "Мелкий дождь", ["rain"] = "Дождь", ["thunder"] = "Гроза" }
            return args[argValue]
        end
    },
    [LOCALIZATION_TAGS.CommandNotAllowedOnSelf] = {
        English = "You cannot use this command on yourself",
        Russian = "Вы не можете использовать эту команду на себе"
    },
    [LOCALIZATION_TAGS.CommandNotAllowedOnHost] = {
        English = "You cannot use this command on server host",
        Russian = "Вы не можете использовать эту команду на владельце сервера"
    },
    [LOCALIZATION_TAGS.PlayerNotFound] = {
        English = "#ff0000ERROR#ffffff: The specified player could not be found",
        Russian = "#ff0000ОШИБКА#ffffff: Не удалось найти выбранного игрока"
    },
    [LOCALIZATION_TAGS.PlayerKicked] = {
        English = "Player \"%s\" has been kicked",
        Russian = "Игрок \"%s\" был изгнан"
    },
    [LOCALIZATION_TAGS.PlayerBanned] = {
        English = "Player \"#ffff00%s#ffffff\" has been banned",
        Russian = "Игрок \"#ffff00%s#ffffff\" был заблокирован"
    },
    [LOCALIZATION_TAGS.PlayerUnbanned] = {
        English = "Player \"#ffff00%s#ffffff\" has been unbanned",
        Russian = "Игрок \"#ffff00%s#ffffff\" был разблокирован"
    },
    [LOCALIZATION_TAGS.PlayerFreeze] = {
        English = "Player \"#ffff00%s#ffffff\" has been frozen",
        Russian = "Игрок \"#ffff00%s#ffffff\" был заморожен"
    },
    [LOCALIZATION_TAGS.PlayerUnfreeze] = {
        English = "Player \"#ffff00%s#ffffff\" has been unfrozen",
        Russian = "Игрок \"#ffff00%s#ffffff\" был разморожен"
    },
    [LOCALIZATION_TAGS.CleanupDynamicBodies] = {
        English = "Player \"#ffff00%s#ffffff\" removed #ffff00%d#ffffff dynamic bodies",
        Russian = "Игрок \"#ffff00%s#ffffff\" удалил #ffff00%d#ffffff динамических объектов"
    },
    [LOCALIZATION_TAGS.Cleanup] = {
        English = "Player \"#ffff00%s#ffffff\" removed #ffff00%d#ffffff bodies",
        Russian = "Игрок \"#ffff00%s#ffffff\" удалил #ffff00%d#ffffff объектов"
    },
    [LOCALIZATION_TAGS.CleanupGuiTitle] = {
        English = "World Cleanup",
        Russian = "Чистка мира"
    },
    [LOCALIZATION_TAGS.CleanupGuiMessage] = {
        English = "Are you sure you want to remove all the creations?",
        Russian = "Вы действительно хотите удалить все постройки?"
    },
    [LOCALIZATION_TAGS.CleanupGuiDynamicBodiesMessage] = {
        English = "Are you sure you want to remove all dynamic creations?",
        Russian = "Вы действительно хотите удалить все динамические постройки?"
    },
    [LOCALIZATION_TAGS.TeamCreated] = {
        English = "Team \"%s\" has been created",
        Russian = "Команда \"%s\" была создана"
    },
    [LOCALIZATION_TAGS.TeamDeleted] = {
        English = "Team \"%s\" has been deleted",
        Russian = "Команда \"%s\" была удалена"
    },
    [LOCALIZATION_TAGS.TeamColorSet] = {
        English = "Team \"#%s%s#ffffff\" changed its color",
        Russian = "Команда \"#%s%s#ffffff\" поменяла свой цвет"
    },
    [LOCALIZATION_TAGS.OnlyTeamLeaderOrHostCanAssignTeamColor] = {
        English = "Only the team leader and server host can change the color of this team",
        Russian = "Только лидер команды и владелец сервера могут поменять цвет этой команды"
    },
    [LOCALIZATION_TAGS.TeamNotFound] = {
        English = "The specified team could not be found",
        Russian = "Указанную команду не удалось найти"
    },
    [LOCALIZATION_TAGS.TeamAlreadyExists] = {
        English = "The specified team already exists",
        Russian = "Указанная команда уже существует"
    },
    [LOCALIZATION_TAGS.TeamLeaderAssigned] = {
        English = "Player \"#ffff00%s#ffffff\" has been assigned as the leader of \"#ffff00%s#ffffff\" team",
        Russian = "Игрок \"#ffff00%s#ffffff\" стал лидером команды \"#ffff00%s#ffffff\""
    },
    [LOCALIZATION_TAGS.TeamMemberAssigned] = {
        English = "Player \"#ffff00%s#ffffff\" is now a part of \"#ffff00%s#ffffff\" team",
        Russian = "Игрок \"#ffff00%s#ffffff\" стал членом команды \"#ffff00%s#ffffff\""
    },
    [LOCALIZATION_TAGS.OnlyTeamLeaderOrHostCanAssign] = {
        English = "You have to be the leader of this team or a server host in order to assign new members or a new leader",
        Russian = "Вы должны быть лидером этой команды или хостом, чтобы выбрать новых участников или лидера"
    },
    [LOCALIZATION_TAGS.MemberFromOtherTeamsNotAllowed] = {
        English = "You cannot assign a member of another team into the specified team",
        Russian = "Вы не можете назначить игрока из другой команды в эту команду"
    },
    [LOCALIZATION_TAGS.SafeZoneNotFound] = {
        English = "Could not find the specified safe zone",
        Russian = "Не удалось найти указанную безопасную зону"
    },
    [LOCALIZATION_TAGS.SafeZoneCreated] = {
        English = "Safe zone #ffff00%d#ffffff has been created",
        Russian = "Безопасная зона #ffff00%d#ffffff была создана"
    },
    [LOCALIZATION_TAGS.SafeZoneDeleted] = {
        English = "Safe zone #ffff00%d#ffffff has been deleted",
        Russian = "Безопасная зона #ffff00%d#ffffff была удалена"
    },
    [LOCALIZATION_TAGS.SafeZoneTeamAssigned] = {
        English = "Safe zone #ffff00%d#ffffff has been assigned to team #ffff00%s#ffffff",
        Russian = "Безопасная зона #ffff00%d#ffffff была назначена команде #ffff00%s#ffffff"
    },
    [LOCALIZATION_TAGS.SafeZoneDeleteAlreadyAssignedOnlyHostOrLeader] = {
        English = "Already assigned safe zones can only be removed by the team leader the safe zone belongs to or the server host",
        Russian = "Уже назначенные безопасные зоны могут быть удалены только владельцем команды, которой принадлежит безопасная зона, или владельцем сервера"
    },
    [LOCALIZATION_TAGS.SafeZoneDeleteOnlyHostOrLeader] = {
        English = "Safe zones can only be removed by team leaders or server host",
        Russian = "Безопасные зоны могут быть удалены только лидерами команд или владельцем сервера"
    },
    [LOCALIZATION_TAGS.SafeZoneAssignAlreadyAssignedOnlyHostOrLeader] = {
        English = "Already assigned safe zones can only be reassigned by the team leader the safe zone belongs to or the server host",
        Russian = "Уже назначенные безопасные зоны могут быть переназначены только владельцем команды, которой принадлежит безопасная зона, или владельцем сервера"
    },
    [LOCALIZATION_TAGS.SafeZoneAssignOnlyHostOrLeader] = {
        English = "Safe zones can only be assigned by team leaders or server host",
        Russian = "Безопасные зоны могут быть назначены только лидерами команд или владельцем сервера"
    },
    [LOCALIZATION_TAGS.SafeZoneCommandCanBeUsedOnlyByHostOrLeader] = {
        English = "This command can only be used by a team leader or a server host",
        Russian = "Эту команду могут использовать только лидеры команд или владелец сервера"
    },
    [LOCALIZATION_TAGS.DeathFromExplosion] = {
        English = "#ffff00%s#ffffff died from an explosion",
        Russian = "#ffff00%s#ffffff умер от взрыва"
    },
    [LOCALIZATION_TAGS.DeathFromShapeProjectile] = {
        English = "#ffff00%s#ffffff was shot dead",
        Russian = "#ffff00%s#ffffff был застрелен"
    },
    [LOCALIZATION_TAGS.DeathFromPlayerProjectile] = {
        English = "#ffff00%s#ffffff was shot dead by #ffff00%s#ffffff",
        Russian = "#ffff00%s#ffffff был застрелен #ffff00%s#ffffff"
    },
    [LOCALIZATION_TAGS.DeathFromDrowning] = {
        English = "#ffff00%s#ffffff drowned",
        Russian = "#ffff00%s#ffffff захлебнулся"
    },
    [LOCALIZATION_TAGS.DeathFromBurning] = {
        English = "#ffff00%s#ffffff burned to death",
        Russian = "#ffff00%s#ffffff сгорел заживо"
    },
    [LOCALIZATION_TAGS.DeathFromFatigue] = {
        English = "#ffff00%s#ffffff died from fatigue",
        Russian = "#ffff00%s#ffffff умер от усталости"
    },
    [LOCALIZATION_TAGS.DeathFromPoison] = {
        English = "#ffff00%s#ffffff died from poison",
        Russian = "#ffff00%s#ffffff умер от отравления"
    },
    [LOCALIZATION_TAGS.DeathFromRadiation] = {
        English = "#ffff00%s#ffffff took a deadly doze of radiation",
        Russian = "#ffff00%s#ffffff получил смертельную дозу радиации"
    },
    [LOCALIZATION_TAGS.DeathFromImpact] = {
        English = "#ffff00%s#ffffff got crushed to death",
        Russian = "#ffff00%s#ffffff раздавило насмерть"
    },
    [LOCALIZATION_TAGS.DeathFromFall] = {
        English = "#ffff00%s#ffffff fell to death",
        Russian = "#ffff00%s#ffffff разбился насмерть"
    },
    [LOCALIZATION_TAGS.DeathFromCollisionPlayer] = {
        English = "#ffff00%s#ffffff was crushed to death by #ffff00%s#ffffff",
        Russian = "#ffff00%s#ffffff был раздавлен насмерть игроком #ffff00%s#ffffff"
    },
    [LOCALIZATION_TAGS.DeathFromCollision] = {
        English = "#ffff00%s#ffffff was crushed to death",
        Russian = "#ffff00%s#ffffff был раздавлен насмерть"
    },
    [LOCALIZATION_TAGS.DeathFromUnknownCauses] = {
        English = "#ffff00%s#ffffff died from unknown causes",
        Russian = "#ffff00%s#ffffff погиб по неизвестной причине"
    },
    [LOCALIZATION_TAGS.PVPEnabled] = {
        English = "PVP Mode is enabled",
        Russian = "Режим PVP включен"
    },
    [LOCALIZATION_TAGS.PVPDisabled] = {
        English = "PVP Mode is disabled",
        Russian = "Режим PVP выключен"
    }
}

---@param tag integer
---@return string|nil
function PVPLocalizationGetMessageFromTag(tag, ...)
    local tagData = LOCALIZATION_TABLE[tag] ---@type table<string, string>
    if tagData == nil then return end

    local currentLanguage = sm.gui.getCurrentLanguage()
    local defaultLanguage = "English"

    local originalMsg = tagData[currentLanguage]
    if originalMsg == nil then
        originalMsg = tagData[defaultLanguage] -- We fall back to English if the translation for the current language couldn't be found
        if originalMsg == nil then
            return
        end
    end

    local formatTags = { ... }
    if #formatTags ~= 0 then
        local argReplacer = tagData["arg_replacer_" .. currentLanguage]
        if argReplacer == nil then
            argReplacer = tagData["arg_replacer_" .. defaultLanguage]
        end

        ---@diagnostic disable-next-line
        ---@cast argReplacer nil|fun(argIdx: integer, argValue: string): string

        -- Run argument replacer on all the arguments
        if argReplacer ~= nil then
            for k, v in ipairs(formatTags) do
                formatTags[k] = argReplacer(k, v)
            end
        end

        local success, result = pcall(string.format, originalMsg, unpack(formatTags))
        if not success then return end

        return result
    else
        return originalMsg
    end
end