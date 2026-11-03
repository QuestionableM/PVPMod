---@param self PVPGame
---@param team PVPGameTeam
---@param player Player
function PVPTeamManagerLeaveTeams(player)
    for k, v in pairs(g_pvpGameTeams) do
        if v.participants[player.id] ~= nil then
            v.participants[player.id] = nil
        end
    end
end

---@param player Player|nil
---@return nil|string, nil|PVPGameTeam
function PVPTeamManagerGetPlayerTeam(player)
    if player == nil then
        return
    end

    for teamName, teamData in pairs(g_pvpGameTeams) do
        if teamData.participants[player.id] ~= nil then
            return teamName, teamData
        end
    end
end

---@param self PVPGame
---@param team PVPGameTeam
---@param player Player
function PVPTeamManagerJoinTeam(self, team, player)
    PVPTeamManagerLeaveTeams(player)
    team.participants[player.id] = { player = player, deaths = 0, kills = 0 }
end

---@param self PVPGame
---@param team PVPGameTeam
---@param newLeader Player
function PVPTeamManagerAssignLeader(self, team, newLeader)
    PVPTeamManagerJoinTeam(self, team, newLeader)
    team.leader = newLeader
end