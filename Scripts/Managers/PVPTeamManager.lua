---@class PVPManager : ScriptableObjectClass
PVPManager = class()

SAFE_ZONE_DEFAULT_RADIUS = 15
SAFE_ZONE_MIN_RADIUS = 5
SAFE_ZONE_MAX_RADIUS = 30

function PVPManager:server_onCreate()
	g_pvpManager = self
	sm.event.sendToGame("sv_n_requestTeamManagerData")
end

function PVPManager:sv_e_updateGameRules(data, caller)
	if data ~= nil or caller ~= nil then return end
	self.network:setClientData({
		gamerules = g_pvpGameRules,
		pvpEnabled = g_pvpEnabled
	}, 2)
end

function PVPManager:sv_e_updateTeamList(data, caller, channel)
	if data ~= nil or caller ~= nil then return end -- Cheating prevention
	self.network:setClientData({
		teams = g_pvpGameTeams,
		safezones = PVPManagerGetPreparedSafeZones()
	}, 1)
end

function PVPManager:client_onClientDataUpdate(data, channel)
	if not sm.isHost then
		if channel == 1 then
			print("PVP UPDATE")
			g_pvpGameTeams = data.teams
	
			local checkedIds = {}
			for k, v in pairs(data.safezones) do
				if g_pvpSafeZones[k] == nil then
					g_pvpSafeZones[k] = {} ---@diagnostic disable-line this is intentional behavior as we set the fields below
				end
	
				g_pvpSafeZones[k].position = v.position
				g_pvpSafeZones[k].radius = v.radius
				g_pvpSafeZones[k].teamName = v.teamName
				g_pvpSafeZones[k].world = v.world
	
				checkedIds[k] = true
			end
	
			-- Find deleted zones
			for k, v in pairs(g_pvpSafeZones) do
				if checkedIds[k] == nil then
					PVPManagerDestroySafeZoneFromId(k, false)
				end
			end
		elseif channel == 2 then
			print("GAME RULE UPDATE")
			g_pvpGameRules = data.gamerules
			g_pvpEnabled = data.pvpEnabled
		end
	end
end



--- API FUNCTIONS



function PVPManagerGetPreparedSafeZones()
	local safeZonesTransferred = {}

	for k, v in pairs(g_pvpSafeZones) do
		safeZonesTransferred[k] = { position = v.position, radius = v.radius, world = v.world, teamName = v.teamName }
	end

	return safeZonesTransferred
end

function PVPManagerUpdateGameRules()
	sm.event.sendToScriptableObject(g_pvpManager.scriptableObject, "sv_e_updateGameRules")
end

---@param notify boolean
function PVPManagerSendToScriptableObject(notify)
	if notify then
		sm.event.sendToScriptableObject(g_pvpManager.scriptableObject, "sv_e_updateTeamList")
		sm.event.sendToGame("sv_e_updateTeamAndSafeZoneData")
	end
end

function PVPManagerShowMessageFromWorldScript(caller, ...)
	sm.event.sendToGame("sv_e_showMessageToPlayer", { caller = caller, args = { ... } })
end

---@param self PVPGame
---@param caller Player|nil
function PVPManagerShowMessageFromGameScript(self, caller, ...)
	if type(caller) == "Player" then
		self.network:sendToClient(caller, "client_showMessage", { ... })
	else
		self.network:sendToClients("client_showMessage", { ... })
	end
end

---@param teamName string
---@param notify boolean
function PVPManagerCreateNewTeam(teamName, notify)
	g_pvpGameTeams[teamName] = { color = "ffffff", participants = {}, leader = nil }
	PVPManagerSendToScriptableObject(notify)
end

---@param teamName string
---@param notify boolean
function PVPManagerDeleteTeam(teamName, notify)
	g_pvpGameTeams[teamName] = nil
	PVPManagerSendToScriptableObject(notify)
end

---@param team PVPGameTeam
function PVPManagerGetTeamNumberOfParticipants(team)
	local output = 0

	for _, _ in pairs(team.participants) do
		output = output + 1
	end

	return output
end

---@param teamName string
---@param teamColor string
---@param notify boolean
function PVPManagerSetTeamColor(teamName, teamColor, notify)
	local newColor = tostring(sm.color.new(teamColor)):sub(0, 6)
	if g_pvpGameTeams[teamName].color ~= newColor then
		g_pvpGameTeams[teamName].color = newColor
		PVPManagerSendToScriptableObject(notify)
	end
end

---@param player Player
---@param notify boolean
function PVPManagerPlayerLeaveTeams(player, notify)
	for k, v in pairs(g_pvpGameTeams) do
		if v.leader == player then
			v.leader = nil
		end

		if v.participants[player.id] ~= nil then
			v.participants[player.id] = nil
		end
	end

	PVPManagerSendToScriptableObject(notify)
end

---@param teamName string
---@return boolean
function PVPManagerTeamExists(teamName)
	return g_pvpGameTeams[teamName] ~= nil
end

---@param teamName string
---@param player Player
---@param notify boolean
function PVPManagerPlayerJoinTeam(teamName, player, notify)
	PVPManagerPlayerLeaveTeams(player, false)
	g_pvpGameTeams[teamName].participants[player.id] = { player = player, deaths = 0, kills = 0 }
	PVPManagerSendToScriptableObject(notify)
end

---@param teamName string
---@param newLeader Player
---@param notify boolean
function PVPManagerAssignTeamLeader(teamName, newLeader, notify)
	PVPManagerPlayerJoinTeam(teamName, newLeader, false)
	g_pvpGameTeams[teamName].leader = newLeader
	PVPManagerSendToScriptableObject(notify)
end

---@param player Player|nil
---@return string|nil, PVPGameTeam|nil
function PVPManagerGetPlayerTeam(player)
	if player ~= nil then
		for teamName, teamData in pairs(g_pvpGameTeams) do
			if teamData.participants[player.id] ~= nil then
				return teamName, teamData
			end
		end
	end

	return nil, nil
end

---@param target Player
---@param attacker Player|Unit
function PVPManagerScorePlayerKill(target, attacker)
	local targetTeamName, targetTeamData = PVPManagerGetPlayerTeam(target)
	if targetTeamName ~= nil then ---@cast targetTeamData PVPGameTeam
		local targetParticipant = targetTeamData.participants[target.id]
		targetParticipant.deaths = targetParticipant.deaths + 1
	end

	if type(attacker) == "Player" then
		local attackerTeamName, attackerTeamData = PVPManagerGetPlayerTeam(attacker)
		if attackerTeamName ~= nil then ---@cast attackerTeamData PVPGameTeam
			local attackerParticipant = attackerTeamData.participants[attacker.id]
			attackerParticipant.kills = attackerParticipant.kills + 1
		end
	end

	PVPManagerSendToScriptableObject(true)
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

---@param teamName string
---@return Color|nil
function PVPManagerGetTeamColor(teamName)
	local teamData = g_pvpGameTeams[teamName]
	if teamData ~= nil then
		return sm.color.new(teamData.color)
	end
end

-- SAFE ZONE COMMANDS

---@param position Vec3
---@param radius integer
---@param world World
function PVPManagerCreateSafeZone(position, radius, world)
	g_pvpSafeZones[g_pvpSafeZoneIdxCounter] = { position = position, radius = radius, world = world, teamName = nil }
	g_pvpSafeZoneIdxCounter = g_pvpSafeZoneIdxCounter + 1
	PVPManagerSendToScriptableObject(true)
end

---@param id integer|nil
---@param teamName string
---@param notify boolean
---@return boolean
function PVPManagerSafeZoneAssignTeam(id, teamName, notify)
	local data = g_pvpSafeZones[id]
	if data ~= nil then
		data.teamName = teamName
		PVPManagerSendToScriptableObject(notify)
		return true
	end

	return false
end

function PVPManagerSafeZoneExists(id)
	return g_pvpSafeZones[id] ~= nil
end

---@param id integer|nil
---@param notify boolean
---@return boolean
function PVPManagerDestroySafeZoneFromId(id, notify)
	if id == nil then return false end

	local data = g_pvpSafeZones[id]
	if data ~= nil then
		if sm.exists(data.areaTrigger) then
			data.areaTrigger:destroy()
		end

		if sm.exists(data.effect) then
			data.effect:destroy()
		end

		g_pvpSafeZones[id] = nil
		PVPManagerSendToScriptableObject(notify)
		return true
	end

	return false
end

---@param position Vec3
---@return PVPSafeZone|nil
function PVPManagerGetClosestSafeZone(position)
	local closestSafeZone = nil
	local closestDistance = math.huge

	for k, v in pairs(g_pvpSafeZones) do
		local distance = (v.position - position):length2()
		if distance < closestDistance then
			closestSafeZone = v
			closestDistance = distance
		end
	end

	return closestSafeZone
end

---@param position Vec3
---@return boolean
function PVPManagerIsWithinSafeZone(position, radius)
	local closestAreaTrigger = PVPManagerGetClosestSafeZone(position)
	if closestAreaTrigger then
		local distance = (closestAreaTrigger.position - position):length()
		local safeRadius = closestAreaTrigger.radius + radius
		if distance <= safeRadius then
			return true
		end
	end

	return false
end

---@param position Vec3
---@return PVPSafeZone|nil
function PVPManagerGetCollidingSafeZone(position)
	for _, v in pairs(g_pvpSafeZones) do
		local distance = (v.position - position):length()
		if distance < v.radius then
			return v
		end
	end
end

---@param teamName string
---@return PVPSafeZone[]
function PVPmanagerGetTeamSafeZones(teamName, world)
	local output = {}

	for _, v in pairs(g_pvpSafeZones) do
		if v.world == world and v.teamName == teamName then
			output[#output+1] = v
		end
	end

	return output
end

function PVPManagerOnClientSafeZoneFixedUpdate(self, dt)
	for k, v in pairs(g_pvpSafeZones) do
		if self.world == v.world then
			if not sm.exists(v.areaTrigger) then
				local newTrigger = sm.areaTrigger.createSphere(v.radius, v.position, sm.quat.identity(), sm.physics.filter.character, k, v.world)
				newTrigger:bindOnStay("sv_e_onSafeZoneStay")
				newTrigger:bindOnDestroy("sv_e_onSafeZoneDestroy")
				newTrigger:bindOnProjectile("sv_e_onSafeZoneProjectile")

				print("NEW TRIGGER CREATED", newTrigger:getUserData())
				v.areaTrigger = newTrigger
			end

			if not sm.exists(v.effect) then
				local newEffect = sm.effect.createEffect("SafeZoneField")
				newEffect:setScale(sm.vec3.new(v.radius, v.radius, v.radius))
				newEffect:setPosition(v.position)
				newEffect:setWorld(v.world)
				newEffect:start()

				print("NEW EFFECT CREATED")
				v.effect = newEffect
			else
				local fieldColor = PVPManagerGetTeamColor(v.teamName) or sm.color.new(1, 1, 1, 0.1)
				v.effect:setParameter("maxColor", sm.color.new(fieldColor.r, fieldColor.g, fieldColor.b, 0.2))
			end
		end
	end
end