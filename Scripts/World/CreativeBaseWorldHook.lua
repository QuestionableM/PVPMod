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

function CreativeBaseWorldHook:sv_e_onSafeZoneStay(...)
    --print(...)
end

function CreativeBaseWorldHook:sv_e_onSafeZoneDestroy(...)
    print("DESTROY", ...)
end

function CreativeBaseWorldHook:sv_e_createSafeZone(data, fakeCaller)
    if fakeCaller ~= nil then return end -- Cheating prevention

    local caller = data.caller
    local radius = sm.util.clamp(data.radius, SAFE_ZONE_MIN_RADIUS, SAFE_ZONE_MAX_RADIUS)

    if type(caller) ~= "Player" or not sm.exists(caller) then return end

    local callerChar = caller.character
    if not sm.exists(callerChar) then return end

    local success, result = sm.physics.raycast(callerChar.worldPosition, callerChar.worldPosition + callerChar.direction * 100.0, nil, sm.physics.filter.all - sm.physics.filter.character)
    if success then
        local closestAreaTrigger = PVPManagerGetClosestSafeZone(result.pointWorld)
        if closestAreaTrigger then
            local distance = (closestAreaTrigger:getWorldPosition() - result.pointWorld):length()
            local safeRadius = PVPManagerGetSafeZoneRadius(closestAreaTrigger).x + radius
            if distance <= safeRadius then
                print("TOO CLOSE")
                return
            end
        end

        PVPManagerCreateSafeZone(result.pointWorld, radius, self.world)
    end
end