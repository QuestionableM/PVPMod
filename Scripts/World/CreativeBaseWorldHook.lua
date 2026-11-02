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