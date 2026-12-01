dofile("$GAME_DATA/Scripts/game/worlds/CreativeBaseWorld.lua")

---@class CreativeBaseWorldHook : WorldClass
CreativeBaseWorldHook = class(CreativeBaseWorld)

local igniteSphereOrig = igniteSphereOrig or sm.fire.igniteSphere
function sm.fire.igniteSphere(position, ...)
    if g_pvpGameRules.enableFire == true then
        if PVPManagerIsWithinSafeZone(position, 0) then
            return
        end

        igniteSphereOrig(position, ...)
    end
end

local physicsExplodeOrig = physicsExplodeOrig or sm.physics.explode
function sm.physics.explode(position, ...)
    if PVPManagerIsWithinSafeZone(position, 0) then
        return
    end

    physicsExplodeOrig(position, ...)
end

function CreativeBaseWorldHook:server_onCreate()
    self:sv_n_updateFireEnabled()
    CreativeBaseWorld.server_onCreate(self)
end

function CreativeBaseWorldHook:sv_e_spawnNewCharacter(params)
    local player = params.player
    if type(player) ~= "Player" or not sm.exists(player) then
        return
    end

    local spawnRayBegin = sm.vec3.new(params.x, params.y, 1024)
    local spawnRayEnd = sm.vec3.new(params.x, params.y, -1024)

    local oldCharacter = player.character
    if not sm.exists(oldCharacter) then
        oldCharacter = nil
    end

    local success, result = sm.physics.spherecast(spawnRayBegin, spawnRayEnd, 0.3, oldCharacter)
    local pos
    if success then
        pos = sm.vec3.lerp( spawnRayBegin, spawnRayEnd, result.fraction ) + sm.vec3.new(0, 0, 0.4)
    else
        pos = sm.vec3.new(params.x, params.y, 100)
    end

    player:setCharacter(sm.character.createCharacter(player, self.world, pos))
end

function CreativeBaseWorldHook:server_onProjectile(hitPos, hitTime, hitVelocity, _, attacker, damage, userData, hitNormal, target, projectileUuid)
    if projectileUuid == projectile_clay and g_pvpGameRules.enableVoxelPlacement ~= true then
        return
    end

    CreativeBaseWorld.server_onProjectile(self, hitPos, hitTime, hitVelocity, _, attacker, damage, userData, hitNormal, target, projectileUuid)
end

function CreativeBaseWorldHook:sv_n_updateFireEnabled(data, caller)
    if data ~= nil or caller ~= nil then return end -- Cheating prevention

    if not g_pvpGameRules.enableFire then
        for _, v in pairs(sm.fire.getBurningShapes()) do
            v:setBurning(false)
        end
    end
end

function CreativeBaseWorldHook:sv_e_onChatCommand(params, caller)
    if caller ~= nil then return end -- Cheating prevention
    HandleWorldServerCallback(self, params)
end

function CreativeBaseWorldHook:sv_e_onSafeZoneStay(areaTrigger, objects)
end

function CreativeBaseWorldHook:sv_e_onSafeZoneProjectile(areaTrigger, hitPos, hitTime, hitVelocity, _, attacker, damage, userData, hitNormal, projectileUuid)
    local hitNormal = (hitPos - areaTrigger:getWorldPosition()):normalize()
    local rotation = sm.vec3.getRotation(sm.vec3.new(0, 1, 0), hitNormal)

    sm.effect.playEffect("Barrier - ShieldImpact", hitPos, nil, rotation)
    return true
end

function CreativeBaseWorldHook:sv_e_onSafeZoneDestroy(...)
    print("DESTROY", ...)
end

function CreativeBaseWorldHook:client_onFixedUpdate(dt)
    PVPManagerOnClientSafeZoneFixedUpdate(self, dt)
    CreativeBaseWorld.client_onFixedUpdate(self, dt)
end

---@param caller Player
---@param distance integer
---@param filter integer
---@return RaycastResult|nil
local function MakeCallerRaycast(caller, distance, filter)
    local char = caller.character
    if not sm.exists(char) then return end

    local success, result = sm.physics.raycast(char.worldPosition, char.worldPosition + char.direction * distance, nil, filter)
    if success then
        return result
    end
end

function CreativeBaseWorldHook:sv_e_createSafeZone(data, fakeCaller)
    if fakeCaller ~= nil then return end -- Cheating prevention

    local radius = sm.util.clamp(data.radius, SAFE_ZONE_MIN_RADIUS, SAFE_ZONE_MAX_RADIUS)
    local rayResult = MakeCallerRaycast(data.caller, 100, sm.physics.filter.all - sm.physics.filter.character)

    if rayResult ~= nil then
        if not PVPManagerIsWithinSafeZone(rayResult.pointWorld, radius) then
            return
        end

        PVPManagerCreateSafeZone(rayResult.pointWorld, radius, self.world)
        PVPManagerShowMessageFromWorldScript(nil, LOCALIZATION_TAGS.SafeZoneCreated, g_pvpSafeZoneIdxCounter - 1)
    end
end

---@param caller Player
---@return integer|nil
local function GetSafeZoneIdFromView(caller)
    local rayResult = MakeCallerRaycast(caller, 100, sm.physics.filter.areaTrigger)
    if rayResult ~= nil and rayResult.type == "areaTrigger" then
        local areaTrigger = rayResult:getAreaTrigger()
        if sm.exists(areaTrigger) then
            local safeZoneIdx = areaTrigger:getUserData()
            if type(safeZoneIdx) == "number" then
                return safeZoneIdx
            end
        end
    end
end

---@param zone integer|string
---@param caller Player
---@return integer|nil
local function ParseSafeZoneArgs(zone, caller)
    if zone == "view" then
        return GetSafeZoneIdFromView(caller)
    else
        return math.floor(tonumber(zone) or 0)
    end
end

function CreativeBaseWorldHook:sv_e_deleteSafeZone(data, fakeCaller)
    if fakeCaller ~= nil then return end -- Cheating prevention

    local caller = data.caller
    if type(caller) ~= "Player" and not sm.exists(caller) then return end

    local safeZoneIdx = ParseSafeZoneArgs(data.zone, caller)
    local safeZoneData = g_pvpSafeZones[safeZoneIdx]

    if safeZoneData == nil then
        PVPManagerShowMessageFromWorldScript(caller, LOCALIZATION_TAGS.SafeZoneNotFound)
        return
    end
    
    local isCallerHost = caller == sm.player.getHostPlayer()
    local callerTeam, callerTeamData = PVPManagerGetPlayerTeam(caller)
    if (callerTeam == nil or callerTeamData.leader ~= caller) and not isCallerHost then ---@diagnostic disable-line
        PVPManagerShowMessageFromWorldScript(caller, LOCALIZATION_TAGS.SafeZoneDeleteOnlyHostOrLeader)
        return
    end

    if safeZoneData.teamName ~= nil and safeZoneData.teamName ~= callerTeam and not isCallerHost then
        PVPManagerShowMessageFromWorldScript(caller, LOCALIZATION_TAGS.SafeZoneDeleteAlreadyAssignedOnlyHostOrLeader)
        return
    end

    PVPManagerDestroySafeZoneFromId(safeZoneIdx, true)
    PVPManagerShowMessageFromWorldScript(nil, LOCALIZATION_TAGS.SafeZoneDeleted, safeZoneIdx)
end

function CreativeBaseWorldHook:sv_e_assignSafeZone(data, fakeCaller)
    if fakeCaller ~= nil then return end -- Cheating prevention

    local caller = data.caller
    if type(caller) ~= "Player" and not sm.exists(caller) then return end

    local safeZoneIdx = ParseSafeZoneArgs(data.zone, caller)
    local safeZoneData = g_pvpSafeZones[safeZoneIdx]

    if safeZoneData == nil then
        PVPManagerShowMessageFromWorldScript(caller, LOCALIZATION_TAGS.SafeZoneNotFound)
        return
    end

    if not PVPManagerTeamExists(data.teamName) then
        PVPManagerShowMessageFromWorldScript(caller, LOCALIZATION_TAGS.TeamNotFound)
        return
    end

    local isCallerHost = caller == sm.player.getHostPlayer()
    local callerTeam, callerTeamData = PVPManagerGetPlayerTeam(caller)
    if (callerTeam == nil or callerTeamData.leader ~= caller) and not isCallerHost then ---@diagnostic disable-line
        PVPManagerShowMessageFromWorldScript(caller, LOCALIZATION_TAGS.SafeZoneAssignOnlyHostOrLeader)
        return
    end

    if safeZoneData.teamName ~= nil and safeZoneData.teamName ~= callerTeam and not isCallerHost then
        PVPManagerShowMessageFromWorldScript(caller, LOCALIZATION_TAGS.SafeZoneAssignAlreadyAssignedOnlyHostOrLeader)
        return
    end

    PVPManagerSafeZoneAssignTeam(safeZoneIdx, data.teamName, true)
    PVPManagerShowMessageFromWorldScript(nil, LOCALIZATION_TAGS.SafeZoneTeamAssigned, safeZoneIdx, data.teamName)
end