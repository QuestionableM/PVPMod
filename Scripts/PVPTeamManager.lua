---@class PVPManager : ScriptableObjectClass
PVPManager = class()

SAFE_ZONE_DEFAULT_RADIUS = 15
SAFE_ZONE_MIN_RADIUS = 5
SAFE_ZONE_MAX_RADIUS = 30

function PVPManager:server_onCreate()
    g_pvpManager = self
end

function PVPManager:sv_e_updateTeamList(data, caller)
    if data ~= nil or caller ~= nil then return end -- Cheating prevention
    self.network:setClientData({ teams = g_pvpGameTeams })
end

function PVPManager:client_onClientDataUpdate(data)
    if not sm.isHost then
        g_pvpGameTeams = data.teams
    end
end



--- API FUNCTIONS



---@param self PVPGame
---@param notify boolean
function PVPManagerSendToScriptableObject(self, notify)
    if notify then
        sm.event.sendToScriptableObject(g_pvpManager.scriptableObject, "sv_e_updateTeamList")

        self.sv.saved.teams = g_pvpGameTeams
        self.storage:save(self.sv.saved)
    end
end

---@param self PVPGame
---@param teamName string
---@param notify boolean
function PVPManagerCreateNewTeam(self, teamName, notify)
    g_pvpGameTeams[teamName] = { color = "ffffff", participants = {}, leader = nil }
    PVPManagerSendToScriptableObject(self, notify)
end

---@param self PVPGame
---@param teamName string
---@param notify boolean
function PVPManagerDeleteTeam(self, teamName, notify)
    g_pvpGameTeams[teamName] = nil
    PVPManagerSendToScriptableObject(self, notify)
end

---@param self PVPGame
---@param teamName string
---@param teamColor string
---@param notify boolean
function PVPManagerSetTeamColor(self, teamName, teamColor, notify)
    local newColor = tostring(sm.color.new(teamColor)):sub(0, 6)
    if g_pvpGameTeams[teamName].color ~= newColor then
        g_pvpGameTeams[teamName].color = newColor
        PVPManagerSendToScriptableObject(self, notify)
    end
end

---@param self PVPGame
---@param player Player
---@param notify boolean
function PVPManagerPlayerLeaveTeams(self, player, notify)
    for k, v in pairs(g_pvpGameTeams) do
        if v.leader == player then
            v.leader = nil
        end

        if v.participants[player.id] ~= nil then
            v.participants[player.id] = nil
        end
    end

    PVPManagerSendToScriptableObject(self, notify)
end

---@param teamName string
---@return boolean
function PVPManagerTeamExists(teamName)
    return g_pvpGameTeams[teamName] ~= nil
end

---@param self PVPGame
---@param teamName string
---@param player Player
---@param notify boolean
function PVPManagerPlayerJoinTeam(self, teamName, player, notify)
    PVPManagerPlayerLeaveTeams(self, player, false)
    g_pvpGameTeams[teamName].participants[player.id] = { player = player, deaths = 0, kills = 0 }
    PVPManagerSendToScriptableObject(self, notify)
end

---@param self PVPGame
---@param teamName string
---@param newLeader Player
---@param notify boolean
function PVPManagerAssignTeamLeader(self, teamName, newLeader, notify)
    PVPManagerPlayerJoinTeam(self, teamName, newLeader, false)
    g_pvpGameTeams[teamName].leader = newLeader
    PVPManagerSendToScriptableObject(self, notify)
end

---@param player Player|nil
---@return nil|string, nil|PVPGameTeam
function PVPManagerGetPlayerTeam(player)
    if player == nil then return end

    for teamName, teamData in pairs(g_pvpGameTeams) do
        if teamData.participants[player.id] ~= nil then
            return teamName, teamData
        end
    end
end

---@param teamName string
---@param player Player|nil
---@return boolean
function PVPManagerIsTeamLeader(teamName, player)
    local curTeam = g_pvpGameTeams[teamName]
    if curTeam ~= nil then
        return curTeam.leader == player
    end

    return false
end

---@param player Player|nil
---@return boolean
function PVPManagerIsPlayerLeader(player)
    if player ~= nil then
        for _, teamData in pairs(g_pvpGameTeams) do
            if teamData.leader == player then
                return true
            end
        end
    end

    return false
end

---@param team PVPGameTeam
---@return integer, integer
function PVPManagerGetTeamKD(team)
    local kills = 0
    local deaths = 0

    for _, v in pairs(team.participants) do
        kills = kills + v.kills
        deaths = deaths + v.deaths
    end

    return kills, deaths
end

-- SAFE ZONE COMMANDS

---@param position Vec3
---@param radius integer
---@param world World
function PVPManagerCreateSafeZone(position, radius, world)
    local newTrigger = sm.areaTrigger.createSphere(radius, position, sm.quat.identity(), sm.physics.filter.character, nil, world)
    newTrigger:bindOnStay("sv_e_onSafeZoneStay")
    newTrigger:bindOnDestroy("sv_e_onSafeZoneDestroy")

    g_pvpSafeZones[newTrigger.id] = { areaTrigger = newTrigger, teamName = nil }
end

---@param areaTrigger AreaTrigger
---@return boolean
function PVPManagerIsSafeZone(areaTrigger)
    return g_pvpSafeZones[areaTrigger.id] ~= nil
end

---@param areaTrigger AreaTrigger
function PVPManagerDestroySafeZone(areaTrigger)
    local data = g_pvpSafeZones[areaTrigger.id]
    if data ~= nil then
        if sm.exists(data.areaTrigger) then
            data.areaTrigger:destroy()
        end

        g_pvpSafeZones[areaTrigger.id] = nil
    end
end

---@param position Vec3
---@return AreaTrigger|nil
function PVPManagerGetClosestSafeZone(position)
    local closestAreaTrigger = nil
    local closestDistance = math.huge

    for k, v in pairs(g_pvpSafeZones) do
        if sm.exists(v.areaTrigger) then
            local triggerPos = v.areaTrigger:getWorldPosition()
            local distance = (triggerPos - position):length2()

            if distance < closestDistance then
                closestAreaTrigger = v.areaTrigger
                closestDistance = distance
            end
        end
    end

    return closestAreaTrigger
end

---@param areaTrigger AreaTrigger
---@return Vec3
function PVPManagerGetSafeZoneRadius(areaTrigger)
    return (areaTrigger:getWorldMax() - areaTrigger:getWorldMin()) / 2
end