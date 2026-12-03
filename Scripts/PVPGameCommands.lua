dofile("$CONTENT_DATA/Scripts/Managers/PVPTeamManager.lua")

---@alias SMCommandArgumentType
---| '"int"'
---| '"bool"'
---| '"string"'
---| '"number"'

---@alias SMCommandArgument [SMCommandArgumentType, string, boolean, string[]|nil]

---@class PVPCommand
---@field help string Short command description
---@field args SMCommandArgument[] Command arguments
---@field hostOnly boolean|nil Determines whether the command is accessible to host only
---@field permissionCallback fun(self: PVPGame, args: string[], caller: Player):(boolean|nil)|nil Server side permission callback
---@field clCallback fun(self: PVPGame, args: string[]):(boolean|nil)|nil Game client callback
---@field svCallback fun(self: PVPGame, args: string[], caller: Player):(boolean|nil)|nil Game server callback
---@field wdCallback function|nil World server callback

g_playerIdToCommandPermission = {}

---@type table<string, PVPCommand>
CommandList = {}

---@return Player|nil
local function GetPlayerFromId(id)
	if id == nil then return end

	for _, v in pairs(sm.player.getAllPlayers(true)) do
		if v.id == id then return v end
	end
end

CommandList["/pvp"] = {
	help = "Enables or disalbes the PVP mode",
	args = { { "bool", "", true } },
	hostOnly = true,
	svCallback = function (self, args)
		if args[1] ~= nil then
			g_pvpEnabled = args[1] == true
		else
			g_pvpEnabled = not g_pvpEnabled
		end

		PVPManagerShowMessageFromGameScript(self, nil, g_pvpEnabled and LOCALIZATION_TAGS.PVPEnabled or LOCALIZATION_TAGS.PVPDisabled)
		PVPManagerUpdateGameRules()
	end
}

---@param tbl table
---@return string[]
local function GetValidArgListFromKeys(tbl)
	local output = {}

	for k, _ in pairs(tbl) do
		output[#output+1] = k
	end

	return output
end

local TeamCommandOptions = {
	["create"] = {
		isHostOnly = true,
		callback = function (self, args, caller)
			if #args ~= 1 then return end

			if PVPManagerTeamExists(args[1]) then
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.TeamAlreadyExists)
				return
			end

			PVPManagerCreateNewTeam(args[1], true)
			PVPManagerShowMessageFromGameScript(self, nil, LOCALIZATION_TAGS.TeamCreated, args[1])
		end
	},
	["delete"] = {
		isHostOnly = true,
		callback = function (self, args, caller)
			if #args ~= 1 then return end

			if not PVPManagerTeamExists(args[1]) then
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.TeamNotFound)
				return
			end

			PVPManagerDeleteTeam(args[1], true)
			PVPManagerShowMessageFromGameScript(self, nil, LOCALIZATION_TAGS.TeamDeleted, args[1])
		end
	},
	["setleader"] = {
		isHostAndLeaderOnly = true,
		callback = function (self, args, caller)
			if #args ~= 2 then return end

			local teamName = args[1]

			local targetPlayer = GetPlayerFromId(tonumber(args[2]))
			if targetPlayer == nil then
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.PlayerNotFound)
				return
			end

			if not PVPManagerTeamExists(teamName) then
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.TeamNotFound)
				return
			end

			local isHostPlayer = sm.player.getHostPlayer() == caller
			if not PVPManagerIsTeamLeader(teamName, caller) and not isHostPlayer then
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.OnlyTeamLeaderOrHostCanAssign)
				return
			end

			local targetPlayerTeam = PVPManagerGetPlayerTeam(targetPlayer)
			if targetPlayerTeam ~= nil and targetPlayerTeam ~= teamName and not isHostPlayer then
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.MemberFromOtherTeamsNotAllowed)
				return
			end

			PVPManagerAssignTeamLeader(teamName, targetPlayer, true)
			PVPManagerShowMessageFromGameScript(self, nil, LOCALIZATION_TAGS.TeamLeaderAssigned, targetPlayer.name, teamName)
		end
	},
	["setmember"] = {
		isHostAndLeaderOnly = true,
		callback = function (self, args, caller)
			if #args ~= 2 then return end

			local teamName = args[1]

			local targetPlayer = GetPlayerFromId(tonumber(args[2]))
			if targetPlayer == nil then
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.PlayerNotFound)
				return
			end

			if not PVPManagerTeamExists(teamName) then
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.TeamNotFound)
				return
			end

			local isHostPlayer = sm.player.getHostPlayer() == caller
			if not PVPManagerIsTeamLeader(teamName, caller) and not isHostPlayer then
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.OnlyTeamLeaderOrHostCanAssign)
				return
			end

			local targetPlayerTeam = PVPManagerGetPlayerTeam(targetPlayer)
			if targetPlayerTeam ~= nil and targetPlayerTeam ~= teamName and not isHostPlayer then
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.MemberFromOtherTeamsNotAllowed)
				return
			end

			PVPManagerPlayerJoinTeam(teamName, targetPlayer, true)
			PVPManagerShowMessageFromGameScript(self, nil, LOCALIZATION_TAGS.TeamMemberAssigned, targetPlayer.name, teamName)
		end
	},
	["setcolor"] = {
		isHostAndLeaderOnly = true,
		callback = function (self, args, caller)
			if #args ~= 2 then return end

			local teamName = args[1]
			local teamColor = args[2]

			if not PVPManagerTeamExists(teamName) then
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.TeamNotFound)
				return
			end

			local callerTeamName = PVPManagerGetPlayerTeam(caller)
			local isCallerHost = caller == sm.player.getHostPlayer()

			if callerTeamName ~= teamName and not isCallerHost then
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.OnlyTeamLeaderOrHostCanAssignTeamColor)
				return
			end

			PVPManagerSetTeamColor(teamName, teamColor, true)
			PVPManagerShowMessageFromGameScript(self, nil, LOCALIZATION_TAGS.TeamColorSet, g_pvpGameTeams[teamName].color, teamName)
		end
	}
}

CommandList["/team"] = {
	help = "Team management command",
	args = {
		{ "string", "command", false, GetValidArgListFromKeys(TeamCommandOptions) },
		{ "string", "argument", true },
		{ "string", "argument", true }
	},
	permissionCallback = function (self, args, caller)
		if #args < 2 then return end

		local curOption = TeamCommandOptions[args[1]]
		if curOption == nil then return end

		local isCallerHost = caller == sm.player.getHostPlayer()
		if curOption.isHostOnly and not isCallerHost then
			PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.NoPermission)
			return
		end

		local isCallerTeamLeader = PVPManagerIsPlayerLeader(caller)
		if curOption.isHostAndLeaderOnly and not isCallerHost and not isCallerTeamLeader then
			PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.NoPermission)
			return
		end

		return true
	end,
	clCallback = function (self, args)
		if args[1] == "list" then
			for teamName, teamData in pairs(g_pvpGameTeams) do
				local totalKills, totalDeaths = PVPManagerGetTeamKD(teamData)

				local leaderName = "NO_LEADER"
				if sm.exists(teamData.leader) then
					leaderName = teamData.leader.name
				end

				sm.gui.chatMessage(("#%s%s#ffffff -> Kills: #ffff00%d#ffffff, Deaths: #ffff00%s#ffffff, Members: #ffff00%d#ffffff, Leader: #ffff00%s#ffffff"):format(teamData.color, teamName, totalKills, totalDeaths, PVPManagerGetTeamNumberOfParticipants(teamData), leaderName))
			end
		else
			return true
		end
	end,
	svCallback = function (self, args, caller)
		local curOption = TeamCommandOptions[args[1]]
		if curOption == nil then return end

		table.remove(args, 1)
		curOption.callback(self, args, caller)
	end
}

local SafezoneOptions = {
	["list"] = {
		callback = function () end
	},
	["create"] = {
		isHostAndLeaderOnly = true,
		callback = function (self, args, caller)
			sm.event.sendToWorld(self.sv.saved.world, "sv_e_createSafeZone", {
				caller = caller,
				radius = sm.util.clamp(tonumber(args[1]) or SAFE_ZONE_DEFAULT_RADIUS, SAFE_ZONE_MIN_RADIUS, SAFE_ZONE_MAX_RADIUS)
			})
		end
	},
	["delete"] = {
		isHostAndLeaderOnly = true,
		callback = function (self, args, caller)
			sm.event.sendToWorld(self.sv.saved.world, "sv_e_deleteSafeZone", { caller = caller, zone = args[1] })
		end
	},
	["assign"] = {
		isHostAndLeaderOnly = true,
		callback = function (self, args, caller)
			sm.event.sendToWorld(self.sv.saved.world, "sv_e_assignSafeZone", { caller = caller, zone = args[1], teamName = args[2] })
		end
	}
}

CommandList["/safezone"] = {
	help = "Creates safe zones for team spawn points",
	args = { { "string", "option", false, GetValidArgListFromKeys(SafezoneOptions) }, { "string", "param", true }, { "string", "param", true } },
	permissionCallback = function (self, args, caller)
		local curOption = SafezoneOptions[args[1]]
		if curOption == nil then return end

		local isCallerHost = caller == sm.player.getHostPlayer()
		if curOption.isHostAndLeaderOnly and not PVPManagerIsPlayerLeader(caller) and not isCallerHost then
			PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.SafeZoneCommandCanBeUsedOnlyByHostOrLeader)
			return
		end

		return true
	end,
	clCallback = function (self, args)
		if args[1] == "list" then
			for k, v in pairs(g_pvpSafeZones) do
				sm.gui.chatMessage(("Id: #ffff00%d#ffffff, Team: #ffff00%s#ffffff"):format(k, v.teamName or "UNASSIGNED"))
			end
		else
			return true
		end
	end,
	svCallback = function (self, args, caller)
		local option = SafezoneOptions[args[1]]
		if option == nil then
			return
		end

		table.remove(args, 1)
		option.callback(self, args, caller)
	end
}

-- PLAYER RELATED COMMANDS

CommandList["/permission"] = {
	help = "Allows you to give certain players permission to use the command",
	args = { { "string", "allow/disallow", false, { "allow", "disallow" } }, { "string", "command name without the slash", false }, { "int", "player id", false } },
	hostOnly = true,
	svCallback = function (self, args, caller)
		if type(args) ~= "table" then return end

		local permission = args[1]
		local commandName = args[2]
		local target = GetPlayerFromId(tonumber(args[3]))
		if target == nil then return end

		if commandName ~= "all" then
			local commandData = CommandList["/" .. commandName]
			if commandData == nil then return end

			if commandData.hostOnly then
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.PermissionHostCommand)
				return
			end
		end

		local resultTag
		if permission == "allow" then
			if type(g_playerIdToCommandPermission[target.id]) ~= "table" then
				g_playerIdToCommandPermission[target.id] = {}
			end

			if commandName == "all" then -- allow all non-host commands
				for k, _ in pairs(CommandList) do
					g_playerIdToCommandPermission[target.id][k] = true
				end

				resultTag = LOCALIZATION_TAGS.AllPermissionsGranted
			else
				g_playerIdToCommandPermission[target.id]["/" .. commandName] = true
				resultTag = LOCALIZATION_TAGS.PermissionGranted
			end
		elseif permission == "disallow" then
			if commandName == "all" then -- disallow all non-host commands
				g_playerIdToCommandPermission[target.id] = {}
				resultTag = LOCALIZATION_TAGS.AllPermissionsRevoked
			elseif type(g_playerIdToCommandPermission[target.id]) == "table" then
				g_playerIdToCommandPermission[target.id]["/" .. commandName] = nil
				resultTag = LOCALIZATION_TAGS.PermissionRevoked
			end
		end

		local resultTagArgs
		if commandName ~= "all" then
			resultTagArgs = commandName
		end

		PVPManagerShowMessageFromGameScript(self, target, resultTag, resultTagArgs)
	end
}

CommandList["/player"] = {
	help = "Various commands for managing players",
	args = {
		{ "string", "", false, { "list", "kick", "ban", "unban", "freeze", "unfreeze" } },
		{ "string", "", true }
	},
	clCallback = function (self, args)
		if args[1] == "list" then
			local sortedPlayerList = sm.player.getAllPlayers(true)
			table.sort(sortedPlayerList, function(arg1, arg2) return arg1.id < arg2.id end)

			for k, v in pairs(sortedPlayerList) do
				local finalMessage = ("%d. Id: #ffff00%d#ffffff, Name: #ffff00%s#ffffff"):format(k, v.id, v.name)

				local teamName, teamData = PVPManagerGetPlayerTeam(v)
				if teamName ~= nil and teamData ~= nil then
					finalMessage = finalMessage .. (", Team: #%s%s#ffffff"):format(teamData.color, teamName)
				end

				sm.gui.chatMessage(finalMessage)
			end
		elseif (args[1] == "freeze" or args[1] == "unfreeze" or args[1] == "kick" or args[1] == "ban" or args[1] == "unban") and tonumber(args[2]) ~= nil then
			return true
		else
			sm.gui.chatMessage("#cccccc/player list#ffffff")
			sm.gui.chatMessage("#cccccc/player (freeze|kick|ban|unban) <player_id>#ffffff")
		end
	end,
	svCallback = function (self, args, caller)
		if #args ~= 2 then return end

		local targetPlayer = GetPlayerFromId(tonumber(args[2]))
		if targetPlayer == nil then
			PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.PlayerNotFound)
			return
		end
		
		if targetPlayer == sm.player.getHostPlayer() then
			PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.CommandNotAllowedOnHost)
			return
		end

		if args[1] == "kick" then
			if targetPlayer ~= caller then
				if targetPlayer:isActive() then
					sm.game.kickPlayer(targetPlayer)
					PVPManagerShowMessageFromGameScript(self, nil, LOCALIZATION_TAGS.PlayerKicked, targetPlayer.name)
				end
			else
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.CommandNotAllowedOnSelf)
			end
		elseif args[1] == "ban" or args[1] == "unban" then
			if targetPlayer ~= caller then
				if args[1] == "ban" and targetPlayer:isActive() then
					sm.game.kickPlayer(targetPlayer)
				end

				self.sv.saved.banList[targetPlayer.id] = (args[1] == "ban" and true or nil)
				self.storage:save(self.sv.saved)

				PVPManagerShowMessageFromGameScript(self, nil, args[1] == "ban" and LOCALIZATION_TAGS.PlayerBanned or LOCALIZATION_TAGS.PlayerUnbanned, targetPlayer.name)
			else
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.CommandNotAllowedOnSelf)
			end
		elseif args[1] == "freeze" or args[1] == "unfreeze" then
			if targetPlayer ~= caller then
				self.sv.saved.freezeList[targetPlayer.id] = (args[1] == "freeze" and true or nil)
				self.storage:save(self.sv.saved)

				g_pvpFreezeList = self.sv.saved.freezeList

				PVPManagerShowMessageFromGameScript(self, nil, args[1] == "freeze" and LOCALIZATION_TAGS.PlayerFreeze or LOCALIZATION_TAGS.PlayerUnfreeze, targetPlayer.name)
			else
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.CommandNotAllowedOnSelf)
			end
		end
	end
}

local GameruleCommandType = { bool = 1, string = 2, integer = 3, number = 4 }
local GameruleCommandTypes = {
	["enableFire"] = {
		type = GameruleCommandType.bool,
		callback = function (self) sm.event.sendToWorld(self.sv.saved.world, "sv_n_updateFireEnabled") end
	},
	["enableLimitedInventory"] = {
		type = GameruleCommandType.bool,
		callback = function () sm.game.setLimitedInventory(g_pvpGameRules.enableLimitedInventory) end
	},
	["enableLimitedAmmo"] = {
		type = GameruleCommandType.bool,
		callback = function () sm.game.setEnableAmmoConsumption(g_pvpGameRules.enableLimitedAmmo) end
	},
	["enableLimitedFuel"] = {
		type = GameruleCommandType.bool,
		callback = function () sm.game.setEnableFuelConsumption(g_pvpGameRules.enableLimitedFuel) end
	},
	["nicknameDisplayMode"] = {
		type = GameruleCommandType.string,
		availableFields = {
			["everyone"] = true,
			["teamOnly"] = true,
			["nobody"] = true
		}
	},
	["enableTumbling"] = { type = GameruleCommandType.bool },
	["enableVoxelPlacement"] = { type = GameruleCommandType.bool },
	["enableFriendlyFire"] = { type = GameruleCommandType.bool },
	["collisionDamageMultiplier"] = { type = GameruleCommandType.number, min = 0, max = 100 },
	["projectileDamageMultiplier"] = { type = GameruleCommandType.number, min = 0, max = 100 },
	["meleeDamageMultiplier"] = { type = GameruleCommandType.number, min = 0, max = 100 },
	["explosionDamageMultiplier"] = { type = GameruleCommandType.number, min = 0, max = 100 },
	["fireDamageMultiplier"] = { type = GameruleCommandType.number, min = 0, max = 100 },
	["poisonDamageMultiplier"] = { type = GameruleCommandType.number, min = 0, max = 100 },
	["radiationDamageMultiplier"] = { type = GameruleCommandType.number, min = 0, max = 100 },
	["drownDamageMultiplier"] = { type = GameruleCommandType.number, min = 0, max = 100 }
}

CommandList["/gamerule"] = {
	help = "Adjusts certain aspects of the game",
	args = { { "string", "Game rule to change", false, GetValidArgListFromKeys(GameruleCommandTypes) }, { "string", "New value", false } },
	hostOnly = true,
	svCallback = function (self, args)
		local ruleData = GameruleCommandTypes[args[1]]
		if ruleData == nil then
			return
		end

		local finalValue
		if ruleData.type == GameruleCommandType.bool then
			if args[2] ~= "1" and args[2] ~= "0" and args[2] ~= "true" and args[2] ~= "false" then
				return
			end

			finalValue = (args[2] == "1" or args[2] == "true")
		elseif ruleData.type == GameruleCommandType.integer then
			finalValue = math.floor(tonumber(args[2]) or 0)
			if finalValue == nil then return end
		elseif ruleData.type == GameruleCommandType.number then
			finalValue = tonumber(args[2])
			if finalValue == nil then return end

			finalValue = sm.util.clamp(finalValue, ruleData.min, ruleData.max)
		else
			finalValue = args[2]
		end

		if ruleData.availableFields ~= nil and ruleData.availableFields[finalValue] == nil then
			return
		end

		self.sv.saved.gamerules[args[1]] = finalValue
		self.storage:save(self.sv.saved)

		g_pvpGameRules = self.sv.saved.gamerules
		PVPManagerUpdateGameRules()

		if type(ruleData.callback) == "function" then
			ruleData.callback(self)
		end
	end
}

local function PVPGameTransferAllPlayers(self, world)
	g_worldDestructionQueueStopped = true
    for _, v in pairs(sm.player.getAllPlayers()) do
		self:sv_e_respawn(v)
    end
end

---@param self PVPGame
---@param world World
local function PVPGameDestroyWorld(self, world)
	if self.sv.worldDestructionQueue == nil then
		self.sv.worldDestructionQueue = {}
	end

	self.sv.worldDestructionQueue[#self.sv.worldDestructionQueue+1] = { world = world, timeout = 15 }
end

local CustomWorldNameToData = {
	["AbandonedCity"] = "$CONTENT_DATA/Terrain/Worlds/Lupoglazoe/Lupoglazoe.world",
	["RuinCity"] = "$CONTENT_DATA/Terrain/Worlds/BeitHanun/BeitHanun.world",
	["Plains"] = "$CONTENT_DATA/Terrain/Worlds/Yaitsemotkovo/Yaitsemotkovo.world",
	["Plains2"] = "$CONTENT_DATA/Terrain/Worlds/Bibori/Bibori.world",
	["City"] = "$CONTENT_DATA/Terrain/Worlds/Klizmenno/Klizmenno.world",
	["Desert"] = "$CONTENT_DATA/Terrain/Worlds/AbriganMain/AbriganMain.world",
	["Fortress"] = "$CONTENT_DATA/Terrain/Worlds/Tverdozhopovo/Tverdozhopovo.world",
	["Fortress2"] = "$CONTENT_DATA/Terrain/Worlds/EtoPechalno/EtoPechalno.world"
}

local ValidCreativeWorldSizes = {
	["Small"] = true,
	["SmallStatic"] = true,
	["Medium"] = true,
	["MediumStatic"] = true,
	["Large"] = true,
	["LargeStatic"] = true,
	["ExtraLarge"] = true,
	["ExtraLargeStatic"] = true
}

CommandList["/createWorld"] = {
	help = "Creates a custom world",
	args = { { "string", "type", false, { "creative", "survival", "custom" } }, { "string", "worldParam", true } },
	hostOnly = true,
	svCallback = function (self, args)
		if args[1] == "creative" then
			if #args ~= 2 then return end

			if ValidCreativeWorldSizes[args[2]] ~= true then
				return
			end

			PVPGameDestroyWorld(self, self.sv.saved.world)

			local className = "PVPCreativeTerrain" .. args[2]
			self.sv.saved.world = sm.world.createWorld("$CONTENT_DATA/Scripts/World/CustomWorld.lua", className)
			self.storage:save(self.sv.saved)

			PVPGameTransferAllPlayers(self, self.sv.saved.world)
		elseif args[1] == "survival" then
			PVPGameDestroyWorld(self, self.sv.saved.world)

			self.sv.saved.world = sm.world.createWorld("$CONTENT_DATA/Scripts/World/OverworldHooked.lua", "OverworldHooked")
			self.storage:save(self.sv.saved)

			PVPGameTransferAllPlayers(self, self.sv.saved.world)
		elseif args[1] == "custom" then
			if #args ~= 2 then return end

			local worldData = CustomWorldNameToData[args[2]]
			local worldPath
			if worldData == nil then
				local worldContentPath = "$CONTENT_" .. args[2]
				local success, data = pcall(sm.json.open, worldContentPath .. "/description.json")
				if not success then return end

				worldPath = worldContentPath .. "/" .. data.name .. ".world"
			else
				worldPath = worldData
			end

			local success, data = pcall(sm.json.open, worldPath)
			if not success or type(data.cellData) ~= "table" then return end

			local minX = 0
			local minY = 0
			local maxX = 0
			local maxY = 0

			for _, v in pairs(data.cellData) do
				minX = math.min(v.x, minX)
				minY = math.min(v.y, minY)
				maxX = math.max(v.x, maxX)
				maxY = math.max(v.y, maxY)
			end

			if minX == 0 or minY == 0 or maxX == 0 or maxY == nil then
				-- Invalid world dimensions
				return
			end

			PVPGameDestroyWorld(self, self.sv.saved.world)

			local className = "CustomWorld" .. math.abs( minX ) .. math.abs( minY ) .. math.abs( maxX ) .. math.abs( maxY )
			self.sv.saved.world = sm.world.createWorld("$CONTENT_DATA/Scripts/World/CustomWorld.lua", className, { worldFile = worldPath })
			self.storage:save(self.sv.saved)

			PVPGameTransferAllPlayers(self, self.sv.saved.world)
		end
	end
}

-- Weather command handler

local WeatherConditions = {
	rain = "Rain",
	thunder = "ThunderRain",
	clear = "Clear",
	cloudy = "Clouds01",
	drizzle = "Drizzle",
}

CommandList["/weather"] = {
	help = "Sets the weather condition",
	args = { { "string", "condition", false, GetValidArgListFromKeys(WeatherConditions) } },
	svCallback = function (self, args)
		local condition = WeatherConditions[string.lower(args[1])]
		if condition then
			WeatherManager.Sv_StartCondition(condition)
			PVPManagerShowMessageFromGameScript(self, nil, LOCALIZATION_TAGS.WeatherSetTo, args[1])
		end
	end
}

-- Time commands

function PVPCommandSetTimeOfDay(self, timeOfDay)
	self.sv.time.timeOfDay = math.floor( self.sv.time.timeOfDay ) + sm.util.clamp( timeOfDay, 0.0, 0.9999 )
	sm.storage.save(STORAGE_CHANNEL_TIME, self.sv.time)

	self.network:setClientData({ time = self.sv.time })
	PVPManagerShowMessageFromGameScript(self, nil, LOCALIZATION_TAGS.TimeOfDaySet, self.sv.time.timeOfDay)
end

CommandList["/day"] = {
	help = "Sets time of day to day",
	args = {},
	svCallback = function (self) PVPCommandSetTimeOfDay(self, 0.5) end
}

CommandList["/night"] = {
	help = "Sets time of day to night",
	args = {},
	svCallback = function (self) PVPCommandSetTimeOfDay(self, 0.0) end
}

CommandList["/timeofday"] = {
	help = "Sets the time of the day as a fraction (0.5=mid day)",
	args = { { "number", "timeOfDay", true } },
	svCallback = function (self, args) PVPCommandSetTimeOfDay(self, args[1]) end
}

CommandList["/timeprogress"] = {
	help = "Enables or disables time progress",
	args = { { "bool", "enabled", true } },
	svCallback = function (self, args)
		if args[1] == nil then
			self.sv.time.timeProgress = not self.sv.time.timeProgress
		else
			self.sv.time.timeProgress = args[1] == true
		end

		sm.storage.save(STORAGE_CHANNEL_TIME, self.sv.time)

		self.network:setClientData({ time = self.sv.time })
		PVPManagerShowMessageFromGameScript(self, nil, self.sv.time.timeProgress and LOCALIZATION_TAGS.TimeProgressEnabled or LOCALIZATION_TAGS.TimeProgressDisabled)
	end
}

CommandList["/popcapsules"] = {
	help = "Opens all capsules. An optional filter controls which type of capsules to open: 'bot', 'animal'",
	args = { { "string", "filter", true, { "bot", "animal" } } },
	svCallback = function (self, args)
		g_unitManager:sv_openCapsules(args[1])
	end
}

CommandList["/killallunits"] = {
	help = "Kills all spawned units",
	args = {},
	wdCallback = function ()
		for _, unit in ipairs(sm.unit.getAllUnits()) do
			if unit ~= nil and sm.exists(unit) then
				unit:destroy()
			end
		end
	end
}

---@param creation Body[]
local function PVPIsCreationDynamic(creation)
	if #creation == 0 then return false end

	for _, v in ipairs(creation) do
		if v:isStatic() then
			return false
		end
	end

	return true
end

local function PVPShowYesNoDialogue(self, title, message, yesCallback)
	local diag = sm.gui.createGuiFromLayout("$GAME_DATA/Gui/Layouts/PopUp/PopUp_YN.layout", true)
	diag:setButtonCallback("Yes", "client_onDialogueButtonCallback")
	diag:setButtonCallback("No", "client_onDialogueButtonCallback")
	diag:setOnCloseCallback("client_onDialogueCloseCallback")
	diag:setText("Title", title)
	diag:setText("Message", message)
	diag:open()

	self.tmp_diag = diag
	self.tmp_diag_yes_callback = yesCallback
end

CommandList["/clear"] = {
	help = "Cleanup command",
	args = { { "string", "Mode", false, { "everything", "dynamic", "creation" } } },
	clCallback = function (self, args)
		if args[1] == "creation" then
			local success, result = sm.localPlayer.getRaycast(100)
			if not success then return end

			local resultBody
			if result.type == "body" then
				resultBody = result:getBody()
			elseif result.type == "joint" then
				local jnt = result:getJoint()
				if sm.exists(jnt) then
					local shape = jnt.shapeA or jnt.shapeB
					if sm.exists(shape) then
						resultBody = shape:getBody()
					end
				end
			else
				return
			end

			self.network:sendToServer("server_onChatCommand", { "/clear", { "creation", resultBody } })
		elseif args[1] == "dynamic" or args[1] == "everything" then
			local title = PVPLocalizationGetMessageFromTag(LOCALIZATION_TAGS.CleanupGuiTitle)
			local msg = PVPLocalizationGetMessageFromTag(args[1] == "dynamic" and LOCALIZATION_TAGS.CleanupGuiDynamicBodiesMessage or LOCALIZATION_TAGS.CleanupGuiMessage)

			PVPShowYesNoDialogue(self, title, msg, function(self)
				self.network:sendToServer("server_onChatCommand", { "/clear", { args[1] } })
			end)
		end
	end,
	svCallback = function (self, args, caller)
		if args[1] == "creation" then
			local body = args[2]
			if type(body) == "Body" and sm.exists(body) then
				body:destroyCreation()
				PVPManagerShowMessageFromGameScript(self, nil, LOCALIZATION_TAGS.Cleanup, caller.name, #body:getCreationBodies())
			end
		elseif args[1] == "dynamic" or args[1] == "everything" then
			local char = caller.character
			if not sm.exists(char) then return end

			local charWorld = char:getWorld()
			if not sm.exists(charWorld) then return end

			local allBodies = sm.body.getAllBodies(charWorld)
			local allCreations = sm.body.getCreationsFromBodies(allBodies)

			if args[1] == "dynamic" then
				local bodiesDeleted = 0

				for _, v in ipairs(allCreations) do
					if PVPIsCreationDynamic(v) and sm.exists(v[1]) then
						bodiesDeleted = bodiesDeleted + #v
						v[1]:destroyCreation()
					end
				end

				PVPManagerShowMessageFromGameScript(self, nil, LOCALIZATION_TAGS.CleanupDynamicBodies, caller.name, bodiesDeleted)
			else
				local bodiesDeleted = 0

				for _, v in ipairs(allCreations) do
					if sm.exists(v[1]) then
						bodiesDeleted = bodiesDeleted + #v
						v[1]:destroyCreation()
					end
				end

				PVPManagerShowMessageFromGameScript(self, nil, LOCALIZATION_TAGS.Cleanup, caller.name, bodiesDeleted)
			end
		end
	end
}



-- Command handlers



function RegisterPVPGameCommands()
	for k, v in pairs(CommandList) do
		if not v.hostOnly or sm.isHost then
			sm.game.bindChatCommand(k, v.args, "client_onChatCommand", v.help)
		end
	end
end

---@param self PVPGame
---@param args string[]
function HandleGameClientCallback(self, args)
	local commandName = args[1]
	local commandData = CommandList[commandName]

	if commandData == nil then
		sm.gui.chatMessage("#ff0000ERROR#ffffff: Invalid command")
		return
	end

	table.remove(args, 1)
	if type(commandData.clCallback) == "function" then
		if not commandData.clCallback(self, args) then
			return
		end
	end

	if commandData.svCallback or commandData.wdCallback then
		self.network:sendToServer("server_onChatCommand", { commandName, args })
	end
end

---@param self PVPGame
---@param args [string, string[]]
---@param caller Player
function HandleGameServerCallback(self, args, caller)
	local commandName = args[1]
	local commandData = CommandList[commandName]

	if commandData == nil then
		return
	end

	local isHostCaller = caller == sm.player.getHostPlayer()
	if commandData.hostOnly and not isHostCaller then
		PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.NoPermission)
		return
	end

	if type(commandData.permissionCallback) == "function" then
		if not commandData.permissionCallback(self, args[2], caller) then
			return
		end
	else
		-- Check command permissions for everyone but the host
		if not isHostCaller then
			local callerPermissions = g_playerIdToCommandPermission[caller.id]
			if not callerPermissions or callerPermissions[commandName] ~= true then
				PVPManagerShowMessageFromGameScript(self, caller, LOCALIZATION_TAGS.NoPermission)
				return
			end
		end
	end

	if type(commandData.svCallback) == "function" then
		if not commandData.svCallback(self, args[2], caller) then
			return
		end
	end

	if commandData.wdCallback then
		sm.event.sendToWorld(self.sv.saved.world, "sv_e_onChatCommand", { commandName, args[2], caller })
	end
end

---@param self WorldClass
---@param args string[]
function HandleWorldServerCallback(self, args)
	if type(args) ~= "table" or type(args[1]) ~= "string" or type(args[2]) ~= "table" or type(args[3]) ~= "Player" then
		return
	end

	local commandName = args[1]
	local commandData = CommandList[commandName]
	if commandData == nil then
		return
	end

	if type(commandData.wdCallback) == "function" then
		commandData.wdCallback(self, args[2], args[3])
	end
end