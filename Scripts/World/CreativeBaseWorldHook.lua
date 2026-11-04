dofile("$GAME_DATA/Scripts/game/worlds/CreativeBaseWorld.lua")

---@class CreativeBaseWorldHook : WorldClass
CreativeBaseWorldHook = class(CreativeBaseWorld)

local igniteSphereOrig = igniteSphereOrig or sm.fire.igniteSphere
function sm.fire.igniteSphere(...)
    if g_pvpGameRules.enableFire == true then
        igniteSphereOrig(...)
    end
end

function CreativeBaseWorldHook:server_onCreate()
    self:sv_n_updateFireEnabled()
    CreativeBaseWorld.server_onCreate(self)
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

---@param caller Player|nil
---@param distance integer
---@param filter integer
---@return boolean, RaycastResult
local function MakeCallerRaycast(caller, distance, filter)
    if type(caller) ~= "Player" or not sm.exists(caller) then return false, nil end

    local char = caller.character
    if not sm.exists(char) then return false, nil end

    return sm.physics.raycast(char.worldPosition, char.worldPosition + char.direction * distance, nil, filter)
end

function CreativeBaseWorldHook:sv_e_createSafeZone(data, fakeCaller)
    if fakeCaller ~= nil then return end -- Cheating prevention

    local radius = sm.util.clamp(data.radius, SAFE_ZONE_MIN_RADIUS, SAFE_ZONE_MAX_RADIUS)
    local success, result = MakeCallerRaycast(data.caller, 100, sm.physics.filter.all - sm.physics.filter.character)

    if success then
        local closestAreaTrigger = PVPManagerGetClosestSafeZone(result.pointWorld)
        if closestAreaTrigger then
            local distance = (closestAreaTrigger.position - result.pointWorld):length()
            local safeRadius = closestAreaTrigger.radius + radius
            if distance <= safeRadius then
                return
            end
        end

        PVPManagerCreateSafeZone(result.pointWorld, radius, self.world)
        PVPManagerShowMessageFromWorldScript(nil, LOCALIZATION_TAGS.SafeZoneCreated, g_pvpSafeZoneIdxCounter - 1)
    end
end

---@param caller Player
---@return integer|nil
local function GetSafeZoneIdFromView(caller)
    local success, result = MakeCallerRaycast(caller, 100, sm.physics.filter.areaTrigger)
    if success and result.type == "areaTrigger" then
        local areaTrigger = result:getAreaTrigger()
        if sm.exists(areaTrigger) then
            local safeZoneIdx = areaTrigger:getUserData()
            if type(safeZoneIdx) == "number" then
                return safeZoneIdx
            end
        end
    end
end

function CreativeBaseWorldHook:sv_e_deleteSafeZone(data, fakeCaller)
    if fakeCaller ~= nil then return end -- Cheating prevention

    local caller = data.caller
    if type(caller) ~= "Player" and not sm.exists(caller) then return end

    local safeZoneIdx
    if data.zone == "view" then
        safeZoneIdx = GetSafeZoneIdFromView(caller)
    else
        safeZoneIdx = tonumber(data.zone)
    end

    local safeZoneData = g_pvpSafeZones[safeZoneIdx]
    if safeZoneData == nil then
        PVPManagerShowMessageFromWorldScript(caller, LOCALIZATION_TAGS.SafeZoneNotFound)
        return
    end

    local callerTeam, callerTeamData = PVPManagerGetPlayerTeam(caller)
    if callerTeam == nil or callerTeamData.leader ~= caller then
        PVPManagerShowMessageFromWorldScript(caller, LOCALIZATION_TAGS.SafeZoneDeleteOnlyHostOrLeader)
        return
    end

    local isCallerHost = caller == sm.player.getHostPlayer()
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

    local safeZoneIdx
    if data.zone == "view" then
        safeZoneIdx = GetSafeZoneIdFromView(data.caller)
    else
        safeZoneIdx = tonumber(data.zone)
    end

    local safeZoneData = g_pvpSafeZones[safeZoneIdx]
    if safeZoneData == nil then
        PVPManagerShowMessageFromWorldScript(caller, LOCALIZATION_TAGS.SafeZoneNotFound)
        return
    end

    if not PVPManagerTeamExists(data.teamName) then
        PVPManagerShowMessageFromWorldScript(caller, LOCALIZATION_TAGS.TeamNotFound)
        return
    end

    local callerTeam, callerTeamData = PVPManagerGetPlayerTeam(caller)
    if callerTeam == nil or callerTeamData.leader ~= caller then
        print("SAFE ZONE DELETE ONLY HOST OR LEADER")
        return
    end

    local isCallerHost = caller == sm.player.getHostPlayer()
    if safeZoneData.teamName ~= nil and safeZoneData.teamName ~= callerTeam and not isCallerHost then
        print("SAFE ZONE ASSIGN ALREADY ASSIGNED ONLY HOST OR LEADER")
        return
    end
    --[[
    local callerTeam, callerTeamData = PVPManagerGetPlayerTeam(caller)
    if callerTeam == nil or callerTeamData.leader ~= caller then
        PVPManagerShowMessageFromWorldScript(caller, LOCALIZATION_TAGS.SafeZoneDeleteOnlyHostOrLeader)
        
    end

    local isCallerHost = caller == sm.player.getHostPlayer()
    if safeZoneData.teamName ~= nil and safeZoneData.teamName ~= callerTeam and not isCallerHost then
        PVPManagerShowMessageFromWorldScript(caller, LOCALIZATION_TAGS.SafeZoneDeleteAlreadyAssignedOnlyHostOrLeader)
        return
    end
    ]]

    PVPManagerSafeZoneAssignTeam(safeZoneIdx, data.teamName, true)
    PVPManagerShowMessageFromWorldScript(nil, LOCALIZATION_TAGS.SafeZoneTeamAssigned, safeZoneIdx, data.teamName)
end