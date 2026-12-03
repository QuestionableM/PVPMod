# PVP Mod

The independent PVP Custom Game the core idea of which is to provide an alternative to already existing solutions.

[Русская версия](README_RU.md)

# Command List

`/pvp` - Enables or disables the limited health

## Permission Commands (Host Only)
`/permission allow <command_name> <player_id>` - allow the specified command (<command_name>) to be used by the specified player (<player_id>)

`/permission allow all <player_id>` - allow the specified player to use all the commands

`/permission disallow <command_name> <player_id>` - remove the permission to use the specified command (<command_name>) from the specified player (<player_id>)

`/permission disallow all <player_id>` - remove the permission to use all the commands from the specified player (<player_id>)

Commands that could be allowed for other players: `player`, `gamerule`, `weather`, `day`, `night`, `timeofday`, `timeprogress`, `popcapsules`, `killallunits`, `clear`

## Team Commands
`/team list` - shows the teams with the following info: team name, total team kills, total team deaths, team leader

`/team create <team_name>` (HOST ONLY) - creates the team with the specified name (<team_name>). The team name must not have space characters.

`/team delete <team_name>` (HOST ONLY) - deletes the team with the specified name (<team_name>).

`/team setleader <team_name> <player_id>` (HOST/TEAM LEADER ONLY) - sets the leader (<player_id>) to the specified team (<team_name>)

`/team setmember <team_name> <player_id>` (HOST/TEAM LEADER ONLY) - sets the player (<player_id>) as the member of the specified team (<team_name>)

`/team setcolor <team_name> <color>` (HOST/TEAM LEADER ONLY) - sets the color (<color\>) of the specified team (<team_name>)

## Safe Zone Commands
In order to use safezone commands you either have to be the team leader or the server host. Server host gets to create safezone regardless of being the team leader.

`/safezone list` - shows all the active safe zones, their ids, and the teams they belong to.

`/safezone create <radius>` - creates the safe zone with the specified (<radius\>) at the point you're looking at.

`/safezone delete view` - deletes the safe zone you're looking at

`/safezone delete <safezone_id>` - deletes the specified safe zone by id (<safezone_id>)

`/safezone assign view <team_name>` - assigns the safe zone you're looking at to the specified team (<team_name>)

`/safezone assign <safezone_id> <team_name>` - assigns the specified safe zone (<safezone_id>) to the specified team (<team_name>)

## Player Commands

This command is host only by default, but the host can give permission to use the command to other player via `/permission allow player <player_id>`

`/player list` - output the player list (player name, player id) into the chat

`/player kick <player_id>` - kick the specified player (<player_id>) from the server

`/player ban <player_id>` - bans the specified player (<player_id>) from joining the server

`/player unban <player_id>` - unbans the specified player (<player_id>)

`/player freeze <player_id>` - tumbles the specified player (<player_id>) to prevent them from interacting with the world

`/player unfreeze <player_id>` - removes the tumble effect from the specified player (<player_id>)

## Clear Command

`/clear creation` - removes the entire creation you're looking at

`/clear dynamic` - removes all the dynamic creations from the world

`/clear everything` - clears all the creations from the world

## Game Rule Commands

This command is host only by default, but the host can give permission to other players via `/permission allow gamerule <player_id>`

`/gamerule enableFire <true|false>` - controls whether the fire is allowed to spawn and spread

`/gamerule enableLimitedInventory <true|false>` - controls whether the inventory is limited or unlimited

`/gamerule enableTumbling <true|false>` - controls whether the character can ragdoll hard collisions (falling, getting ran over by a car)

`/gamerule enableVoxelPlacement <true|false>` - controls whether new voxels are allowed to spawn or not

`/gamerule enableFriendlyFire <true|false>` - controls whether team members can damage each other

`/gamerule nicknameDisplayMode <everyone|teamOnly|nobody>` - controls the nickname display mode <br>
- everyone - the nicknames are visible to all the players regardless of the team
- teamOnly - only team members can see each others nicknames
- nobody - nicknames are completely disabled

### Damage Multipliers

`/gamerule collisionDamageMultiplier [0;100]` - controls the collision damage multiplier

`/gamerule projectileDamageMultiplier [0;100]` - controls the projectile damage multiplier

`/gamerule meleeDamageMultiplier [0;100]` - controls the melee damage multiplier

`/gamerule explosionDamageMultiplier [0;100]` - controls the explosion damage multiplier

`/gamerule fireDamageMultiplier [0;100]` - controls the fire damage multiplier

`/gamerule poisonDamageMultiplier [0;100]` - controls the poison damage multiplier

`/gamerule radiationDamageMultiplier [0;100]` - controls the radiation damage multiplier

`/gamerule drownDamageMultiplier [0;100]` - controls the damage taken upon drowning

## Create World Comands (Host Only)

`/createWorld creative <type>` - creates the creative world of specified type<space/
- Small - 14x14 world<br/>
- SmallStatic - 14x14 world without survival chunk system
- Medium - 30x30 world (same size as the vanilla creative terrain world)
- MediumStatic - 30x30 world without survival chunk system (same size as the vanilla creative terrain world)
- Large - 64x64 world
- LargeStatic - 64x64 world without the survival chunk system (WARNING: COULD BE RAM INTENSIVE)
- ExtraLarge - 128x128 world
- ExtraLargeStatic - 128x128 world without the survival chunk system (WARNING: COULD BE EXTREMELY RAM INTENSIVE)

`/createWorld custom <type>` - creates the custom world of specified type
- AbandonedCity
- RuinCity
- Plains
- Plains2
- City
- Desert
- Fortress
- Fortress2

`/gamerule survival` - creates the vanilla survival world

# Weather Commands

`/weather clear` - clears the weather

`/weather cloudy` - sets the weather to cloudy

`/weather drizzle` - sets the weather to drizzle

`/weather rain` - sets the weather to rain

`/weather thunder` - sets the weather to thunder

# Time Commands

`/day` - sets the time to day (0.5)

`/night` - sets the time to night (0.0)

`/timeofday <time_of_day>[0.0;1.0]` - sets the specified time of day (<time_of_day>)

`/timeprogress <true|false>` - controls whether the time should progress or be static

# Other Commands

`/popcapsules` - pops all the capsules

`/popcapsules bot` - pops all the capsules belonging to bots

`/popcapsules animal` - pops all the capsules belonging to animals

`/killallunits` - removes all the units from the map