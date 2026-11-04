dofile("$GAME_DATA/Scripts/game/managers/KinematicManager.lua")
dofile("$GAME_DATA/Scripts/game/managers/WeatherManager.lua")

dofile("$SURVIVAL_DATA/Scripts/game/managers/WorldManager.lua")
dofile("$SURVIVAL_DATA/Scripts/game/managers/UnitManager.lua")

dofile("$CONTENT_DATA/Scripts/ScriptLocalization.lua")
dofile("$CONTENT_DATA/Scripts/PVPRespawnManager.lua")
dofile("$CONTENT_DATA/Scripts/PVPGameCommands.lua")

---@class PVPGame : GameClass
---@field sv table
---@field tmp_diag GuiInterface|nil
PVPGame = class( nil )
PVPGame.enableLimitedInventory = false
PVPGame.enableRestrictions = true
PVPGame.enableFuelConsumption = false
PVPGame.enableAmmoConsumption = false
PVPGame.enableUpgrade = true
PVPGame.enableRecipes = false

local TimeSyncInterval = 400

---@class PVPGameRules
---@field enableFire boolean|nil
---@field enableTumbling boolean|nil
---@field enableVoxelPlacement boolean|nil
---@field enableLimitedInventory boolean|nil
---@field enableFriendlyFire boolean|nil

---@class PVPPlayerKDStats
---@field player Player
---@field kills integer
---@field deaths integer

---@class PVPGameTeam
---@field participants table<integer, PVPPlayerKDStats>
---@field leader Player|nil
---@field color string

---@class PVPSafeZone
---@field areaTrigger AreaTrigger|nil
---@field effect Effect
---@field position Vec3
---@field radius integer
---@field world World
---@field teamName string|nil Could be a neutral safe zone that hasn't been taken over yet

if g_pvpEnabled == nil then
    g_pvpEnabled = false
    g_pvpFreezeList = {}
    ---@type PVPGameRules
    g_pvpGameRules = {}
    ---@type table<string, PVPGameTeam>
    g_pvpGameTeams = {}
    g_pvpSafeZoneIdxCounter = 1
    ---@type PVPSafeZone[]
    g_pvpSafeZones = {}
end

function PVPGame:server_onCreate()
    self.sv = {}
	self.sv.saved = self.storage:load()
    if self.sv.saved == nil then
		self.sv.saved = {}
		self.sv.saved.world = sm.world.createWorld( "$CONTENT_DATA/Scripts/World/CustomWorld.lua", "HubWorld" )
		self.storage:save( self.sv.saved )
	end

    if self.sv.saved.banList == nil then self.sv.saved.banList = {} end
    if self.sv.saved.freezeList == nil then self.sv.saved.freezeList = {} end
    if self.sv.saved.gamerules == nil then self.sv.saved.gamerules = { enableFire = true, enableTumbling = false, enableVoxelPlacement = true, enableLimitedInventory = false, enableFriendlyFire = false } end
    if self.sv.saved.teams == nil then self.sv.saved.teams = {} end
    if self.sv.saved.safezones == nil then self.sv.saved.safezones = {} end
    if self.sv.saved.safezoneidx == nil then self.sv.saved.safezoneidx = 1 end
    g_pvpFreezeList = self.sv.saved.freezeList
    g_pvpGameRules = self.sv.saved.gamerules
    g_pvpGameTeams = self.sv.saved.teams
    g_pvpSafeZones = self.sv.saved.safezones
    g_pvpSafeZoneIdxCounter = self.sv.saved.safezoneidx

    sm.game.setLimitedInventory(self.sv.saved.gamerules.enableLimitedInventory)

    self.sv.timeSyncTick = 0
    self.sv.time = sm.storage.load(STORAGE_CHANNEL_TIME)
    if self.sv.time == nil then self.sv.time = { timeOfDay = 0.5, timeProgress = false } end
    self.network:setClientData( { time = self.sv.time } )

    if not sm.exists(self.sv.saved.world) then
        sm.world.loadWorld(self.sv.saved.world)
    end

    g_kinematicManager = KinematicManager()
	g_kinematicManager:sv_onCreate()

    g_unitManager = UnitManager()
	g_unitManager:sv_onCreate( nil, { aggroCreations = true } )

    g_beaconManager = BeaconManager()
	g_beaconManager:sv_onCreate()

    g_respawnManager = RespawnManager()
	g_respawnManager:sv_onCreate( self.sv.saved.world )

    WorldManager.Sv_OnCreate()

    self.sv.weatherManager = sm.scriptableObject.createScriptableObject( sm.uuid.new( "46e23051-c20b-4929-9df1-7f4f838a3802" ), { permanentForecast = "CloudyDay", resetForecast = true } )

    self:loadCraftingRecipes()
end

function PVPGame:client_onCreate()
    if not sm.isHost then
		self:loadCraftingRecipes()
	end

    RegisterPVPGameCommands()

    self.cl = {}
    self.cl.time = { timeOfDay = 0.5, timeProgress = false }
    self.cl.renderManager = sm.clientScriptableObject.createScriptableObject( sm.uuid.new( "54563daa-dd25-4f43-9e49-7e58bd59f66a" ) )

    if g_respawnManager == nil then
		assert( not sm.isHost )
		g_respawnManager = RespawnManager()
	end
	g_respawnManager:cl_onCreate()

    if g_unitManager == nil then
		assert( not sm.isHost )
		g_unitManager = UnitManager()
	end

    if g_beaconManager == nil then
		assert( not sm.isHost )
		g_beaconManager = BeaconManager()
	end
	g_beaconManager:cl_onCreate()

    g_radioTransmitter = sm.effect.createEffect( "Radio - Transmitter" )
	g_radioTransmitter:setWorldAny()
	g_boomboxTransmitter = sm.effect.createEffect( "Boombox - Transmitter" )
	g_boomboxTransmitter:setWorldAny()

    WorldManager.Cl_OnCreate()

    self.cl.compassEnabled = sm.game.getSettingBoolean( "CompassHud" )
	g_compassHud = sm.gui.createCompassHudGui()
	assert(g_compassHud)
	self:cl_compassHudEnable( self.cl.compassEnabled )
end

function PVPGame:loadCraftingRecipes()
	local recipeSets = sm.json.open( "$SURVIVAL_DATA/CraftingRecipes/craftbot/craftbot.json" )
	recipeSets.sawtable = "$SURVIVAL_DATA/CraftingRecipes/sawtable.json"
	recipeSets.portablecrafter = "$SURVIVAL_DATA/CraftingRecipes/portablecrafter.json"
	LoadCraftingRecipes( recipeSets )
end

function PVPGame:client_onFixedUpdate(dt)
    local compassSetting = sm.game.getSettingBoolean( "CompassHud" )
	if self.cl.compassEnabled ~= compassSetting then
		self.cl.compassEnabled = compassSetting
		self:cl_compassHudEnable( self.cl.compassEnabled )
	end
end

function PVPGame:client_onUpdate(dt)
    if self.cl.time.timeProgress then
		self.cl.time.timeOfDay = self.cl.time.timeOfDay + ( dt / DAYCYCLE_TIME )
	end
	self:cl_updateTimeOfDay()
end

function PVPGame:cl_compassHudEnable(enable)
	if enable == true then
		g_compassHud:open()
	else
		g_compassHud:close()
	end
end

function PVPGame:client_onClientDataUpdate(clientData)
    self.cl.time = clientData.time
    self:cl_updateTimeOfDay()
end

function PVPGame:cl_updateTimeOfDay()
	local timeOfDay = math.fmod( self.cl.time.timeOfDay, 1 )
	sm.game.setTimeOfDay( timeOfDay )

	local index = 1
	while index < #DAYCYCLE_LIGHTING_TIMES and timeOfDay >= DAYCYCLE_LIGHTING_TIMES[index + 1] do
		index = index + 1
	end

	local light = DAYCYCLE_LIGHTING_VALUES[index]
	if index < #DAYCYCLE_LIGHTING_TIMES then
		local fraction = ( timeOfDay - DAYCYCLE_LIGHTING_TIMES[index] ) / ( DAYCYCLE_LIGHTING_TIMES[index + 1] - DAYCYCLE_LIGHTING_TIMES[index] )
		light = sm.util.lerp( DAYCYCLE_LIGHTING_VALUES[index], DAYCYCLE_LIGHTING_VALUES[index + 1], fraction )
	end
	sm.render.setOutdoorLighting( light )

	if WeatherManager.Get() then
		WeatherManager.Get():cl_setTimeOfDay( self.cl.time.timeOfDay )
	end
end

function PVPGame:server_onFixedUpdate(dt)
    -- Destroy old worlds after 30 seconds
    if self.sv.worldDestructionQueue ~= nil then
        local curTick = sm.game.getCurrentTick()

        for i = #self.sv.worldDestructionQueue, 1, -1 do
            local curWorldData = self.sv.worldDestructionQueue[i]
            if curWorldData ~= nil and (curTick - curWorldData.tick) >= 1200 then
                print("DESTROYING WORLD", curWorldData.world)

                if curWorldData.world and sm.exists(curWorldData.world) then
                    curWorldData.world:destroy()
                end

                self.sv.worldDestructionQueue[i] = nil
            end
        end
    end

    -- Player freeze list
    for _, player in pairs(sm.player.getAllPlayers()) do
        if self.sv.saved.freezeList[player.id] ~= nil then
            local playerCharacter = player.character
            if playerCharacter and sm.exists(playerCharacter) then
                playerCharacter:setTumbling(true)
            end
        end
    end

    if self.sv.time.timeProgress then
        self.sv.time.timeOfDay = self.sv.time.timeOfDay + ( dt / DAYCYCLE_TIME )
    end

    WeatherManager.Sv_SetTimeOfDay( self.sv.time.timeOfDay )

    self.sv.timeSyncTick = self.sv.timeSyncTick + 1
	if self.sv.timeSyncTick >= TimeSyncInterval then
		self.sv.timeSyncTick = 0
		sm.storage.save( STORAGE_CHANNEL_TIME, self.sv.time )
		self.network:setClientData( { time = self.sv.time } )
	end

    g_unitManager:sv_onFixedUpdate()

    if g_respawnManager then
		g_respawnManager:sv_onFixedUpdate()
	end
end

function PVPGame:sv_e_respawn(params)
    local spawnPoint = sm.vec3.new(0, 0, 64)

    if params.player.character and sm.exists( params.player.character ) then
		g_respawnManager:sv_requestRespawnCharacter( spawnPoint, params.player )
	else
		if not sm.exists( self.sv.saved.world ) then
			sm.world.loadWorld( self.sv.saved.world )
		end
		self.sv.saved.world:loadCell( math.floor( spawnPoint.x/64 ), math.floor( spawnPoint.y/64 ), params.player, "sv_createNewPlayer" )
	end
end

function PVPGame:sv_loadedRespawnCell(world, x, y, player)
    g_respawnManager:sv_respawnCharacter( player, world )
end

function PVPGame.sv_createNewPlayer( self, world, x, y, player )
	local params = { player = player, x = x, y = y }
	sm.event.sendToWorld( self.sv.saved.world, "sv_spawnNewCharacter", params )
end

function PVPGame:client_onChatCommand(args)
    HandleGameClientCallback(self, args)
end

function PVPGame:server_onChatCommand(args, caller)
    HandleGameServerCallback(self, args, caller)
end

function PVPGame:server_onPlayerJoined(player, isNewPlayer)
    if self.sv.saved.banList[player.id] ~= nil then
        sm.game.kickPlayer(player)
        return
    end

    WeatherManager.Sv_PlayerJoined( player )

    if isNewPlayer then
        if not sm.exists( self.sv.saved.world ) then
            sm.world.loadWorld( self.sv.saved.world )
        end
        self.sv.saved.world:loadCell( 0, 0, player, "sv_createPlayerCharacter" )
    end
end

function PVPGame:sv_createPlayerCharacter(world, x, y, player, params)
    local character = sm.character.createCharacter( player, world, sm.vec3.new( 32, 32, 5 ), 0, 0 )
	player:setCharacter( character )
end

function PVPGame:sv_e_updateTeamAndSafeZoneData()
    self.sv.saved.teams = g_pvpGameTeams
    self.sv.saved.safezones = PVPManagerGetPreparedSafeZones()
    self.sv.saved.safezoneidx = g_pvpSafeZoneIdxCounter
    self.storage:save(self.sv.saved)
end

function PVPGame:sv_e_showMessageToPlayer(data, caller)
    if caller ~= nil then return end

    if type(data.caller) == "Player" then
        self.network:sendToClient(data.caller, "client_showMessage", data.args)
    else
        self.network:sendToClients("client_showMessage", data.args)
    end
end

function PVPGame:client_showMessage(args)
    print(args)
    if type(args) ~= "table" then return end

    local finalMessage = PVPLocalizationGetMessageFromTag(unpack(args))
    if finalMessage == nil then
        return
    end

    sm.gui.chatMessage(finalMessage)
end

-- DIALOGUE CALLBACKS

function PVPGame:client_onDialogueButtonCallback(button)
    if button == "Yes" then
        self.tmp_diag_yes_callback(self)
    end
    self.tmp_diag:close()
end

function PVPGame:client_onDialogueCloseCallback()
    self.tmp_diag = nil
    self.tmp_diag_yes_callback = nil
end