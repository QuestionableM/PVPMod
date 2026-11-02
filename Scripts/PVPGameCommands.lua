---@alias SMCommandArgumentType
---| '"int"'
---| '"bool"'
---| '"string"'
---| '"number"'

---@alias SMCommandArgument [SMCommandArgumentType, string, boolean]

---@class PVPCommand
---@field help string Short command description
---@field args SMCommandArgument[] Command arguments
---@field hostOnly boolean|nil Determines whether the command is accessible to host only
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

CommandList["/permission"] = {
	help = "Allows you to give certain players permission to use the command",
	args = { { "string", "allow/disallow", false, { "allow", "disallow" } }, { "string", "command name without the slash", false }, { "int", "player id", false } },
	hostOnly = true,
	svCallback = function (self, args)
		if type(args) ~= "table" then return end

		local permission = args[1]
		local commandName = args[2]
		local targetId = tonumber(args[3])
		if targetId == nil then return end

		local target = GetPlayerFromId(targetId)
		if target == nil then return end

		if commandName ~= "all" then
			local commandData = CommandList["/" .. commandName]
			if commandData == nil then return end

			if commandData.hostOnly then
				self.network:sendToClient(caller, "client_showMessage", { LOCALIZATION_TAGS.PermissionHostCommand })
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
			resultTagArgs = { commandName }
		end

		self.network:sendToClient(target, "client_showMessage", { resultTag, resultTagArgs })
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
				sm.gui.chatMessage(("%d. Id: #ffff00%d#ffffff, Name: #ffff00%s#ffffff"):format(k, v.id, v.name))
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
			self.network:sendToClient(caller, "client_showMessage", { LOCALIZATION_TAGS.PlayerNotFound })
			return
		end

		local message = nil
		if args[1] == "kick" then
			if targetPlayer ~= caller then
				if targetPlayer:isActive() then
					sm.game.kickPlayer(targetPlayer)
					message = { LOCALIZATION_TAGS.PlayerKicked, targetPlayer.name }
				end
			else
				message = { LOCALIZATION_TAGS.CommandNotAllowedOnSelf }
			end
		elseif args[1] == "ban" or args[1] == "unban" then
			if targetPlayer ~= caller then
				if args[1] == "ban" and targetPlayer:isActive() then
					sm.game.kickPlayer(targetPlayer)
				end

				self.sv.saved.banList[targetPlayer.id] = (args[1] == "ban" and true or nil)
				self.storage:save(self.sv.saved)

				message = { (args[1] == "ban" and LOCALIZATION_TAGS.PlayerBanned or LOCALIZATION_TAGS.PlayerUnbanned), targetPlayer.name }
			else
				message = { LOCALIZATION_TAGS.CommandNotAllowedOnSelf }
			end
		elseif args[1] == "freeze" or args[1] == "unfreeze" then
			if targetPlayer ~= caller then
				self.sv.saved.freezeList[targetPlayer.id] = (args[1] == "freeze" and true or nil)
				self.storage:save(self.sv.saved)

				g_pvpFreezeList = self.sv.saved.freezeList

				message = { (args[1] == "freeze" and LOCALIZATION_TAGS.PlayerFreeze or LOCALIZATION_TAGS.PlayerUnfreeze), targetPlayer.name }
			else
				message = { LOCALIZATION_TAGS.CommandNotAllowedOnSelf }
			end
		end

		if message ~= nil then
			self.network:sendToClient(caller, "client_showMessage", message)
		end
	end
}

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
	end
}

local function PVPGameTransferAllPlayers(self, world)
    for _, v in pairs(sm.player.getAllPlayers()) do
        local newChar = sm.character.createCharacter(v, self.sv.saved.world, sm.vec3.new(0, 0, 64), 0, 0, true)
        v:setCharacter(newChar)
    end
end

---@param world World
local function PVPGameDestroyWorld(world)
    if world and sm.exists(world) then
        world:destroy()
    end
end

CommandList["/createWorld"] = {
	help = "Creates a custom world",
	args = { { "string", "type", false, { "creative", "custom" } }, { "string", "worldParam", true } },
	hostOnly = true,
	svCallback = function (self, args)
		if args[1] == "creative" then
			if #args ~= 2 then return end

			if args[2] ~= "Small" and args[2] ~= "Medium" and args[2] ~= "Large" and args[2] ~= "ExtraLarge" then
				return
			end

			local previousWorld = self.sv.saved.world

			local className = "PVPCreativeTerrain" .. args[2]
			self.sv.saved.world = sm.world.createWorld("$CONTENT_DATA/Scripts/CustomWorld.lua", className, { borderStart = 576 * 3 })
			self.storage:save(self.sv.saved)

			PVPGameTransferAllPlayers(self, self.sv.saved.world)
			--PVPGameDestroyWorld(previousWorld)
		elseif args[1] == "survival" then
			local previousWorld = self.sv.saved.world

			self.sv.saved.world = sm.world.createWorld("$SURVIVAL_DATA/Scripts/game/worlds/Overworld.lua", "Overworld")
			self.storage:save(self.sv.saved)

			PVPGameTransferAllPlayers(self, self.sv.saved.world)
			--PVPGameDestroyWorld(previousWorld)
		elseif args[1] == "custom" then
			if #args ~= 2 then return end

			local worldContentPath = "$CONTENT_" .. args[2]
			local success, data = pcall(sm.json.open, worldContentPath .. "/description.json")
			if not success then return end

			local finalWorldFile = worldContentPath .. "/" .. data.name .. ".world"
			local success2, data2 = pcall(sm.json.open, finalWorldFile)
			if not success2 or type(data2.cellData) ~= "table" then return end

			local minX = 0
			local minY = 0
			local maxX = 0
			local maxY = 0

			for _, v in pairs(data2.cellData) do
				minX = math.min(v.x, minX)
				minY = math.min(v.y, minY)
				maxX = math.max(v.x, maxX)
				maxY = math.max(v.y, maxY)
			end

			if minX == 0 or minY == 0 or maxX == 0 or maxY == nil then
				-- Invalid world dimensions
				return
			end

			local previousWorld = self.sv.saved.world

			local className = "CustomWorld" .. math.abs( data.minX ) .. math.abs( data.minY ) .. math.abs( data.maxX ) .. math.abs( data.maxY )
			self.sv.saved.world = sm.world.createWorld("$CONTENT_DATA/Scripts/CustomWorld.lua", className, { worldFile = data.world })
			self.storage:save(self.sv.saved)

			PVPGameTransferAllPlayers(self, self.sv.saved.world)
			--PVPGameDestroyWorld(previousWorld)
		else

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
	args = { { "string", "condition", false, { "rain", "thunder", "clear", "cloudy", "drizzle" } } },
	svCallback = function (self, args)
		local condition = WeatherConditions[string.lower(args[1])]
		if condition then
			WeatherManager.Sv_StartCondition(condition)
			self.network:sendToClients("client_showMessage", { LOCALIZATION_TAGS.WeatherSetTo, args[1] })
		end
	end
}

-- Time commands

function PVPCommandSetTimeOfDay(self, timeOfDay)
	self.sv.time.timeOfDay = math.floor( self.sv.time.timeOfDay ) + sm.util.clamp( timeOfDay, 0.0, 0.9999 )
	sm.storage.save(STORAGE_CHANNEL_TIME, self.sv.time)

	self.network:setClientData({ time = self.sv.time })
	self.network:sendToClients("client_showMessage", { LOCALIZATION_TAGS.TimeOfDaySet, self.sv.time.timeOfDay })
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
		self.network:sendToClients("client_showMessage", { self.sv.time.timeProgress and LOCALIZATION_TAGS.TimeProgressEnabled or LOCALIZATION_TAGS.TimeProgressDisabled })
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

	if commandData.svCallback then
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
		self.network:sendToClient(caller, "client_showMessage", { LOCALIZATION_TAGS.NoPermission })
		return
	end

	-- Check command permissions for everyone but the host
	if not isHostCaller then
		local callerPermissions = g_playerIdToCommandPermission[caller.id]
		if not callerPermissions or callerPermissions[commandName] ~= true then
			self.network:sendToClient(caller, "client_showMessage", { LOCALIZATION_TAGS.NoPermission })
			return
		end
	end

	if type(commandData.svCallback) == "function" then
		if not commandData.svCallback(self, args[2], caller) then
			return
		end
	end

	if commandData.wdCallback then
		sm.event.sendToWorld(self.sv.saved.world, "sv_n_onChatCommand", { commandName, args[2], caller })
	end
end

---@param self PVPGame
---@param args string[]
function HandleWorldServerCallback(self, args)

end