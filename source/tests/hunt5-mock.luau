local Systems,World,Settings,Start,Interface,Mail=table.unpack(require("../release/Extended/scripts/PerpetuityExtended"))
local function getLibs(vise)
local nav=(function()
--!strict
-- VISE World Navigation, Zones & Objective Blip Library (`scripts/lib/world_nav.luau`)
--
-- Clean-room MIT gameplay navigation utilities for GTA VI 1.0.2.1 (VISE C ABI 1.1):
--   * Pure-Luau 2D/3D distance, GTA VI radian heading, and heading-relative offsets
--   * Flicker-free hysteresis zone watcher (`ZoneWatch`)
--   * Stepped ground-Z probe (`resolve_ground_z`) with safe height fallback
--   * Tracked waypoint, GPS route, and objective blip helper (`BlipTracker`) with
--     cross-script removal retry and automatic `vise.on_unload` cleanup
--
-- Threading Contract:
--   * Pure math helpers (`dist2d`, `dist3d`, `heading_between`, `offset_from_heading`,
--     `is_within`, `normalize_heading`, `angle_delta`, `ZoneWatch`) make ZERO native
--     calls and are safe anywhere (init, `vise.on_tick`, or `vise.ui.*` callbacks).
--   * Native-calling helpers (`player_coords`, `resolve_ground_z`, `BlipTracker`
--     mutators, `tick`, `cleanup`) MUST only be called inside `vise.on_tick`.
--
-- Quick start:
--   local WorldNav = require("world_nav")
--   local zone = WorldNav.ZoneWatch.new(120.0, -440.0, 14.0, 8.0, 12.0)
--   local blips = WorldNav.BlipTracker.new()
--   vise.on_tick(function()
--       blips:tick()
--       local ok, px, py, pz = WorldNav.player_coords()
--       if ok and zone:update(px, py, pz) == "entered" then
--           vise.log("Arrived at drop-off!")
--       end
--   end)

local WorldNav = {}

local TWO_PI = math.pi * 2.0
local ZERO_HANDLE = string.rep("\0", 16)
local DEFAULT_GROUND_OFFSETS: { number } = { 2.0, 15.0, 50.0, 150.0, 400.0 }
local DEFAULT_GROUND_CEILINGS: { number } = { 600.0, 1000.0 }
local MIN_VALID_Z = -200.0
local MAX_VALID_Z = 4000.0

-- Binary-verified GTA VI 1.0.2.1 blip style & HUD color hashes (JOAAT32).
WorldNav.BLIP_STYLE_WAYPOINT = 0x85C4987B

WorldNav.COLORS = {
    WHITE = 0x41DD2EAF,
    YELLOW = 0x96085F9C,
    RED = 0x333FC632,
    OBJECTIVE = 0x0490DEB3,
}

export type ZoneState = "entered" | "inside" | "exited" | "outside"

export type ZoneWatchOpts = {
    use_2d: boolean?,
    max_dz: number?,
}

export type GroundProbeOpts = {
    request_collision: boolean?,
    probe_offsets: { number }?,
    fallback_heights: { number }?,
    use_approx_fallback: boolean?,
}

export type BlipOpts = {
    style: number?,
    sprite: number?,
    color: number?,
    scale: number?,
    gps_slot: number?,
    gps_color: number?,
    gps_flags: number?,
}

export type GpsRouteOpts = {
    color: number?,
    flags: number?,
    entity: string?,
}

export type ZoneWatchObject = {
    x: number,
    y: number,
    z: number,
    enter_radius: number,
    exit_radius: number,
    use_2d: boolean,
    max_dz: number?,
    update: (self: ZoneWatchObject, px: number, py: number, pz: number) -> ZoneState,
    is_inside: (self: ZoneWatchObject) -> boolean,
    distance: (self: ZoneWatchObject, px: number, py: number, pz: number) -> number,
    set_center: (self: ZoneWatchObject, x: number, y: number, z: number) -> (),
    reset: (self: ZoneWatchObject) -> (),
}

-- Optional test/host hooks for deterministic offline testing without live game natives.
WorldNav.hooks = {
    player_coords = nil :: (() -> (boolean, number, number, number))?,
    ground_z = nil :: ((x: number, y: number, probe_z: number) -> (boolean, number))?,
    approx_height = nil :: ((x: number, y: number) -> (boolean, number))?,
    add_coord_blip = nil :: ((style: number, x: number, y: number, z: number) -> number?)?,
    add_entity_blip = nil :: ((style: number, entity: string) -> number?)?,
    add_radius_blip = nil :: ((style: number, x: number, y: number, z: number, radius: number) -> number?)?,
    remove_blip = nil :: ((id: number) -> boolean)?,
    blip_exists = nil :: ((id: number) -> boolean)?,
    set_waypoint = nil :: ((x: number, y: number, z: number, flags: number) -> boolean)?,
    clear_waypoint = nil :: (() -> boolean)?,
    start_gps_route = nil :: ((slot: number, color: number, flags: number, x: number, y: number, z: number, entity: string) -> boolean)?,
    stop_gps_route = nil :: ((slot: number) -> boolean)?,
}

local function is_finite(v: unknown): boolean
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function is_valid_handle(h: unknown): boolean
    return type(h) == "string" and #(h :: string) == 16 and h ~= ZERO_HANDLE
end

local function native_ready(): boolean
    return type(vise) == "table"
        and type(vise.native) == "table"
        and type(vise.native.available) == "function"
        and vise.native.available() == true
end

local function has_native(name: string): boolean
    if not native_ready() then
        return false
    end
    if type(vise.native.resolve) ~= "function" then
        return true
    end
    local ok, addr = pcall(vise.native.resolve, name)
    return ok and addr ~= nil
end

-- ============================================================================
-- 1. Pure Math, Distance & GTA VI Radian Heading Helpers
-- ============================================================================

-- 2D horizontal (XY plane) Euclidean distance.
function WorldNav.dist2d(ax: number, ay: number, bx: number, by: number): number
    local dx = bx - ax
    local dy = by - ay
    return math.sqrt(dx * dx + dy * dy)
end

-- 3D Euclidean distance.
function WorldNav.dist3d(ax: number, ay: number, az: number, bx: number, by: number, bz: number): number
    local dx = bx - ax
    local dy = by - ay
    local dz = bz - az
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- Normalizes an angle in radians into [0, 2*pi).
function WorldNav.normalize_heading(rad: number): number
    if not is_finite(rad) then
        return 0.0
    end
    local wrapped = rad % TWO_PI
    if wrapped < 0.0 then
        wrapped += TWO_PI
    end
    return wrapped
end

-- Shortest signed angular delta from `from_rad` to `to_rad` in (-pi, pi].
function WorldNav.angle_delta(from_rad: number, to_rad: number): number
    local diff = (to_rad - from_rad) % TWO_PI
    if diff > math.pi then
        diff -= TWO_PI
    elseif diff < -math.pi then
        diff += TWO_PI
    end
    return diff
end

-- Computes GTA VI heading in RADIANS [0, 2*pi) facing from (ax, ay) toward (bx, by).
-- Convention: 0 = North (+Y), +pi/2 = West (-X), pi = South (-Y), 3*pi/2 = East (+X).
function WorldNav.heading_between(ax: number, ay: number, bx: number, by: number): number
    local dx = bx - ax
    local dy = by - ay
    if dx == 0.0 and dy == 0.0 then
        return 0.0
    end
    return WorldNav.normalize_heading(math.atan2(-dx, dy))
end

-- Offsets a world position along a GTA VI radian heading.
-- `forward` moves ahead (-sin(h), +cos(h)), `right` moves right (+cos(h), +sin(h)), `up` adds to Z.
function WorldNav.offset_from_heading(
    x: number,
    y: number,
    z: number,
    heading_rad: number,
    forward: number,
    right: number?,
    up: number?
): (number, number, number)
    local r = right or 0.0
    local u = up or 0.0
    local s = math.sin(heading_rad)
    local c = math.cos(heading_rad)
    local nx = x - s * forward + c * r
    local ny = y + c * forward + s * r
    local nz = z + u
    return nx, ny, nz
end

-- Returns true if (ax, ay, az) is within `radius` of (bx, by, bz).
-- Defaults to 3D distance when `use_2d ~= true`; pass `use_2d = true` for horizontal-only checks.
function WorldNav.is_within(
    ax: number,
    ay: number,
    az: number,
    bx: number,
    by: number,
    bz: number,
    radius: number,
    use_2d: boolean?
): boolean
    if not is_finite(radius) or radius < 0.0 then
        return false
    end
    local dx = bx - ax
    local dy = by - ay
    if use_2d == true then
        return (dx * dx + dy * dy) <= (radius * radius)
    end
    local dz = bz - az
    return (dx * dx + dy * dy + dz * dz) <= (radius * radius)
end

-- Queries the local player's world coordinates inside `vise.on_tick` -> (ok, x, y, z).
function WorldNav.player_coords(): (boolean, number, number, number)
    if WorldNav.hooks.player_coords ~= nil then
        local ok, valid, x, y, z = pcall(WorldNav.hooks.player_coords)
        if ok and valid == true and is_finite(x) and is_finite(y) and is_finite(z) then
            return true, x, y, z
        end
        return false, 0.0, 0.0, 0.0
    end
    if not native_ready() then
        return false, 0.0, 0.0, 0.0
    end
    local ok_p, ped = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h")
    if not ok_p or not is_valid_handle(ped) then
        return false, 0.0, 0.0, 0.0
    end
    local ok_c, x, y, z = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if not ok_c or not is_finite(x) or not is_finite(y) or not is_finite(z) then
        return false, 0.0, 0.0, 0.0
    end
    return true, x, y, z
end

-- ============================================================================
-- 2. Hysteresis Zone Watcher (`ZoneWatch`)
-- ============================================================================

local ZoneWatch = {}
ZoneWatch.__index = ZoneWatch
WorldNav.ZoneWatch = ZoneWatch

-- Creates a hysteresis zone watcher so arrival/departure events never flicker at the boundary.
-- `exit_radius` is automatically clamped to >= `enter_radius` (defaults to enter * 1.25 + 1.5m).
function ZoneWatch.new(
    x: number,
    y: number,
    z: number,
    enter_radius: number,
    exit_radius: number?,
    opts: ZoneWatchOpts?
): ZoneWatchObject
    local er = if is_finite(enter_radius) and enter_radius > 0.0 then enter_radius else 1.0
    local default_exit = math.max(er * 1.25, er + 1.5)
    local xr = if exit_radius ~= nil and is_finite(exit_radius) then math.max(exit_radius, er) else default_exit
    local o = opts or {}
    local max_dz: number? = if o.max_dz ~= nil and is_finite(o.max_dz) and (o.max_dz :: number) > 0.0
        then o.max_dz
        else nil

    local self: any = setmetatable({
        x = x,
        y = y,
        z = z,
        enter_radius = er,
        exit_radius = xr,
        use_2d = o.use_2d == true,
        max_dz = max_dz,
        _inside = false,
    }, ZoneWatch)
    return self :: ZoneWatchObject
end

function ZoneWatch:distance(px: number, py: number, pz: number): number
    if self.use_2d then
        return WorldNav.dist2d(px, py, self.x, self.y)
    end
    return WorldNav.dist3d(px, py, pz, self.x, self.y, self.z)
end

function ZoneWatch:is_inside(): boolean
    return self._inside == true
end

function ZoneWatch:set_center(x: number, y: number, z: number)
    if is_finite(x) and is_finite(y) and is_finite(z) then
        self.x = x
        self.y = y
        self.z = z
    end
end

function ZoneWatch:reset()
    self._inside = false
end

-- Evaluates position against the hysteresis boundary -> "entered" | "inside" | "exited" | "outside".
function ZoneWatch:update(px: number, py: number, pz: number): ZoneState
    if not (is_finite(px) and is_finite(py) and is_finite(pz)) then
        return if self._inside then "inside" else "outside"
    end
    local d = self:distance(px, py, pz)
    local dz = math.abs(pz - self.z)

    if not self._inside then
        local z_ok = self.max_dz == nil or dz <= (self.max_dz :: number)
        if d <= self.enter_radius and z_ok then
            self._inside = true
            return "entered"
        end
        return "outside"
    end

    local z_exceeded = self.max_dz ~= nil and dz > ((self.max_dz :: number) * 1.25)
    if d > self.exit_radius or z_exceeded then
        self._inside = false
        return "exited"
    end
    return "inside"
end

-- ============================================================================
-- 3. Safe Ground-Z Resolver (call inside `vise.on_tick`)
-- ============================================================================

local function probe_ground_native(x: number, y: number, probe_z: number): (boolean, number)
    if WorldNav.hooks.ground_z ~= nil then
        local ok, hit, gz = pcall(WorldNav.hooks.ground_z, x, y, probe_z)
        if ok and hit == true and is_finite(gz) and gz > MIN_VALID_Z and gz < MAX_VALID_Z then
            return true, gz
        end
        return false, 0.0
    end
    if not native_ready() then
        return false, 0.0
    end
    local out_z = buffer.create(4)
    local out_norm = buffer.create(16)
    local ok, hit = pcall(
        vise.native.call,
        "MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD",
        "v3,buf,buf->b",
        x,
        y,
        probe_z,
        out_z,
        out_norm
    )
    if ok and hit == true then
        local gz = buffer.readf32(out_z, 0)
        if is_finite(gz) and gz > MIN_VALID_Z and gz < MAX_VALID_Z then
            return true, gz
        end
    end
    return false, 0.0
end

local function probe_approx_height(x: number, y: number): (boolean, number)
    if WorldNav.hooks.approx_height ~= nil then
        local ok, hit, az = pcall(WorldNav.hooks.approx_height, x, y)
        if ok and hit == true and is_finite(az) and az > MIN_VALID_Z and az < MAX_VALID_Z then
            return true, az
        end
        return false, 0.0
    end
    if not native_ready() then
        return false, 0.0
    end
    local ok, az = pcall(vise.native.call, "PATH::GET_APPROX_HEIGHT_FOR_POINT", "f32,f32->f32", x, y)
    if ok and is_finite(az) and az > -150.0 and az < 2000.0 then
        return true, az
    end
    return false, 0.0
end

-- Resolves ground elevation at (x, y) using stepped collision probes via
-- `MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD`, falling back to
-- `PATH::GET_APPROX_HEIGHT_FOR_POINT` and finally `fallback_z` / `hint_z`.
-- Returns `(resolved_z, exact_ground_found)`.
function WorldNav.resolve_ground_z(
    x: number,
    y: number,
    hint_z: number?,
    fallback_z: number?,
    opts: GroundProbeOpts?
): (number, boolean)
    local safe_hint = if is_finite(hint_z) then hint_z :: number else 30.0
    local safe_fallback = if is_finite(fallback_z) then fallback_z :: number else safe_hint
    if not (is_finite(x) and is_finite(y)) then
        return safe_fallback, false
    end

    local o = opts or {}
    if o.request_collision ~= false and native_ready() and WorldNav.hooks.ground_z == nil then
        pcall(vise.native.call, "STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", x, y, safe_hint)
    end

    local offsets = o.probe_offsets or DEFAULT_GROUND_OFFSETS
    for _, off in ipairs(offsets) do
        if is_finite(off) then
            local hit, gz = probe_ground_native(x, y, safe_hint + off)
            if hit then
                return gz, true
            end
        end
    end

    local ceilings = o.fallback_heights or DEFAULT_GROUND_CEILINGS
    for _, h in ipairs(ceilings) do
        if is_finite(h) then
            local hit, gz = probe_ground_native(x, y, h)
            if hit then
                return gz, true
            end
        end
    end

    if o.use_approx_fallback ~= false then
        local approx_ok, az = probe_approx_height(x, y)
        if approx_ok then
            return az, false
        end
    end

    return safe_fallback, false
end

-- ============================================================================
-- 4. Tracked Waypoint, GPS Route & Objective Blip Helper (`BlipTracker`)
-- ============================================================================

local BlipTracker = {}
BlipTracker.__index = BlipTracker
WorldNav.BlipTracker = BlipTracker

local all_trackers: { any } = {}
local unload_registered = false

local function ensure_unload_hook()
    if unload_registered then
        return
    end
    if type(vise) == "table" and type(vise.on_unload) == "function" then
        local ok = pcall(vise.on_unload, function(reason: string)
            if reason == "shutdown" then
                return
            end
            for _, tracker in ipairs(all_trackers) do
                tracker:cleanup()
            end
        end)
        if ok then
            unload_registered = true
        end
    end
end

local function blip_still_exists(id: number): boolean
    if WorldNav.hooks.blip_exists ~= nil then
        local ok, alive = pcall(WorldNav.hooks.blip_exists, id)
        return ok and alive == true
    end
    if not native_ready() then
        return false
    end
    local ok_c, bx, by, bz = pcall(vise.native.call, "MAP::GET_BLIP_COORDS", "i32->v3", id)
    if ok_c and (bx ~= 0.0 or by ~= 0.0 or bz ~= 0.0) then
        return true
    end
    local ok_e, alive = pcall(vise.native.call, "MAP::DOES_BLIP_EXIST", "i32->b", id)
    return ok_e and alive == true
end

local function remove_blip_native(id: number): boolean
    if WorldNav.hooks.remove_blip ~= nil then
        local ok, removed = pcall(WorldNav.hooks.remove_blip, id)
        return ok and removed == true
    end
    if not native_ready() then
        return false
    end
    local b = buffer.create(4)
    buffer.writei32(b, 0, id)
    local ok = pcall(vise.native.call, "MAP::REMOVE_BLIP", "buf->", b)
    if not ok then
        return false
    end
    return buffer.readi32(b, 0) == 0
end

local function apply_blip_visuals(id: number, opts: BlipOpts?)
    if opts == nil or not native_ready() or WorldNav.hooks.add_coord_blip ~= nil then
        return
    end
    if opts.sprite ~= nil and is_finite(opts.sprite) then
        pcall(vise.native.call, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, math.floor(opts.sprite), true)
    end
    -- Apply color AFTER sprite because setting a sprite resets the colour override.
    if opts.color ~= nil and is_finite(opts.color) then
        pcall(vise.native.call, "MAP::_BLIP_OVERRIDE_COLOUR", "i32,b,u32->b", id, true, math.floor(opts.color))
    end
    if opts.scale ~= nil and is_finite(opts.scale) and (opts.scale :: number) > 0.0 then
        pcall(vise.native.call, "HUD::SET_BLIP_SCALE", "i32,f32->b", id, opts.scale)
    end
end

-- Creates a new scoped blip, waypoint, and GPS-route tracker.
function BlipTracker.new(): any
    local self: any = setmetatable({
        _blips = {} :: { [number]: boolean },
        _pending_remove = {} :: { [number]: boolean },
        _gps_slots = {} :: { [number]: boolean },
        _owns_waypoint = false,
    }, BlipTracker)
    table.insert(all_trackers, self)
    ensure_unload_hook()
    return self
end

-- Creates a tracked map blip at world coordinates (x, y, z). Returns blip handle or nil.
function BlipTracker:add_coord_blip(x: number, y: number, z: number, opts: BlipOpts?): number?
    if not (is_finite(x) and is_finite(y) and is_finite(z)) then
        return nil
    end
    local style = if opts ~= nil and is_finite(opts.style)
        then math.floor(opts.style :: number)
        else WorldNav.BLIP_STYLE_WAYPOINT

    local id: number? = nil
    if WorldNav.hooks.add_coord_blip ~= nil then
        local ok, res = pcall(WorldNav.hooks.add_coord_blip, style, x, y, z)
        if ok and type(res) == "number" and res ~= 0 then
            id = res
        end
    elseif native_ready() then
        local ok, res = pcall(vise.native.call, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", style, x, y, z)
        if ok and type(res) == "number" and res ~= 0 then
            id = res
        end
    end

    if id == nil then
        return nil
    end

    apply_blip_visuals(id, opts)
    self._pending_remove[id] = nil
    self._blips[id] = true

    if opts ~= nil and opts.gps_slot ~= nil and is_finite(opts.gps_slot) then
        self:start_gps_route(math.floor(opts.gps_slot), x, y, z, {
            color = opts.gps_color or opts.color or WorldNav.COLORS.OBJECTIVE,
            flags = opts.gps_flags,
        })
    end
    return id
end

-- Creates a tracked map blip attached to a 16-byte entity handle. Returns blip handle or nil.
function BlipTracker:add_entity_blip(entity: string, opts: BlipOpts?): number?
    if not is_valid_handle(entity) then
        return nil
    end
    local style = if opts ~= nil and is_finite(opts.style)
        then math.floor(opts.style :: number)
        else WorldNav.BLIP_STYLE_WAYPOINT

    local id: number? = nil
    if WorldNav.hooks.add_entity_blip ~= nil then
        local ok, res = pcall(WorldNav.hooks.add_entity_blip, style, entity)
        if ok and type(res) == "number" and res ~= 0 then
            id = res
        end
    elseif native_ready() then
        local ok, res = pcall(
            vise.native.call,
            "MAP::BLIP_ADD_FOR_ENTITY",
            "u32,h,u32,i32,v3,b->i32",
            style,
            entity,
            0,
            0,
            0.0,
            0.0,
            0.0,
            false
        )
        if ok and type(res) == "number" and res ~= 0 then
            id = res
        end
    end

    if id == nil then
        return nil
    end

    apply_blip_visuals(id, opts)
    self._pending_remove[id] = nil
    self._blips[id] = true

    if opts ~= nil and opts.gps_slot ~= nil and is_finite(opts.gps_slot) then
        self:start_gps_route(math.floor(opts.gps_slot), 0.0, 0.0, 0.0, {
            color = opts.gps_color or opts.color or WorldNav.COLORS.OBJECTIVE,
            flags = opts.gps_flags,
            entity = entity,
        })
    end
    return id
end

-- Creates a tracked circular radius blip on the map. Returns blip handle or nil.
function BlipTracker:add_radius_blip(x: number, y: number, z: number, radius: number, opts: BlipOpts?): number?
    if not (is_finite(x) and is_finite(y) and is_finite(z) and is_finite(radius) and radius > 0.0) then
        return nil
    end
    local style = if opts ~= nil and is_finite(opts.style)
        then math.floor(opts.style :: number)
        else WorldNav.BLIP_STYLE_WAYPOINT

    local id: number? = nil
    if WorldNav.hooks.add_radius_blip ~= nil then
        local ok, res = pcall(WorldNav.hooks.add_radius_blip, style, x, y, z, radius)
        if ok and type(res) == "number" and res ~= 0 then
            id = res
        end
    elseif native_ready() then
        local ok, res = pcall(
            vise.native.call,
            "MAP::BLIP_ADD_FOR_RADIUS",
            "u32,v3,f32,b->i32",
            style,
            x,
            y,
            z,
            radius,
            false
        )
        if ok and type(res) == "number" and res ~= 0 then
            id = res
        end
    end

    if id == nil then
        return nil
    end

    apply_blip_visuals(id, opts)
    self._pending_remove[id] = nil
    self._blips[id] = true
    return id
end

-- Moves an existing blip to new world coordinates.
function BlipTracker:set_blip_coords(id: number, x: number, y: number, z: number): boolean
    if not (is_finite(id) and id ~= 0 and is_finite(x) and is_finite(y) and is_finite(z)) then
        return false
    end
    if not native_ready() then
        return false
    end
    local ok, moved = pcall(vise.native.call, "MAP::SET_BLIP_COORDS", "i32,v3->b", math.floor(id), x, y, z)
    return ok and moved == true
end

-- Removes one tracked (or external) blip cleanly; queues cross-script retries if needed.
function BlipTracker:remove_blip(id: number): boolean
    if not is_finite(id) or id == 0 then
        return false
    end
    local bid = math.floor(id)
    self._blips[bid] = nil
    if remove_blip_native(bid) then
        self._pending_remove[bid] = nil
        return true
    end
    if blip_still_exists(bid) then
        self._pending_remove[bid] = true
        return false
    end
    self._pending_remove[bid] = nil
    return true
end

-- Sets the player's map waypoint using the unpacked 1.0.2.1 ABI (`f32,f32,f32,i32->`).
function BlipTracker:set_waypoint(x: number, y: number, z: number, flags: number?): boolean
    if not (is_finite(x) and is_finite(y) and is_finite(z)) then
        return false
    end
    local fl = if is_finite(flags) then math.floor(flags :: number) else 0
    local ok = false
    if WorldNav.hooks.set_waypoint ~= nil then
        local call_ok, res = pcall(WorldNav.hooks.set_waypoint, x, y, z, fl)
        ok = call_ok and res == true
    elseif native_ready() then
        ok = pcall(vise.native.call, "HUD::_SET_NEW_WAYPOINT_AT_COORD", "f32,f32,f32,i32->", x, y, z, fl)
    end
    if ok then
        self._owns_waypoint = true
    end
    return ok
end

-- Clears the player's active map waypoint.
function BlipTracker:clear_waypoint(): boolean
    self._owns_waypoint = false
    if WorldNav.hooks.clear_waypoint ~= nil then
        local call_ok, res = pcall(WorldNav.hooks.clear_waypoint)
        return call_ok and res == true
    end
    if not native_ready() then
        return false
    end
    local ok = pcall(vise.native.call, "MAP::SET_WAYPOINT_OFF", "->")
    return ok
end

-- Starts a tracked story-style GPS route in slot 1..255 (keeps out of player waypoint slot 0).
function BlipTracker:start_gps_route(
    slot: number,
    x: number,
    y: number,
    z: number,
    opts: GpsRouteOpts?
): boolean
    if not is_finite(slot) then
        return false
    end
    local s = math.floor(slot)
    if s < 0 or s > 255 then
        return false
    end
    if not (is_finite(x) and is_finite(y) and is_finite(z)) then
        return false
    end
    local o = opts or {}
    local color = if is_finite(o.color) then math.floor(o.color :: number) else WorldNav.COLORS.OBJECTIVE
    local flags = if is_finite(o.flags) then math.floor(o.flags :: number) else 0
    local entity = if is_valid_handle(o.entity) then o.entity :: string else ZERO_HANDLE

    local started = false
    if WorldNav.hooks.start_gps_route ~= nil then
        local ok, res = pcall(WorldNav.hooks.start_gps_route, s, color, flags, x, y, z, entity)
        started = ok and res == true
    elseif has_native("VISE::_START_GPS_ROUTE") then
        local ok, dispatched = pcall(
            vise.native.call,
            "VISE::_START_GPS_ROUTE",
            "i32,u32,u32,v3,h->i32",
            s,
            color,
            flags,
            x,
            y,
            z,
            entity
        )
        started = ok and dispatched == 1
    end

    if started then
        self._gps_slots[s] = true
    end
    return started
end

-- Stops a tracked GPS route slot via `PATH::_STOP_ROUTE_IN_GPS_SLOT`.
function BlipTracker:stop_gps_route(slot: number): boolean
    if not is_finite(slot) then
        return false
    end
    local s = math.floor(slot)
    self._gps_slots[s] = nil
    if WorldNav.hooks.stop_gps_route ~= nil then
        local ok, res = pcall(WorldNav.hooks.stop_gps_route, s)
        return ok and res == true
    end
    if not native_ready() then
        return false
    end
    local ok = pcall(vise.native.call, "PATH::_STOP_ROUTE_IN_GPS_SLOT", "i32->", s)
    return ok
end

-- Retries any blips whose removal was deferred across script threads. Call inside `vise.on_tick`.
function BlipTracker:tick()
    if next(self._pending_remove) == nil then
        return
    end
    local pending: { number } = {}
    for id in pairs(self._pending_remove) do
        table.insert(pending, id)
    end
    for _, id in ipairs(pending) do
        if remove_blip_native(id) or not blip_still_exists(id) then
            self._pending_remove[id] = nil
        end
    end
end

-- Returns number of currently tracked live blips.
function BlipTracker:count(): number
    local n = 0
    for _ in pairs(self._blips) do
        n += 1
    end
    return n
end

-- Removes all tracked blips, stops all tracked GPS routes, and clears any waypoint owned by this tracker.
function BlipTracker:cleanup(): number
    local removed = 0
    local ids: { number } = {}
    for id in pairs(self._blips) do
        table.insert(ids, id)
    end
    for _, id in ipairs(ids) do
        self:remove_blip(id)
        removed += 1
    end

    local slots: { number } = {}
    for slot in pairs(self._gps_slots) do
        table.insert(slots, slot)
    end
    for _, slot in ipairs(slots) do
        self:stop_gps_route(slot)
    end

    if self._owns_waypoint then
        self:clear_waypoint()
    end
    return removed
end

-- Default shared tracker convenience wrappers --------------------------------

local default_tracker = BlipTracker.new()
WorldNav.default_blips = default_tracker

function WorldNav.add_coord_blip(x: number, y: number, z: number, opts: BlipOpts?): number?
    return default_tracker:add_coord_blip(x, y, z, opts)
end

function WorldNav.add_entity_blip(entity: string, opts: BlipOpts?): number?
    return default_tracker:add_entity_blip(entity, opts)
end

function WorldNav.add_radius_blip(x: number, y: number, z: number, radius: number, opts: BlipOpts?): number?
    return default_tracker:add_radius_blip(x, y, z, radius, opts)
end

function WorldNav.remove_blip(id: number): boolean
    return default_tracker:remove_blip(id)
end

function WorldNav.set_waypoint(x: number, y: number, z: number, flags: number?): boolean
    return default_tracker:set_waypoint(x, y, z, flags)
end

function WorldNav.clear_waypoint(): boolean
    return default_tracker:clear_waypoint()
end

function WorldNav.start_gps_route(slot: number, x: number, y: number, z: number, opts: GpsRouteOpts?): boolean
    return default_tracker:start_gps_route(slot, x, y, z, opts)
end

function WorldNav.stop_gps_route(slot: number): boolean
    return default_tracker:stop_gps_route(slot)
end

function WorldNav.tick()
    for _, tracker in ipairs(all_trackers) do
        tracker:tick()
    end
end

function WorldNav.cleanup(): number
    local total = 0
    for _, tracker in ipairs(all_trackers) do
        total += tracker:cleanup()
    end
    return total
end

return WorldNav

end)()
local npc=(function()
--!strict
-- VISE Living NPC Spawner & Behavior Director (`scripts/lib/npc_director.luau`)
--
-- Clean-room MIT helper for spawning and managing reactive ambient/mission NPCs
-- on GTA VI 1.0.2.1 (VISE C ABI 1.1):
--   * Model request / load wait / guaranteed release hygiene (`request_model`, `release_model`)
--   * Safe ped spawning via `VISE::_CREATE_PED` with ground-Z snap, visibility restore,
--     optional mission-entity claim, and reactive defaults (`block_non_temp_events = false`)
--   * Both coroutine (`spawn_ped` / `director:spawn`) and non-blocking tick-driven
--     (`director:spawn_async` + `director:tick(dt)`) spawn workflows
--   * Guarded behavior presets (`set_ambient_wander`, `set_scenario`, `set_combat_target`,
--     `set_flee_from_player`, `give_loadout`, `clear_tasks`) that fail gracefully without throwing
--   * Scoped group tracker (`Director.new()`) that cleanly deletes or releases spawned peds
--     on mission completion, abort, or `vise.on_unload`
--
-- Threading Contract:
--   * All spawn, tasking, tick, and cleanup functions call game natives and MUST be called
--     inside `vise.on_tick`.
--   * `director:count()` and `director:pending_count()` are safe to read inside `vise.ui.*`.
--
-- Quick start:
--   local NpcDirector = require("npc_director")
--   local cast = NpcDirector.Director.new()
--   cast:spawn_async({
--       model = "a_m_y_skater_01",
--       x = 120.0, y = -440.0, z = 14.0,
--       behavior = "wander",
--   }, function(ped, err)
--       if ped then
--           vise.log("Spawned living NPC!")
--       end
--   end)
--   vise.on_tick(function(dt)
--       cast:tick(dt)
--   end)

local WorldNav = nav

local NpcDirector = {}

local ZERO_HANDLE = string.rep("\0", 16)
local DEFAULT_MODEL_TIMEOUT_MS = 2500
local DEFAULT_SPAWN_TIMEOUT_MS = 3500
local DEFAULT_SEARCH_RADIUS = 8.0
local POLL_STEP_MS = 50

-- Verified GTA VI 1.0.2.1 64-bit ped model hashes (MurmurHash3_x64_128 low 64 bits).
NpcDirector.PED_MODEL_HASHES = {
    a_m_y_skater_01 = "0x4BEC7AD8E68C98D3",
    player_zero = "0xC2EF4E3028B7EF11",
    player_one = "0x0D55AC9A19F4487A",
}

-- Verified GTA VI 1.0.2.1 weapon loadout & add-reason JOAAT32 hashes.
NpcDirector.LOADOUTS = {
    POLICE_OFFICER = 0xADBC0C67, -- lo_police_officer
    REASON_LOADOUT = 0x066532DD, -- LoadOut
}

export type BehaviorPreset = "wander" | "scenario" | "combat_player" | "flee_player" | "none"

export type SpawnOpts = {
    model: string,
    x: number,
    y: number,
    z: number,
    heading: number?,
    snap_ground: boolean?,
    invincible: boolean?,
    block_non_temp_events: boolean?,
    mission_entity: boolean?,
    visible: boolean?,
    search_radius: number?,
    async_candidates: ((x: number, y: number, z: number, radius: number) -> { string })?,
    timeout_ms: number?,
    tag: string?,
    behavior: BehaviorPreset?,
    scenario: (string | number)?,
    wander_radius: number?,
    loadout: (string | number)?,
    loadout_reason: number?,
}

export type WanderOpts = {
    x: number?,
    y: number?,
    z: number?,
    radius: number?,
    min_length: number?,
    time_between_walks: number?,
    keep_blocking: boolean?,
}

export type ScenarioOpts = {
    duration_ms: number?,
    play_enter_anim: boolean?,
    keep_blocking: boolean?,
}

export type CombatOpts = {
    combat_flags: number?,
    threat_response: number?,
}

export type DirectorOpts = {
    auto_cleanup_on_unload: boolean?,
    default_cleanup_mode: ("delete" | "release")?,
    prune_dead_on_tick: boolean?,
}

-- Optional test/host hooks for deterministic offline testing without live game natives.
NpcDirector.hooks = {
    resolve_model = nil :: ((model: string) -> string)?,
    request_model = nil :: ((hash64: string) -> boolean)?,
    has_model_loaded = nil :: ((hash64: string) -> boolean)?,
    release_model = nil :: ((hash64: string) -> boolean)?,
    create_ped = nil :: ((hash64: string, x: number, y: number, z: number, heading: number) -> boolean)?,
    find_spawned_ped = nil :: ((x: number, y: number, z: number, radius: number, hash64: string) -> string?)?,
    entity_exists = nil :: ((handle: string) -> boolean)?,
    entity_dead = nil :: ((handle: string) -> boolean)?,
    delete_ped = nil :: ((handle: string) -> boolean)?,
    release_ped = nil :: ((handle: string) -> boolean)?,
    player_ped = nil :: (() -> string?)?,
}

local function is_finite(v: unknown): boolean
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function is_valid_handle(h: unknown): boolean
    return type(h) == "string" and #(h :: string) == 16 and h ~= ZERO_HANDLE
end

local function native_ready(): boolean
    return type(vise) == "table"
        and type(vise.native) == "table"
        and type(vise.native.available) == "function"
        and vise.native.available() == true
end

local function has_native(name: string): boolean
    if not native_ready() then
        return false
    end
    if type(vise.native.resolve) ~= "function" then
        return true
    end
    local ok, addr = pcall(vise.native.resolve, name)
    return ok and addr ~= nil
end

local function make_handle_buffer(handle: string): buffer
    local b = buffer.create(16)
    buffer.writestring(b, 0, handle, 16)
    return b
end

local function joaat_or_u32(val: string | number): number?
    if type(val) == "number" then
        if is_finite(val) then
            return math.floor(val)
        end
        return nil
    end
    if type(val) == "string" and #val > 0 then
        if type(vise) == "table" and type(vise.joaat) == "function" then
            local ok, h = pcall(vise.joaat, val)
            if ok and type(h) == "number" then
                return h
            end
        end
    end
    return nil
end

local function normalize_hash64(v: unknown): string?
    if type(v) == "string" then
        local s = v :: string
        if string.match(s, "^0[xX][0-9A-Fa-f]+$") ~= nil then
            return "0x" .. string.upper(string.sub(s, 3))
        end
    elseif type(v) == "number" and is_finite(v) then
        return string.format("0x%016X", math.floor(v :: number))
    end
    return nil
end

local function get_player_ped(): string?
    if NpcDirector.hooks.player_ped ~= nil then
        local ok, p = pcall(NpcDirector.hooks.player_ped)
        if ok and is_valid_handle(p) then
            return p
        end
        return nil
    end
    if not native_ready() then
        return nil
    end
    local ok, ped = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h")
    if ok and is_valid_handle(ped) then
        return ped
    end
    return nil
end

local function entity_exists(handle: string): boolean
    if not is_valid_handle(handle) then
        return false
    end
    if NpcDirector.hooks.entity_exists ~= nil then
        local ok, ex = pcall(NpcDirector.hooks.entity_exists, handle)
        return ok and ex == true
    end
    if not native_ready() then
        return false
    end
    local ok, ex = pcall(vise.native.call, "ENTITY::DOES_ENTITY_EXIST", "h->b", handle)
    return ok and ex == true
end

local function entity_is_dead(handle: string): boolean
    if not is_valid_handle(handle) then
        return true
    end
    if NpcDirector.hooks.entity_dead ~= nil then
        local ok, dead = pcall(NpcDirector.hooks.entity_dead, handle)
        return ok and dead == true
    end
    if not native_ready() then
        return false
    end
    local ok, dead = pcall(vise.native.call, "ENTITY::IS_ENTITY_DEAD", "h->b", handle)
    return ok and dead == true
end

-- ============================================================================
-- 1. Model Hashing, Streaming Request & Release Hygiene
-- ============================================================================

-- Resolves a ped model name (e.g. "a_m_y_skater_01") or "0x..." hex string to a 64-bit hash string.
function NpcDirector.resolve_model_hash(model: string): string?
    if type(model) ~= "string" or #model == 0 then
        return nil
    end
    if NpcDirector.hooks.resolve_model ~= nil then
        local ok, h = pcall(NpcDirector.hooks.resolve_model, model)
        if ok and type(h) == "string" and #h > 0 then
            return h
        end
        return nil
    end
    local existing_hex = normalize_hash64(model)
    if existing_hex ~= nil then
        return existing_hex
    end
    local lower = string.lower(model)
    local known = (NpcDirector.PED_MODEL_HASHES :: { [string]: string })[lower]
    if known ~= nil then
        return known
    end
    if type(vise) == "table" and type(vise.mm3_64) == "function" then
        local ok, h = pcall(vise.mm3_64, lower)
        if ok and type(h) == "string" and #h > 0 then
            return normalize_hash64(h) or h
        end
    end
    return nil
end

local function has_model_loaded_hash(hash64: string): boolean
    if NpcDirector.hooks.has_model_loaded ~= nil then
        local ok, loaded = pcall(NpcDirector.hooks.has_model_loaded, hash64)
        return ok and loaded == true
    end
    if not native_ready() then
        return false
    end
    local ok, loaded = pcall(vise.native.call, "STREAMING::HAS_MODEL_LOADED", "u64->b", hash64)
    return ok and loaded == true
end

-- Requests a model into streaming memory and optionally waits (when `WAIT` is available
-- inside a tick coroutine) up to `timeout_ms`. Returns `(loaded, hash64_or_err)`.
function NpcDirector.request_model(model: string, timeout_ms: number?): (boolean, string)
    local hash64 = NpcDirector.resolve_model_hash(model)
    if hash64 == nil then
        return false, "could not resolve 64-bit model hash for '" .. tostring(model) .. "'"
    end

    if NpcDirector.hooks.request_model ~= nil then
        local ok, accepted = pcall(NpcDirector.hooks.request_model, hash64)
        if not ok or accepted ~= true then
            return false, "model request rejected"
        end
        return has_model_loaded_hash(hash64), hash64
    end

    if not native_ready() then
        return false, "natives unavailable"
    end

    local ok_valid, valid = pcall(vise.native.call, "STREAMING::IS_MODEL_VALID", "u64->b", hash64)
    if ok_valid and valid == false then
        return false, "invalid model hash " .. hash64
    end

    pcall(vise.native.call, "STREAMING::REQUEST_MODEL", "u64->", hash64)
    if has_model_loaded_hash(hash64) then
        return true, hash64
    end

    local limit = if is_finite(timeout_ms) then math.max(0.0, timeout_ms :: number) else DEFAULT_MODEL_TIMEOUT_MS
    local waited = 0.0
    if limit > 0.0 and type(WAIT) == "function" then
        while waited < limit do
            local ok_w = pcall(WAIT, POLL_STEP_MS)
            if not ok_w then
                break
            end
            waited += POLL_STEP_MS
            if has_model_loaded_hash(hash64) then
                return true, hash64
            end
        end
    end

    return has_model_loaded_hash(hash64), hash64
end

-- Releases a model's script streaming reference via `STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED`.
function NpcDirector.release_model(model_or_hash: string): boolean
    local hash64 = NpcDirector.resolve_model_hash(model_or_hash)
    if hash64 == nil then
        return false
    end
    if NpcDirector.hooks.release_model ~= nil then
        local ok, res = pcall(NpcDirector.hooks.release_model, hash64)
        return ok and res == true
    end
    if not native_ready() then
        return false
    end
    local ok = pcall(vise.native.call, "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", hash64)
    return ok
end

-- ============================================================================
-- 2. Behavior Presets & Ped Configuration (all guarded, never throw)
-- ============================================================================

-- Clears ped tasks (`immediate = true` uses `CLEAR_PED_TASKS_IMMEDIATELY`).
function NpcDirector.clear_tasks(ped: string, immediate: boolean?): boolean
    if not entity_exists(ped) or not native_ready() then
        return false
    end
    if immediate == true then
        local ok = pcall(vise.native.call, "TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
        return ok
    end
    local ok = pcall(vise.native.call, "TASK::CLEAR_PED_TASKS", "h,b->", ped, true)
    return ok
end

-- Assigns natural ambient wandering (either in an area or standard city wander).
-- Leaves the ped reactive to world events unless `opts.keep_blocking == true`.
function NpcDirector.set_ambient_wander(ped: string, opts: WanderOpts?): boolean
    if not entity_exists(ped) or not native_ready() then
        return false
    end
    local o = opts or {}
    if o.keep_blocking ~= true then
        pcall(vise.native.call, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, false)
    end
    if is_finite(o.x) and is_finite(o.y) and is_finite(o.z) and is_finite(o.radius) and (o.radius :: number) > 0.0 then
        local min_len = if is_finite(o.min_length) then o.min_length :: number else 2.0
        local pause_s = if is_finite(o.time_between_walks) then o.time_between_walks :: number else 4.0
        local ok = pcall(
            vise.native.call,
            "TASK::TASK_WANDER_IN_AREA",
            "h,v3,f32,f32,f32,b->",
            ped,
            o.x :: number,
            o.y :: number,
            o.z :: number,
            o.radius :: number,
            min_len,
            pause_s,
            false
        )
        return ok
    end
    local speed_or_heading = if is_finite(o.radius) then o.radius :: number else 10.0
    local ok = pcall(vise.native.call, "TASK::TASK_WANDER_STANDARD", "h,f32,i32->", ped, speed_or_heading, 0)
    return ok
end

-- Starts an in-place scenario using the binary-verified 1.0.2.1 hash native
-- `TASK::TASK_START_SCENARIO_IN_PLACE_HASH` (never the unstable legacy 9-cell variant).
function NpcDirector.set_scenario(ped: string, scenario: string | number, opts: ScenarioOpts?): boolean
    if not entity_exists(ped) or not native_ready() then
        return false
    end
    local hash = joaat_or_u32(scenario)
    if hash == nil or hash == 0 then
        return false
    end
    local o = opts or {}
    if o.keep_blocking ~= true then
        pcall(vise.native.call, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, false)
    end
    local duration = if is_finite(o.duration_ms) then math.floor(o.duration_ms :: number) else -1
    local enter_anim = o.play_enter_anim ~= false
    local ok = pcall(
        vise.native.call,
        "TASK::TASK_START_SCENARIO_IN_PLACE_HASH",
        "h,u32,i32,b,u32,f32,b->",
        ped,
        hash,
        duration,
        enter_anim,
        0,
        0.0,
        false
    )
    return ok
end

-- Orders `ped` into combat against `target_ped` via `TASK::TASK_COMBAT_PED`.
function NpcDirector.set_combat_target(ped: string, target_ped: string, opts: CombatOpts?): boolean
    if not entity_exists(ped) or not entity_exists(target_ped) or not native_ready() then
        return false
    end
    local o = opts or {}
    local flags = if is_finite(o.combat_flags) then math.floor(o.combat_flags :: number) else 0
    local response = if is_finite(o.threat_response) then math.floor(o.threat_response :: number) else 16
    local ok = pcall(
        vise.native.call,
        "TASK::TASK_COMBAT_PED",
        "h,h,u32,i32,i32,i32->",
        ped,
        target_ped,
        flags,
        response,
        0,
        0
    )
    return ok
end

-- Orders `ped` to flee from the local player (or an explicit `threat_ped`) via
-- the verified 1.0.2.1 `TASK::TASK_FLEE_PED` (`h,h,i32,u64->`) ABI.
function NpcDirector.set_flee_from_player(ped: string, threat_ped: string?, style_flags: number?): boolean
    if not entity_exists(ped) or not native_ready() then
        return false
    end
    local threat = if is_valid_handle(threat_ped) then threat_ped :: string else get_player_ped()
    if threat == nil or not entity_exists(threat) then
        return false
    end
    local flags = if is_finite(style_flags) then math.floor(style_flags :: number) else 0
    local ok = pcall(
        vise.native.call,
        "TASK::TASK_FLEE_PED",
        "h,h,i32,u64->",
        ped,
        threat,
        flags,
        "0x0000000000000000"
    )
    return ok
end

-- Grants a verified GTA VI 1.0.2.1 weapon collection loadout via
-- `WEAPON::_GIVE_WEAPON_COLLECTION_TO_PED` (`h,u32,u32->`).
function NpcDirector.give_loadout(
    ped: string,
    loadout: string | number,
    reason_hash: number?
): boolean
    if not entity_exists(ped) or not native_ready() then
        return false
    end
    local loadout_hash = joaat_or_u32(loadout)
    if loadout_hash == nil or loadout_hash == 0 then
        return false
    end
    local reason = if is_finite(reason_hash)
        then math.floor(reason_hash :: number)
        else NpcDirector.LOADOUTS.REASON_LOADOUT
    local ok = pcall(
        vise.native.call,
        "WEAPON::_GIVE_WEAPON_COLLECTION_TO_PED",
        "h,u32,u32->",
        ped,
        loadout_hash,
        reason
    )
    return ok
end

-- Applies post-spawn hygiene (visibility, mission claim, ground snap, reactivity, preset).
local function configure_spawned_ped(ped: string, opts: SpawnOpts)
    if not native_ready() then
        return
    end
    -- GTA VI 1.0.2.1 async-spawned peds can arrive hidden; make visible by default.
    if opts.visible ~= false then
        pcall(vise.native.call, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", ped, true)
        pcall(vise.native.call, "ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", ped, 255, false)
    end
    if opts.mission_entity ~= false then
        pcall(vise.native.call, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", ped, true, true)
    end
    if opts.snap_ground ~= false then
        pcall(vise.native.call, "ENTITY::PLACE_ENTITY_ON_GROUND_PROPERLY", "h,b->b", ped, false)
    end
    if opts.invincible == true then
        pcall(vise.native.call, "ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", ped, true)
    end
    -- Default to a reactive living ped (`false`), NOT a frozen statue.
    local block_events = opts.block_non_temp_events == true
    pcall(vise.native.call, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, block_events)

    if opts.loadout ~= nil then
        NpcDirector.give_loadout(ped, opts.loadout, opts.loadout_reason)
    end

    local preset = opts.behavior
    if preset == "wander" then
        NpcDirector.set_ambient_wander(ped, {
            x = opts.x,
            y = opts.y,
            z = opts.z,
            radius = opts.wander_radius,
            keep_blocking = block_events,
        })
    elseif preset == "scenario" and opts.scenario ~= nil then
        NpcDirector.set_scenario(ped, opts.scenario, { keep_blocking = block_events })
    elseif preset == "combat_player" then
        local player = get_player_ped()
        if player ~= nil then
            NpcDirector.set_combat_target(ped, player)
        end
    elseif preset == "flee_player" then
        NpcDirector.set_flee_from_player(ped)
    end
end

-- ============================================================================
-- 3. Ped Spawning (`spawn_ped`) & Async Poll Helper
-- ============================================================================

local function find_matching_ped(
    x: number,
    y: number,
    z: number,
    radius: number,
    target_hash64: string,
    exclude: { [string]: boolean }?
): string?
    if NpcDirector.hooks.find_spawned_ped ~= nil then
        local ok, ped = pcall(NpcDirector.hooks.find_spawned_ped, x, y, z, radius, target_hash64)
        if ok and is_valid_handle(ped) then
            local h = ped :: string
            if exclude == nil or not exclude[h] then
                return h
            end
        end
        return nil
    end

    if not native_ready() then
        return nil
    end

    local out_ped = buffer.create(16)
    local ok, found = pcall(
        vise.native.call,
        "PED::GET_CLOSEST_PED",
        "v3,f32,b,b,buf,b,b,b,b->b",
        x,
        y,
        z,
        radius,
        true,
        true,
        out_ped,
        false,
        false,
        false,
        false
    )
    if not ok or found ~= true then
        return nil
    end

    local candidate = buffer.readstring(out_ped, 0, 16)
    if not is_valid_handle(candidate) then
        return nil
    end
    local player = get_player_ped()
    if player ~= nil and candidate == player then
        return nil
    end
    if exclude ~= nil and exclude[candidate] then
        return nil
    end

    local ok_m, ent_model = pcall(vise.native.call, "ENTITY::GET_ENTITY_MODEL", "h->u64", candidate)
    if ok_m then
        local norm = normalize_hash64(ent_model)
        if norm ~= nil and norm == target_hash64 then
            return candidate
        end
    end
    return nil
end

local function queue_ped_create(
    hash64: string,
    x: number,
    y: number,
    z: number,
    heading_rad: number
): (boolean, string?)
    if NpcDirector.hooks.create_ped ~= nil then
        local ok, accepted = pcall(NpcDirector.hooks.create_ped, hash64, x, y, z, heading_rad)
        if ok and accepted == true then
            return true, nil
        end
        return false, "create_ped hook rejected spawn"
    end
    if not native_ready() then
        return false, "natives unavailable"
    end
    if not has_native("VISE::_CREATE_PED") then
        return false, "VISE::_CREATE_PED unavailable on this build"
    end
    local ok, accepted = pcall(
        vise.native.call,
        "VISE::_CREATE_PED",
        "u64,v3,f32->i32",
        hash64,
        x,
        y,
        z,
        heading_rad
    )
    if ok and accepted == 1 then
        return true, nil
    end
    return false, "VISE::_CREATE_PED did not accept spawn request"
end

-- Spawns a living ped with full model request/wait/release hygiene and ground-Z snap.
-- Note: uses `WAIT()` to poll `VISE::_CREATE_PED` arrival; call from a `vise.on_tick`
-- coroutine, or use `Director:spawn_async()` for non-blocking tick polling.
-- Returns `(ped_handle, nil)` on success, or `(nil, err_reason)` on failure.
function NpcDirector.spawn_ped(opts: SpawnOpts, exclude: { [string]: boolean }?): (string?, string?)
    if type(opts) ~= "table" or type(opts.model) ~= "string" or #opts.model == 0 then
        return nil, "spawn_ped requires opts.model"
    end
    if not (is_finite(opts.x) and is_finite(opts.y) and is_finite(opts.z)) then
        return nil, "spawn_ped requires finite x, y, z coordinates"
    end

    local loaded, hash_or_err = NpcDirector.request_model(opts.model, opts.timeout_ms)
    if not loaded then
        if normalize_hash64(hash_or_err) ~= nil then
            NpcDirector.release_model(hash_or_err)
            return nil, "model did not finish loading: " .. hash_or_err
        end
        return nil, hash_or_err
    end
    local hash64 = hash_or_err

    local spawn_z = opts.z
    if opts.snap_ground ~= false then
        local gz = WorldNav.resolve_ground_z(opts.x, opts.y, opts.z, opts.z)
        spawn_z = gz
    end
    local heading = if is_finite(opts.heading) then opts.heading :: number else 0.0
    local radius = if is_finite(opts.search_radius) and (opts.search_radius :: number) > 0.0
        then opts.search_radius :: number
        else DEFAULT_SEARCH_RADIUS

    local queued, queue_err = queue_ped_create(hash64, opts.x, opts.y, spawn_z, heading)
    if not queued then
        NpcDirector.release_model(hash64)
        return nil, queue_err or "ped spawn failed"
    end

    local ped = find_matching_ped(opts.x, opts.y, spawn_z, radius, hash64, exclude)
    local timeout = if is_finite(opts.timeout_ms)
        then math.max(0.0, opts.timeout_ms :: number)
        else DEFAULT_SPAWN_TIMEOUT_MS
    local waited = 0.0
    if ped == nil and timeout > 0.0 and type(WAIT) == "function" then
        while waited < timeout do
            local ok_w = pcall(WAIT, POLL_STEP_MS)
            if not ok_w then
                break
            end
            waited += POLL_STEP_MS
            ped = find_matching_ped(opts.x, opts.y, spawn_z, radius, hash64, exclude)
            if ped ~= nil then
                break
            end
        end
    end

    -- Always release the streaming model reference once spawn resolves or times out.
    NpcDirector.release_model(hash64)

    if ped == nil then
        return nil, "spawned ped did not arrive before timeout"
    end

    configure_spawned_ped(ped, opts)
    return ped, nil
end

-- ============================================================================
-- 4. Scoped Group & Lifecycle Director (`Director`)
-- ============================================================================

local function delete_ped_native(handle: string): boolean
    if not is_valid_handle(handle) then
        return false
    end
    if NpcDirector.hooks.delete_ped ~= nil then
        local ok, res = pcall(NpcDirector.hooks.delete_ped, handle)
        return ok and res == true
    end
    if not native_ready() then
        return false
    end
    if not entity_exists(handle) then
        return true
    end
    pcall(vise.native.call, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", handle, true, true)
    local b = make_handle_buffer(handle)
    local ok = pcall(vise.native.call, "PED::DELETE_PED", "buf->", b)
    if not ok then
        local b2 = make_handle_buffer(handle)
        ok = pcall(vise.native.call, "ENTITY::DELETE_ENTITY", "buf->", b2)
    end
    return ok
end

local function release_ped_native(handle: string): boolean
    if not is_valid_handle(handle) then
        return false
    end
    if NpcDirector.hooks.release_ped ~= nil then
        local ok, res = pcall(NpcDirector.hooks.release_ped, handle)
        return ok and res == true
    end
    if not native_ready() then
        return false
    end
    if not entity_exists(handle) then
        return true
    end
    local b = make_handle_buffer(handle)
    local ok = pcall(vise.native.call, "ENTITY::SET_PED_AS_NO_LONGER_NEEDED", "buf->", b)
    if not ok then
        local b2 = make_handle_buffer(handle)
        ok = pcall(vise.native.call, "ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", b2)
    end
    return ok
end

type TrackedPed = {
    handle: string,
    tag: string?,
}

type PendingSpawn = {
    id: number,
    opts: SpawnOpts,
    hash64: string,
    spawn_z: number,
    heading: number,
    radius: number,
    stage: "request_model" | "wait_ped",
    elapsed_ms: number,
    timeout_ms: number,
    on_ready: ((ped: string?, err: string?) -> ())?,
    before: { [string]: boolean }?,
    next_scan: number?,
}

local Director = {}
Director.__index = Director
NpcDirector.Director = Director

local all_directors: { any } = {}
local unload_registered = false

local function ensure_unload_hook()
    if unload_registered then
        return
    end
    if type(vise) == "table" and type(vise.on_unload) == "function" then
        local ok = pcall(vise.on_unload, function(reason: string)
            if reason == "shutdown" then
                return
            end
            for _, dir in ipairs(all_directors) do
                if dir._auto_cleanup_on_unload then
                    dir:cleanup(dir._default_cleanup_mode)
                end
            end
        end)
        if ok then
            unload_registered = true
        end
    end
end

-- Creates a scoped NPC group director for a mission, encounter, or ambient cluster.
function Director.new(opts: DirectorOpts?): any
    local o = opts or {}
    local self: any = setmetatable({
        _peds = {} :: { [string]: TrackedPed },
        _pending = {} :: { PendingSpawn },
        _next_req_id = 1,
        _cleanups = 0, -- counts cleanup() calls, so tick() sees one made from a callback
        _auto_cleanup_on_unload = o.auto_cleanup_on_unload ~= false,
        _default_cleanup_mode = (o.default_cleanup_mode or "delete") :: "delete" | "release",
        _prune_dead_on_tick = o.prune_dead_on_tick == true,
    }, Director)
    table.insert(all_directors, self)
    if self._auto_cleanup_on_unload then
        ensure_unload_hook()
    end
    return self
end

function Director:_exclude_map(): { [string]: boolean }
    local map: { [string]: boolean } = {}
    for handle in pairs(self._peds) do
        map[handle] = true
    end
    return map
end

-- Tracks an externally spawned ped handle inside this director.
function Director:track(ped: string, tag: string?): boolean
    if not is_valid_handle(ped) then
        return false
    end
    self._peds[ped] = { handle = ped, tag = tag }
    return true
end

function Director:untrack(ped: string): boolean
    if self._peds[ped] == nil then
        return false
    end
    self._peds[ped] = nil
    return true
end

-- Coroutine-based spawn (uses `WAIT()` while streaming/resolving) and auto-tracks the ped.
function Director:spawn(opts: SpawnOpts): (string?, string?)
    local ped, err = NpcDirector.spawn_ped(opts, self:_exclude_map())
    if ped ~= nil then
        self:track(ped, opts.tag)
    end
    return ped, err
end

-- Queues a non-blocking ped spawn resolved incrementally by `director:tick(dt)`.
-- Returns a request ID (> 0), or 0 if options/model hash are invalid.
function Director:spawn_async(opts: SpawnOpts, on_ready: ((ped: string?, err: string?) -> ())?): number
    if type(opts) ~= "table" or type(opts.model) ~= "string" or #opts.model == 0 then
        if on_ready ~= nil then
            pcall(on_ready, nil, "spawn_async requires opts.model")
        end
        return 0
    end
    if not (is_finite(opts.x) and is_finite(opts.y) and is_finite(opts.z)) then
        if on_ready ~= nil then
            pcall(on_ready, nil, "spawn_async requires finite x, y, z")
        end
        return 0
    end
    local hash64 = NpcDirector.resolve_model_hash(opts.model)
    if hash64 == nil then
        if on_ready ~= nil then
            pcall(on_ready, nil, "could not resolve 64-bit model hash")
        end
        return 0
    end

    local spawn_z = opts.z
    if opts.snap_ground ~= false then
        local gz = WorldNav.resolve_ground_z(opts.x, opts.y, opts.z, opts.z)
        spawn_z = gz
    end
    local heading = if is_finite(opts.heading) then opts.heading :: number else 0.0
    local radius = if is_finite(opts.search_radius) and (opts.search_radius :: number) > 0.0
        then opts.search_radius :: number
        else DEFAULT_SEARCH_RADIUS
    local timeout = if is_finite(opts.timeout_ms) and (opts.timeout_ms :: number) > 0.0
        then opts.timeout_ms :: number
        else DEFAULT_SPAWN_TIMEOUT_MS

    -- Kick off model streaming immediately.
    if NpcDirector.hooks.request_model ~= nil then
        pcall(NpcDirector.hooks.request_model, hash64)
    elseif native_ready() then
        pcall(vise.native.call, "STREAMING::REQUEST_MODEL", "u64->", hash64)
    end

    local req_id = self._next_req_id
    self._next_req_id += 1
    local req: PendingSpawn = {
        id = req_id,
        opts = opts,
        hash64 = hash64,
        spawn_z = spawn_z,
        heading = heading,
        radius = radius,
        stage = "request_model",
        elapsed_ms = 0.0,
        timeout_ms = timeout,
        on_ready = on_ready,
    }
    table.insert(self._pending, req)
    return req_id
end

-- Advances pending async spawns and prunes despawned/dead tracked peds. Call inside `vise.on_tick`.
function Director:tick(dt_seconds: number?)
    local d_sec = if is_finite(dt_seconds) and (dt_seconds :: number) > 0.0
        then math.min(dt_seconds :: number, 0.5)
        else (1.0 / 30.0)
    local dt_ms = d_sec * 1000.0

    -- 1. Advance non-blocking spawns. The list is taken out first: an on_ready callback may
    -- queue new spawns (they go in the fresh list) or call cleanup(), which cancels every
    -- spawn still pending, including the ones this loop has not finished.
    if #self._pending > 0 then
        local pending = self._pending :: { PendingSpawn }
        self._pending = {}
        local cleanups = self._cleanups
        local keep: { PendingSpawn } = {}
        for _, req in ipairs(pending) do
            req.elapsed_ms += dt_ms
            if self._cleanups ~= cleanups then
                table.insert(keep, req) -- cancelled below
            elseif req.stage == "request_model" then
                if has_model_loaded_hash(req.hash64) then
                    local candidates = req.opts.async_candidates
                    if candidates then
                        req.before = {}
                        for _, ped in ipairs(candidates(req.opts.x, req.opts.y, req.spawn_z, req.radius)) do
                            req.before[ped] = true
                        end
                    end
                    local queued, qerr = queue_ped_create(
                        req.hash64,
                        req.opts.x,
                        req.opts.y,
                        req.spawn_z,
                        req.heading
                    )
                    if queued then
                        req.stage = "wait_ped"
                        req.elapsed_ms = 0
                        table.insert(keep, req)
                    else
                        NpcDirector.release_model(req.hash64)
                        if req.on_ready ~= nil then
                            pcall(req.on_ready, nil, qerr or "ped create rejected")
                        end
                    end
                elseif req.elapsed_ms >= req.timeout_ms then
                    NpcDirector.release_model(req.hash64)
                    if req.on_ready ~= nil then
                        pcall(req.on_ready, nil, "model streaming timed out")
                    end
                else
                    table.insert(keep, req)
                end
            else
                local ped: string? = nil
                local candidates = req.opts.async_candidates
                if candidates then
                    if req.elapsed_ms >= (req.next_scan or 0) then
                        req.next_scan = req.elapsed_ms + 240
                        local excluded = self:_exclude_map()
                        for _, candidate in ipairs(candidates(req.opts.x, req.opts.y, req.spawn_z, req.radius)) do
                            if not excluded[candidate] and not (req.before and req.before[candidate]) then
                                local ok, model = pcall(vise.native.call, "ENTITY::GET_ENTITY_MODEL", "h->u64", candidate)
                                if ok and normalize_hash64(model) == req.hash64 then
                                    ped = candidate
                                    break
                                end
                            end
                        end
                    end
                else
                    ped = find_matching_ped(
                        req.opts.x, req.opts.y, req.spawn_z, req.radius, req.hash64, self:_exclude_map()
                    )
                end
                if ped ~= nil then
                    NpcDirector.release_model(req.hash64)
                    configure_spawned_ped(ped, req.opts)
                    self:track(ped, req.opts.tag)
                    if req.on_ready ~= nil then
                        pcall(req.on_ready, ped, nil)
                    end
                elseif req.elapsed_ms >= req.timeout_ms then
                    NpcDirector.release_model(req.hash64)
                    if req.on_ready ~= nil then
                        pcall(req.on_ready, nil, "spawned ped did not arrive before timeout")
                    end
                else
                    table.insert(keep, req)
                end
            end
        end
        if self._cleanups ~= cleanups then
            for _, req in ipairs(keep) do
                NpcDirector.release_model(req.hash64)
            end
        else
            for _, req in ipairs(self._pending :: { PendingSpawn }) do
                table.insert(keep, req)
            end
            self._pending = keep
        end
    end

    -- 2. Prune vanished (or optionally dead) tracked peds.
    local stale: { string } = {}
    for handle in pairs(self._peds) do
        if not entity_exists(handle) then
            table.insert(stale, handle)
        elseif self._prune_dead_on_tick and entity_is_dead(handle) then
            table.insert(stale, handle)
        end
    end
    for _, handle in ipairs(stale) do
        self._peds[handle] = nil
    end
end

-- Returns tracked ped handles (optionally filtered by `tag`).
function Director:peds(tag: string?): { string }
    local out: { string } = {}
    for handle, rec in pairs(self._peds :: { [string]: TrackedPed }) do
        if tag == nil or rec.tag == tag then
            table.insert(out, handle)
        end
    end
    return out
end

function Director:count(): number
    local n = 0
    for _ in pairs(self._peds) do
        n += 1
    end
    return n
end

function Director:pending_count(): number
    return #self._pending
end

-- Releases one ped back to the game's ambient population manager.
function Director:release(ped: string): boolean
    self._peds[ped] = nil
    return release_ped_native(ped)
end

-- Deletes one ped cleanly (claiming mission-entity ownership first to avoid ambient delete hazards).
function Director:delete(ped: string): boolean
    self._peds[ped] = nil
    return delete_ped_native(ped)
end

-- Releases all tracked peds back to world control and cancels pending async spawns.
function Director:release_all(): number
    return self:cleanup("release")
end

-- Cleans up all tracked peds ("delete" by default, or "release" to hand back to ambient world)
-- and releases any in-flight model streaming references.
function Director:cleanup(mode: ("delete" | "release")?): number
    local action = mode or self._default_cleanup_mode
    self._cleanups += 1
    local pending = self._pending :: { PendingSpawn }
    self._pending = {}
    for _, req in ipairs(pending) do
        NpcDirector.release_model(req.hash64)
    end

    local handles: { string } = {}
    for handle in pairs(self._peds) do
        table.insert(handles, handle)
    end
    self._peds = {}

    for _, handle in ipairs(handles) do
        if action == "release" then
            release_ped_native(handle)
        else
            delete_ped_native(handle)
        end
    end
    return #handles
end

return NpcDirector

end)()
local input=(function()
--!strict
-- VISE UI kit: input (`scripts/lib/ui_kit_input.luau`)
--
-- Turns the keyboard and the controller into menu actions, with key repeat on
-- held directions, and tells which device was used last so button hints can
-- show the right names. Sources, in order:
--   1. the game's own control actions (any controller the game reads,
--      PlayStation pads included), when this build's natives are known;
--   2. VISE's XInput pad read (vise.input.pad_*);
--   3. the keyboard (vise.input.is_down).
--
-- Actions: up, down, left, right, accept, back, alt, extra, tab_left,
-- tab_right. Input.poll(dt) once per tick; Input.pressed(action) is true on
-- the tick an action is pressed and on each repeat while it is held.

local Input = {}

local KEYS: { [string]: { string } } = {
    up = { "UP" },
    down = { "DOWN" },
    left = { "LEFT" },
    right = { "RIGHT" },
    accept = { "RETURN" },
    back = { "BACK" },
    alt = { "SPACE" },
    extra = { "F" },
    tab_left = { "Q" },
    tab_right = { "E" },
}

local PAD: { [string]: { string } } = {
    up = { "DPAD_UP" },
    down = { "DPAD_DOWN" },
    left = { "DPAD_LEFT" },
    right = { "DPAD_RIGHT" },
    accept = { "A" },
    back = { "B" },
    alt = { "X" },
    extra = { "Y" },
    tab_left = { "LB" },
    tab_right = { "RB" },
}

-- Names for button hints.
local PAD_NAMES = {
    accept = "A", back = "B", alt = "X", extra = "Y", tab_left = "LB", tab_right = "RB",
    up = "D-pad", down = "D-pad", left = "D-pad", right = "D-pad",
}
local KEY_NAMES = {
    accept = "Enter", back = "Backspace", alt = "Space", extra = "F", tab_left = "Q", tab_right = "E",
    up = "Arrows", down = "Arrows", left = "Arrows", right = "Arrows",
}

-- The game's own control reads. Each entry: a function returning true while
-- the action is held (or nil when unknown). Filled in by Input.use_game_controls.
local game_held: { [string]: () -> boolean } = {}
local game_block: (() -> ())? = nil

local REPEAT_FIRST = 0.38
local REPEAT_NEXT = 0.085
local REPEAT_FAST = 0.045
local FAST_AFTER = 1.6
local REPEATS = { up = true, down = true, left = true, right = true }
local ACTIONS = { "up", "down", "left", "right", "accept", "back", "alt", "extra", "tab_left", "tab_right" }

local state = {
    held = {} :: { [string]: number }, -- seconds held
    next_repeat = {} :: { [string]: number },
    pressed = {} :: { [string]: boolean },
    device = "keyboard",
    stick_dir = nil :: string?,
    keyboard_on = true,
    test = nil :: { [string]: boolean }?,
}
Input.state = state

local function call(f: any, ...): any
    local ok, v = pcall(f, ...)
    return if ok then v else nil
end

local function keyboard_held(action: string): boolean
    if not state.keyboard_on or not (vise and vise.input and vise.input.is_down) then
        return false
    end
    for _, k in ipairs(KEYS[action]) do
        if call(vise.input.is_down, k) == true then
            return true
        end
    end
    return false
end

local function pad_held(action: string): boolean
    if not (vise and vise.input and vise.input.pad_is_down) then
        return false
    end
    for _, b in ipairs(PAD[action]) do
        if call(vise.input.pad_is_down, b) == true then
            return true
        end
    end
    if vise.input.pad_axis and (action == "up" or action == "down" or action == "left" or action == "right") then
        local ly = call(vise.input.pad_axis, "LY") or 0
        local lx = call(vise.input.pad_axis, "LX") or 0
        if action == "up" and ly > 0.6 then
            return true
        elseif action == "down" and ly < -0.6 then
            return true
        elseif action == "left" and lx < -0.6 then
            return true
        elseif action == "right" and lx > 0.6 then
            return true
        end
    end
    return false
end

-- Lets the kit read the game's own controls: `held` maps action names to
-- functions that answer whether that control is held this frame, and `block`
-- (optional) stops the game acting on the menu's controls for this frame.
function Input.use_game_controls(held: { [string]: () -> boolean }, block: (() -> ())?)
    game_held = held
    game_block = block
end

-- Call every tick while a menu has focus so the game does not also act on the
-- presses (the character does not walk, the phone does not open).
function Input.block_game()
    if game_block ~= nil then
        pcall(game_block)
    end
end

-- Test hook: a table of held actions replaces every real source.
function Input.set_test(held: { [string]: boolean }?)
    state.test = held
end

-- Keyboard reads can be switched off (a mod that uses the arrows itself).
function Input.keyboard(on: boolean)
    state.keyboard_on = on
end

-- After a key, the keyboard-to-pad mapper's pad press can outlast the key by a
-- tick: pad reads that soon after a key do not switch the hints to the pad.
local KEY_GRACE = 0.3
local since_key = math.huge

function Input.poll(dt: number)
    table.clear(state.pressed)
    since_key += dt
    local key_now = false
    for _, action in ipairs(ACTIONS) do
        local down = false
        local device: string? = nil
        if state.test ~= nil then
            down = state.test[action] == true
            device = if down then state.device else nil
        else
            -- Keyboard first: the keyboard-to-pad mapper also presses the pad
            -- buttons (and so the game's actions) for mapped keys.
            local g = game_held[action]
            if keyboard_held(action) then
                down, device = true, "keyboard"
                key_now = true
            elseif g ~= nil and call(g) == true then
                down, device = true, if since_key < KEY_GRACE then nil else "pad"
            elseif pad_held(action) then
                down, device = true, if since_key < KEY_GRACE then nil else "pad"
            end
        end
        if down then
            if device ~= nil then
                state.device = device
            end
            local t = state.held[action]
            if t == nil then
                state.held[action] = 0
                state.pressed[action] = true
                state.next_repeat[action] = REPEAT_FIRST
            else
                t += dt
                state.held[action] = t
                if REPEATS[action] and t >= state.next_repeat[action] then
                    state.pressed[action] = true
                    state.next_repeat[action] = t + (if t > FAST_AFTER then REPEAT_FAST else REPEAT_NEXT)
                end
            end
        else
            state.held[action] = nil
            state.next_repeat[action] = nil
        end
    end
    if key_now then
        since_key = 0
    end
end

-- Takes what is held now as already pressed (a menu that just opened must not
-- see the press that opened it).
function Input.settle()
    Input.poll(0)
    table.clear(state.pressed)
    -- nor repeat a direction still held from the screen before (the stick that
    -- pointed at a wheel's choice): it acts again once let go
    for action in pairs(state.held) do
        state.next_repeat[action] = math.huge
    end
end

function Input.pressed(action: string): boolean
    return state.pressed[action] == true
end

function Input.held(action: string): boolean
    return state.held[action] ~= nil
end

-- Swallows an action's press for this tick (a parent widget used it).
function Input.consume(action: string)
    state.pressed[action] = nil
end

-- "pad" or "keyboard": the device of the last press.
function Input.device(): string
    return state.device
end

function Input.set_device(d: string)
    state.device = d
end

-- The button name for an action on the last used device.
function Input.name(action: string): string
    if state.device == "pad" then
        return PAD_NAMES[action] or action
    end
    return KEY_NAMES[action] or action
end

-- Change the keys or pad buttons of an action, e.g. Input.bind("accept", { "RETURN", "SPACE" }).
function Input.bind(action: string, keys: { string }?, pad: { string }?, key_name: string?, pad_name: string?)
    if keys ~= nil then
        KEYS[action] = keys
    end
    if pad ~= nil then
        PAD[action] = pad
    end
    if key_name ~= nil then
        KEY_NAMES[action] = key_name
    end
    if pad_name ~= nil then
        PAD_NAMES[action] = pad_name
    end
    if KEYS[action] == nil then
        KEYS[action] = {}
    end
    if PAD[action] == nil then
        PAD[action] = {}
    end
    if table.find(ACTIONS, action) == nil then
        table.insert(ACTIONS, action)
    end
end

-- A key or pad combo that toggles something (opening a menu): true once per press.
local toggles: { [string]: boolean } = {}
function Input.combo(id: string, key: string?, pad: { string }?): boolean
    local down = false
    if key ~= nil and state.keyboard_on and vise and vise.input and vise.input.is_down then
        down = call(vise.input.is_down, key) == true
        if down then
            state.device = "keyboard"
        end
    end
    if not down and pad ~= nil and #pad > 0 then
        local all = true
        for _, b in ipairs(pad) do
            local g = game_held["raw:" .. b]
            local held = (g ~= nil and call(g) == true)
                or (vise and vise.input and vise.input.pad_is_down and call(vise.input.pad_is_down, b) == true)
            if not held then
                all = false
                break
            end
        end
        if all then
            down = true
            state.device = "pad"
        end
    end
    if state.test ~= nil then
        down = state.test["combo:" .. id] == true
    end
    local was = toggles[id] == true
    toggles[id] = down
    return down and not was
end

return Input

end)()
local gameKit=(function()
--!strict
-- VISE UI kit: the game's side (`scripts/lib/ui_kit_game.luau`)
--
-- What the kit needs from the game, for build 1.0.2.1: menu buttons read through
-- the game's own control actions (so any pad the game reads works, PlayStation
-- pads included, not only the XInput pads vise.input sees), gameplay controls
-- switched off while a menu is open, the screen size, and world-to-screen for
-- pinned labels. ui_kit installs it on the first tick with natives; nothing
-- here is needed offline. Every native below was traced before its first call.

local Input = input

local G = {}

-- Each menu action is read from three action families (GAME_MENU_*,
-- SCRIPT_PAD_*, FRONTEND_*): which ones the game keeps mapped outside its own
-- menus differs, and reading one that is unmapped costs nothing.
local READ: { [string]: { number } } = {
    up = { 0x911CB09E, 0x0DC15ADD, 0x6319DB71 },
    down = { 0x4403F97F, 0xB1DA5574, 0x05CA7C52 },
    left = { 0xAD7FCC5B, 0x1AF81D9E, 0xA65EBAB4 },
    right = { 0x65F9EC5B, 0x82A9B758, 0xDEB34313 },
    accept = { 0x43DBF61F, 0x37933367, 0xC7B5340A },
    back = { 0x308588E6, 0x22A3B800, 0x156F7119 },
    alt = { 0xFBD7B3E6, 0xA4DB0458, 0x6DB8C62F },
    extra = { 0xD596CFB0, 0x771D6E13, 0x7C0162C0 },
    tab_left = { 0xCBD5B26E, 0xE624C062, 0xE885EF16 },
    tab_right = { 0x110AD1D2, 0x91E9231C, 0x17BEC168 },
}
local FAMILY = { "game menu", "script pad", "frontend" }
local RAW: { [string]: string } = {
    DPAD_UP = "up", DPAD_DOWN = "down", DPAD_LEFT = "left", DPAD_RIGHT = "right",
    A = "accept", B = "back", X = "alt", Y = "extra", LB = "tab_left", RB = "tab_right",
}

-- Gameplay actions switched off on pad 0 each tick while a menu is open (and
-- until the menu's buttons are let go after it closes). Never one the kit reads.
local BLOCK: { number } = {
    0x4CF871D0, -- phone
    0x0F39B3D4, -- radar mode
    0x972F8D1E, -- character wheel
    0xE8342FF2, -- multiplayer info
    0x580C4473, -- HUD special
    0xF1301666, -- vehicle headlight
    0xAC4BD4F1, -- wheel menu
    0xD9D0E1C0, -- jump
    0x8FFC75D6, -- sprint
    0xCEFD9220, -- enter vehicle
    0x07CE1E61, -- attack
    0xF84FA74F, -- aim
    0xB2F377E8, -- melee
    0xE30CD707, -- reload
    0xDE794E3E, -- cover
    0xDB096B85, -- duck
    0x06052D11, -- dive
    0x7DCA9C75, -- talk
    0xB73BCA77, -- context
    0xF19BE385, -- context secondary
    0x9469BE68, -- draw weapon
    0xCEE12B50, -- special ability
    0xD0842EDF, -- next weapon
    0xF78D7337, -- previous weapon
    0x7F8D09B8, -- next camera
    0x9959A6F0, -- look behind
    0xF8982F00, -- lock-on
    0xF63A17F9, 0x26A18F47, 0x09A92B8B, -- lock-on options
    0xF6BB7378, 0x424BD2D2, -- interact
    0xFEFAB9B4, -- vehicle exit
    0x63A0D258, -- horn
    0x65D24C98, -- handbrake
    0x22E0F7E7, 0x9785CE13, -- radio
    0x889A626F, -- vehicle weapon
    0x4D8FB4C1, 0xFDA83190, -- move
}

local call = vise.native.call
local tick_id = 0
local cache: { [number]: boolean } = {}
local cache_tick = -1
local seen: { [number]: boolean } = {}
local busy_ref: (() -> boolean)? = nil

local function pressed(hash: number, family: number, action: string): boolean
    if cache_tick ~= tick_id then
        table.clear(cache)
        cache_tick = tick_id
    end
    local v = cache[hash]
    if v == nil then
        local ok, r = pcall(call, "PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, hash)
        v = ok and r == true
        cache[hash] = v
        if v and not seen[hash] then
            -- quiet live data: which families fire, in and out of menus
            seen[hash] = true
            vise.log(string.format("ui_kit: game action %s (%s) fires, menu open: %s", action,
                FAMILY[family], tostring(busy_ref ~= nil and busy_ref())))
        end
    end
    return v
end

local function held_fn(action: string): () -> boolean
    local list = READ[action]
    return function()
        for i, h in ipairs(list) do
            if pressed(h, i, action) then
                return true
            end
        end
        return false
    end
end

local function block()
    for _, h in ipairs(BLOCK) do
        pcall(call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, false)
    end
end

-- The game's own pause look over the world (HUD_PauseMenu in the game's
-- TC_mods_APFX.xml: the effect its pause menu plays), on or off. Played and
-- stopped as the game's scripts do, after asking whether it plays (handlers
-- 0x03C0FC80 / 0x03C17370 / 0x03C0D5F0: a locked call into the effect queue,
-- no script-thread lookups). Returns whether the game took the call.
local PAUSE_LOOK = 0xF4089660 -- joaat("HUD_PauseMenu")
local look_on = false
local said_look: { [string]: boolean } = {}
function G.blur(on: boolean): boolean
    local ok, playing = pcall(call, "GRAPHICS::_IS_ANIMPOSTFX_STACKHASH_PLAYING", "u32->b", PAUSE_LOOK)
    if ok and (playing == true) ~= on then
        ok = pcall(call, if on then "GRAPHICS::_PLAY_ANIMPOSTFX_STACKHASH" else "GRAPHICS::_STOP_ANIMPOSTFX_STACKHASH",
            "u32->", PAUSE_LOOK)
    end
    look_on = on and ok
    local key = tostring(on) .. tostring(ok)
    if not said_look[key] then
        said_look[key] = true
        vise.log(string.format("ui_kit: pause look %s: %s (was playing: %s)", if on then "on" else "off",
            if ok then "ok" else "failed", tostring(playing)))
    end
    return ok
end

-- The screen size in pixels.
function G.screen(): (number?, number?)
    local bw, bh = buffer.create(8), buffer.create(8)
    local ok = pcall(call, "GRAPHICS::GET_ACTUAL_SCREEN_RESOLUTION", "buf,buf->", bw, bh)
    if not ok then
        return nil, nil
    end
    local w, h = buffer.readi32(bw, 0), buffer.readi32(bh, 0)
    if w < 320 or h < 200 or w > 16384 or h > 16384 then
        return nil, nil
    end
    return w, h
end

-- A world point to 0..1 screen coordinates, or nil off screen.
function G.world_to_screen(x: number, y: number, z: number): (number?, number?)
    local bx, by = buffer.create(8), buffer.create(8)
    local ok, on = pcall(call, "GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", x, y, z, bx, by)
    if not ok or on ~= true then
        return nil, nil
    end
    return buffer.readf32(bx, 0), buffer.readf32(by, 0)
end

function G.entity_pos(handle: any): (number?, number?, number?)
    local ok, x, y, z = pcall(call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", handle, true)
    if not ok or type(x) ~= "number" then
        return nil, nil, nil
    end
    return x, y, z
end

-- Where the player's character stands (for labels' distances).
function G.player_pos(): (number?, number?, number?)
    local ok, ped = pcall(call, "PLAYER::PLAYER_PED_ID", "->h")
    if not ok or ped == nil then
        return nil, nil, nil
    end
    return G.entity_pos(ped)
end

-- Hooks the kit up to the game. `busy` answers whether a menu has the controls.
function G.install(ui: any)
    busy_ref = ui.busy
    local held: { [string]: () -> boolean } = {}
    for action in pairs(READ) do
        held[action] = held_fn(action)
    end
    for button, action in pairs(RAW) do
        held["raw:" .. button] = held[action]
    end
    Input.use_game_controls(held, block)
    ui.hooks.screen = G.screen
    ui.hooks.world_to_screen = G.world_to_screen
    ui.hooks.entity_pos = G.entity_pos
    ui.hooks.player_pos = G.player_pos
    if ui.hooks.blur == nil then -- a script (or test) may bring its own
        ui.hooks.blur = G.blur
        -- the kit that took the controls owns the look now: unloading this one
        -- must not stop it
        ui.hooks.blur_handoff = function()
            look_on = false
        end
    end
    -- no front-end sound ids are known for this build: ui.hooks.sound stays unset
    if vise.on_unload ~= nil then
        pcall(vise.on_unload, function(reason: string)
            if reason ~= "shutdown" and look_on then
                pcall(call, "GRAPHICS::_STOP_ANIMPOSTFX_STACKHASH", "u32->", PAUSE_LOOK)
            end
        end)
    end
end

-- Call once per tick before reading (reads are cached for one tick).
function G.next_tick()
    tick_id += 1
end

return G

end)()
return nav,npc,input,gameKit end
-- Native boundary test. The real VISE director and navigation library use an in-memory world.
local cfg=table.clone(Settings)
cfg.startupSeconds=0 -- Existing scenarios assume immediate free roam. See startup.luau.
cfg.arrivalQuiet=0 -- These fixtures teleport to stage encounters. See encounters54.luau for travel pacing.
cfg.hunts=Settings.hunts -- Original operation campaign regression harness. hunt5 uses release settings.
cfg.firstText=0.2
cfg.wars=false
cfg.encounters=false
local S=Systems(World,cfg)
cfg.key="F3" -- these tests press F3
local w=S.new(645)
local store=w
local otherKeys={}
local loadNumber,loadedSlot,unread=1,"CAMP0015",nil
local extraSlots={}
local target
local tick,render,unload,logs,key
local time,game,bank,ids,mission=0,20000,1000,2,false
local p=string.rep("a",16)
local site=World.sites[3]
if not w.job then
    w.options={discovered=true}
    S.discover(w,3)
    S.offer(w,site.x,site.y)
    w.options=nil w.seenSites=nil
end
local player={x=site.x+500,y=site.y,z=site.z,model="0X6B13B6B43F959856"}
local entities={[p]=player}
local markers,credits,tasked=0,0,0
local routes,pinX,pinY=0,nil,nil
local gpsCalls,selectedIcon,custom,indoors,refuseGPS=0,nil,false,false,false
local clears,refuseClear=0,false
local gps={player=1,line=true,started=0,stopped=0}
local blocks,paused,held,repeated=0,0,nil,false
local controls,exclusive,badPad={},{},nil
local prompts={}
-- Game actions are independent of VISE's controller and keyboard state.
local gameButtons,gameAxes={},{}
local focus,visible,meter=false,true,100
local pausedGame,frontEnd,realTime,screenX=false,false,0,.55
local neighbors={}
local function emit(name) error("Extended needs only VISE, but asked a plugin for "..name) end
local function credit(n)
    local ledger=if loadedSlot=="CAMP0015" or extraSlots.shared=="CAMP0015" then store else extraSlots[loadedSlot..".campaign"]
    assert(ledger.transfer.id>0 and ledger.transfer.amount==n)
    n=math.min(2000000-bank,n)
    bank+=n
    if n>0 then credits+=1 end
    return n
end
local labelNames,blips,styles,looks={},{},{},{}
local labelSeq=100
local function findMarker(s)
    for id,blip in pairs(blips) do
        if blip.text and blip.text:find(s,1,true) then return blip,id end
    end
    return nil
end
local function countMarkers()
    local n=0
    for _ in pairs(blips) do n+=1 end
    return n
end
local direct=0
local walkers=0
local objectives={}
local film={made=0}
local talkPrompt
local heard={}
local ordered={}
local roof
local function native(name,sig,...)
    local a,b,c,d,e,f,g=...
    local h=entities[a]
    if name=="0x6A8DA5B50C5DE432" or name=="0xACD84A9C13C36472" then
        local button=name=="0x6A8DA5B50C5DE432"
        if sig~=(if button then "i32,u32->b" else "i32,u32->f32")
            or select("#",...)~=2 or a~=0 or type(b)~="number" then
            badPad=name return
        end
        if controls[b] or prompts[b] or exclusive[b] then return if button then false else 0 end
        return if button then gameButtons[b]==true else gameAxes[b] or 0
    end
    if name=="PAD::DISABLE_CONTROL_ACTION" then
        if sig~="i32,u32,b->" or select("#",...)~=3 or (a~=0 and a~=2) or type(b)~="number" or c~=true then
            badPad=name return
        end
        if a==2 then prompts[b]=true else controls[b]=true end
        blocks+=1
        return
    end
    if name=="PAD::SET_INPUT_EXCLUSIVE" then
        if sig~="i32,u32->" or select("#",...)~=2 or a~=0 or type(b)~="number" then
            badPad=name return
        end
        badPad=name.." must not reserve buttons"
        return
    end
    if name=="CAMERA::IS_GAMEPLAY_CAM_RENDERING" or name=="PLAYER::IS_PLAYER_CONTROL_ON" then return true end
    if name=="CAMERA::CREATE_CAMERA_WITH_PARAMS" then film.made+=1 film.cam=7 return 7 end
    if name=="PLAYER::_REGISTER_STANDALONE_INTERACTION" then assert(not talkPrompt,"two prompts") talkPrompt={h=select(5,...) or e} return 31 end
    if name=="VISE::_SET_INTERACTION_PROMPT_TEXT" then talkPrompt.text=buffer.readstring(b,0,buffer.len(b)-1) return end
    if name=="PLAYER::_GRANT_INTERACTION" then talkPrompt.on=true return end
    if name=="PLAYER::IS_PLAYER_CONTROL_ON" and a==31 then return talkPrompt~=nil end
    if name=="PLAYER::_GET_HAS_INTERACTION_BEEN_COMPLETED" then return talkPrompt~=nil and talkPrompt.done==true end
    if name=="PLAYER::_UNREGISTER_STANDALONE_INTERACTION" then talkPrompt=nil return end
    if name=="CAMERA::SET_CAM_COORD" then film.x,film.y=b,c end
    if name=="CAMERA::DOES_CAM_EXIST" then return film.cam==a end
    if name=="CAMERA::DESTROY_CAM" then film.cam=nil end
    if name=="CAMERA::RENDER_SCRIPT_CAMS" then film.on=a end
    if name=="STREAMING::SET_FOCUS_POS_AND_VEL" then film.focus=true elseif name=="STREAMING::CLEAR_FOCUS" then film.focus=nil end
    if name=="STREAMING::LOAD_SCENE_START_SPHERE" or name=="STREAMING::IS_LOAD_SCENE_LOADED" or name=="ENTITY::HAS_COLLISION_LOADED_AROUND_POSITION" then return true end
    if name=="ENTITY::FREEZE_ENTITY_POSITION" and a==p then film.frozen=b end
    if name=="PED::IS_PED_READY_TO_RENDER" then return h~=nil and not h.unready end
    if name=="MISC::SET_GAME_PAUSED" or name=="PLAYER::SET_PLAYER_CONTROL" then paused+=1 end
    if name=="PATH::GET_SAFE_COORD_FOR_PED" then
        buffer.writef32(e,0,a) buffer.writef32(e,4,b) buffer.writef32(e,8,c) return true
    end
    if name=="TASK::TASK_GO_TO_ENTITY" then ordered[a]="follow"
        walkers+=1
        h.x,h.y=entities[b].x+1,entities[b].y+1
        return
    end
    if name=="MISC::GET_GAME_TIMER" then return time end
    if name=="MISC::_GET_PAUSE_STATE_FLAGS" then return pausedGame end
    if name=="GRAPHICS::_IS_ANIMPOSTFX_STACKHASH_PLAYING" then return frontEnd end
    if name=="PLAYER::PLAYER_PED_ID" then return p end
    if name=="VISE::_GET_BANK_BALANCE" then return bank end
    if name=="VISE::_BANK_ROOM" then return 2000000-bank end
    if name=="VISE::_BANK_CREDIT" then return credit(a) end
    if name=="VISE::_STORY_SAVE_WRITE_COUNT" then return "0" end
    if name=="PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY" then
        if target then buffer.writestring(b,0,target,16) return true end
        return false
    end
    if name=="ENTITY::IS_ENTITY_A_PED" then return h~=nil and not h.object end
    if name=="ENTITY::IS_ENTITY_IN_AIR" then return h.air==true end
    if name=="PED::IS_PED_RAGDOLL" then return h.ragdoll==true end
    if name=="PED::IS_PED_INCAPACITATED" then return h and h.down==true end
    if name=="TASK::IS_PED_GETTING_UP" then return h.rising==true end
    if name=="TASK::IS_PED_IN_WRITHE" then return h.writhe==true end
    if name=="PED::IS_PED_IN_COMBAT" then return h.fighting==true end
    if name=="ENTITY::GET_ENTITY_HEADING" then return 0 end
    if name=="PED::GET_PED_BONE_INDEX" then
        assert(b<=2147483647 and b>=-2147483648)
        return if h and h.pose and h.pose[b] then b%4096 else -1
    end
    if name=="PED::GET_PED_BONE_COORDS" and h and h.pose and h.pose[b] then
        local v=h.pose[b]
        return h.x+v[1],h.y-v[3],h.z+v[2]
    end
    if name=="MISC::_GET_NUMBER_OF_BULLETS_IMPACTED_ENTITY" then return h.impacts or 0 end
    if name=="ENTITY::GET_LAST_ENTITY_TO_DAMAGE_ENTITY" then
        if h.emptySource then return string.rep("\0",16) end
        return h.source or h.hurt
    end
    if name=="PED::GET_PED_CAUSE_OF_DEATH" then return h.cause or 0 end
    if name=="WEAPON::GET_CURRENT_PED_WEAPON" then
        assert(sig=="h,buf,i32,b->b" and a==p and c==0 and d==false)
        if not h.equipped then return false end
        buffer.writeu32(b,0,h.equipped)
        return true
    end
    if name=="WEAPON::IS_PED_ARMED" then return h~=nil and h.gun==true end
    if name=="PED::_IS_PED_INTIMIDATED" then return h and h.intimidated==true end
    if name=="PED::GET_PED_LAST_DAMAGE_BONE" then
        if not h.bone then return false end
        buffer.writeu32(b,0,h.bone)
        return true
    end
    if name=="PED::GET_RELATIONSHIP_BETWEEN_PEDS" then
        if b==p and h then return h.disposition end
        return nil
    end
    if name=="PED::IS_PED_HUMAN" then return not h.animal end
    if name=="PED::IS_PED_MALE" then return not World.womanModel(h.model) end
    if name=="PED::_IS_PED_A_COP" then
        assert(sig=="h->b" and not h.animal)
        h.copChecks=(h.copChecks or 0)+1
        return h.cop==true
    end
    if name=="PED::_GET_IS_PED_SAYING_HELLO_TO_PED" then return h.hello end
    if name=="PED::_GET_IS_PED_INSULTING_PED" then return h.insult end
    if name=="ENTITY::DOES_ENTITY_EXIST" then return h~=nil end
    if name=="ENTITY::IS_ENTITY_DEAD" then return h.dead==true end
    if name=="ENTITY::GET_ENTITY_COORDS" then return h.x,h.y,h.z end
    if name=="CLOCK::_GET_SECONDS_SINCE_BASE_YEAR" then return game end
    if name=="CLOCK::GET_CLOCK_HOURS" then return 16 end
    if name=="VISE::_ADD_CASH" then direct+=1 return -1 end
    if name=="VISE::_SHOW_OBJECTIVE" then
        assert(sig=="buf,i32->u32" and b>0 and b<=10000)
        table.insert(objectives,buffer.readstring(a,0,buffer.len(a)-1))
        return #objectives
    end
    if name=="VISE::_CLEAR_OBJECTIVE" then assert(sig=="u32->b" and a==#objectives) objectives.cleared=a return true end
    if name=="PLAYER::_GET_PLAYER_SPECIAL_ABILITY_METER" then return meter end
    if name=="PLAYER::IS_SPECIAL_ABILITY_ACTIVE" then return focus end
    if name=="ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY" then return visible and a==p or watching==true and b==p end
    if name=="GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD" then
        if not screenX then return false end
        buffer.writef32(d,0,screenX) buffer.writef32(e,0,.49)
        return true
    end
    if name=="INTERIOR::GET_INTERIOR_AT_COORDS" then return if indoors then 45 else 0 end
    if name=="MAP::DOES_BLIP_EXIST" then return blips[a]~=nil end
    if name=="MAP::IS_WAYPOINT_ACTIVE" then return custom end
    if name=="PLAYER::GET_PLAYER_INDEX" then assert(sig=="->i32") return gps.player end
    if name=="MAP::_GET_WAYPOINT_COORDS" then return gps.wx or -10000,gps.wy or -10000,0 end
    if name=="PATH::GET_GPS_BLIP_ROUTE_FOUND" then return gps.line end
    if name=="PATH::_HAS_ROUTE_IN_GPS_SLOT" then return gps.occupied==true end
    if name=="PATH::_IS_PENDING_ROUTE_IN_GPS_SLOT" then return gps.pending==true end
    if name=="VISE::_START_GPS_ROUTE" then
        gps.started+=1
        assert(sig=="i32,u32,u32,v3,h->i32" and a==2 and not gps.occupied and not gps.pending)
        assert(b==0x0490DEB3 and c==0 and type(select(7,...))=="string")
        gps.x,gps.y,gps.z,gps.entity=d,e,f,select(7,...)
        gps.occupied=true
        return 1
    end
    if name=="PATH::_STOP_ROUTE_IN_GPS_SLOT" then
        gps.stopped+=1
        assert(gps.occupied and a==2 and sig=="i32->")
        gps.occupied=false
        return
    end
    if name=="MAP::SET_WAYPOINT_OFF" then
        assert(sig=="->" and select("#",...)==0)
        if refuseClear then error("Cannot clear route") end
        custom=false selectedIcon=nil clears+=1
        return
    end
    if name=="MAP::_IS_STORED_ROUTE_TO_BLIP" then return a==gps.player and selectedIcon==b end
    if name=="MAP::_PLAYER_ADD_ROUTE_TO_BLIP" then
        if refuseGPS then error("Simulated unavailable native") end
        assert(not custom and sig=="i32,i32->" and a==gps.player and blips[b] and blips[b].text)
        selectedIcon=if gps.unstored then nil else b
        gpsCalls+=1
        return
    end
    if name:find("GPS_ROUTE") or name:find("ROUTE_IN_GPS_SLOT") or name:find("WAYPOINT") or name:find("ADD_ROUTE_TO_COORD") then
        routes+=1
        return 0
    end
    if name=="TASK::TASK_WANDER_IN_AREA" and e<=2 then ordered[a]="walk" return end
    if name=="TASK::TASK_WANDER_STANDARD" then ordered[a]="wander" return end
    if name=="MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD" then buffer.writef32(d,0,site.z) return true end
    if name=="ENTITY::GET_ENTITY_FORWARD_VECTOR" then return 0,1,0 end
    if name=="STREAMING::HAS_MODEL_LOADED" then return true end
    if name=="VISE::_CREATE_PED" then
        ids+=1
        entities[string.format("%016d",ids)]={x=b,y=c,z=d,model=a}
        return 1
    end
    if name=="PED::GET_CLOSEST_PED" then
        local who
        for id,row in pairs(entities) do
            if id~=p and math.sqrt((row.x-a)^2+(row.y-b)^2)<d then who=id break end
        end
        if who then buffer.writestring(g,0,who,16) end
        return who~=nil
    end
    if name=="ENTITY::GET_ENTITY_MODEL" then return h.model end
    if name=="PED::DELETE_PED" then entities[buffer.readstring(a,0,16)]=nil return end
    if name=="ENTITY::SET_PED_AS_NO_LONGER_NEEDED" then
        -- Model immediate engine collection after ownership is handed back.
        entities[buffer.readstring(a,0,16)]=nil
        return
    end
    if name=="PED::GET_PED_RELATIONSHIP_GROUP_HASH" then return 777 end
    if name=="PED::SET_PED_RELATIONSHIP_GROUP_HASH" then h.team=b return end
    if name=="TASK::TASK_COMBAT_PED" then tasked+=1 return end
    if name=="ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY" then return h.hurt==b end
    if name=="PED::GET_PED_SOURCE_OF_DEATH" then return h.hurt end
    if name=="PLAYER::GET_PLAYER_WANTED_LEVEL" then return 0 end
    if name=="PED::GET_VEHICLE_PED_IS_USING" then return h.ride or false end
    if name=="ENTITY::GET_ENTITY_SPEED" then return h.speed or 0 end
    if name=="MAP::BLIP_ADD_FOR_COORDS" then
        assert(a~=0x85C4987B,"base waypoint would replace the operation icon")
        markers+=1
        blips[markers]={style=a,x=b,y=c,z=d}
        return markers
    end
    if name=="MAP::_BLIP_SET_TEXT_BY_HASH" then blips[a].text=assert(labelNames[b]) return end
    if name=="MAP::SET_BLIP_COORDS" then blips[a].x=b blips[a].y=c blips[a].z=d return true end
    if name=="MAP::REMOVE_BLIP" then blips[buffer.readi32(a,0)]=nil buffer.writei32(a,0,0) return end
    if name=="MAP::GET_BLIP_COORDS" then
        local row=blips[a]
        if row then return row.x,row.y,row.z end
        return 0,0,0
    end
    if name:find("MAP::BLIP_ADD") then markers+=1 return markers end
    return false
end
local drawn={}
local sw,sh=1280,720
local function bounds(x,y,width,height)
    assert(x>=-1 and y>=-1 and x+width<=sw+1 and y+height<=sh+1,"outside viewport")
end
local function measure(s,id)
    local px=id or 13
    return #s*px*.49,px
end
local scripts={{name="PerpetuityExtended.luau"},{name="InPerpetuity.luau"}}
local later
local fake={
    perf={now_ms=function() return realTime end,stats=function() return {scripts=scripts} end},
    storage={get=function(k)
        local key=k:match("^CAMP0015%.(.+)$")
        if not key then return extraSlots[k] end
        return if key==cfg.saveKey then store else otherKeys[key]
    end,set=function(k,v) require("./lib/vise-storage").check(k,v)
        local key=k:match("^CAMP0015%.(.+)$")
        if not key then extraSlots[k]=v
        elseif key==cfg.saveKey then store=v else otherKeys[key]=v end
        return true
    end},
    native={resolve=function() return 1 end,call=native,available=function() return true end},
    ui={on_hud=function(fn)
        render=function() fn() later(fn) end
    end,viewport_size=function() return sw,sh end,
        load_font=function(path,size) return size end,
        draw_rect=bounds,draw_line=function(x,y,u,v) bounds(x,y,0,0) bounds(u,v,0,0) end,
        measure_text=measure,draw_text=function(x,y,s,r,g,b,a,id)
            bounds(x,y,measure(s,id))
            table.insert(drawn,s)
        end},
audio={play=function(path) heard[#heard+1]=path:match("Audio/(%w+)%.wav$") return true end},
    events={on=function(name,fn) neighbors[name]=fn end,emit=function(name,value)
        neighbors.heard=neighbors.heard or {}
        if name:find("^perpetuityextended:") and name~="perpetuityextended:menu" then table.insert(neighbors.heard,{name=name:sub(20),job=value}) return 0 end
        if name~="perpetuityextended:menu" then neighbors.wrong=name end
        neighbors.open=value.open
    end},
    exports={provide=function(name,fn) neighbors[name]=fn end},
    gameui={
        save_get=function(name)
            assert(name=="Perpetuity Extended")
            return loadNumber,if unread then nil else loadedSlot,unread
        end,
        save_set=function(_,gen,tag)
            if gen~=loadNumber or unread then return false,"not_found" end
            loadedSlot=tag
            return true
        end,
        text_key=function(s) labelSeq+=1 labelNames[labelSeq]=s return labelSeq end,
        text_key_release=function(i) labelNames[i]=nil return true end,
        map={style_add=function(name,v)
            assert(v.parent and v.sprite and v.sprite_color)
            looks[name]=v
            if not styles[name] then styles[name]=v.sprite_color end
            return styles[name]
        end},
        mission_flag=function()return mission end},
    on_tick=function(fn)tick=fn end,on_unload=function(fn)unload=fn end,
    input={just_pressed=function(k)return k==key end,is_down=function(k)return k==held end,
        pad_is_down=function(k)return k==held end,pad_just_pressed=function(k)return k==key end},
    log=function(s) logs=s end}
local nav,npc,input,gameKit=getLibs(fake)
local gtaPhone=require("./lib/vise-phone")(fake)
local function john()
    for id,c in pairs(gtaPhone.contacts) do if c.name=="John Dog" then return id end end
end
local function texts()
    local c=john() and gtaPhone.chat(john())
    return if c then c.bubbles else {},if c then table.concat(c.replies," | ") else ""
end
-- Look at a page once its fade is over. The clock has to move for that.
later=function(fn)
    local now=fake.perf.now_ms
    fake.perf.now_ms=function() return now()+150 end
    drawn={} fn()
    fake.perf.now_ms=now
end
Start(fake,World,cfg,S,Interface,nav,npc,input,gameKit)
local function advance(n,k)
    key=k
    for _=1,n do
        if not repeated then time+=125 end
        table.clear(controls)
        table.clear(prompts)
        table.clear(exclusive)
        tick(0.125)
        assert(not badPad,"Unexpected PAD arguments for "..tostring(badPad))
        drawn={}
        render()
        key=nil
        assert(not table.find(drawn,"Perpetuity Extended paused"),tostring(logs))
    end
end
local function sees(label)
    if label:find("Takeover ",1,true)==1 then
        assert(table.concat(drawn," "):gsub("%s+"," "):find(label:gsub("%s+"," "),1,true),label)
        return
    end
    assert(table.find(drawn,label),label.." missing: "..table.concat(drawn," / "))
end
local function checkCredit(amount)
    assert(w.receipt and w.receipt.amount==amount)
    local before=bank
    advance(1,cfg.key)
    local text=table.concat(drawn," ")
    assert(text:find("Last credit",1,true) and text:find("$"..amount,1,true),text)
    advance(1,"Q") sees("Operation icons") sees("Last credit")
    advance(1,"Q") sees("Open News")
    advance(1,"DOWN")
    text=table.concat(drawn," ")
    assert(not text:find("Last credit",1,true) and not text:find("EARNINGS",1,true) and not table.find(drawn,"BuckMe"))
    advance(1,"BACKSPACE")
    assert(bank==before and not table.find(drawn,"Options"))
end
local function checkCapture()
    for _,h in ipairs({0xD9D0E1C0,0x8FFC75D6,0xCEFD9220,0xDD833287,0x72C288E6,0xB73BCA77,0xFEFAB9B4}) do
        assert(controls[h] and prompts[h],string.format("Button leaked on gameplay or frontend %08X",h))
    end
    for _,h in ipairs({0x080B8809,0xAC4BD4F1,0xD0842EDF,0xF78D7337,0x9469BE68}) do
        assert(prompts[h] and controls[h],"Selection action not captured")
    end
    -- Both movement axes, arrow keys, camera, driving, context and HUD.
    for _,h in ipairs({0x4D8FB4C1,0xFDA83190,0x8FD015D8,0x7065027D,0xA987235F,0xD2047988,
            0x5B9FD4E2,0x6E1F639B,0x3BD38D43,0x5181713D,0x3B24C470,0x4CF871D0}) do
        assert(controls[h],string.format("Unblocked gameplay action %08X",h))
    end
    for _,h in ipairs({0x43DBF61F,0x308588E6,0xB1DA5574,0x37933367,0x8CFFE0A1,0x91E9231C,0x89EA3FA5,
            0x4403F97F,0xD04E9FE2,0xAD7FCC5B,0x65F9EC5B,0xE624C062,0x22A3B800,0x1F8EEF84,0x5418D8AB,
            0x911CB09E,0xCBD5B26E,0x110AD1D2,0x6319DB71,0x05CA7C52,0xA65EBAB4,0xDEB34313,
            0xC7B5340A,0x156F7119,0xE885EF16,0x17BEC168,0xFBD7B3E6,0x771D6E13,0x8CC9CD42}) do
        assert(not controls[h] and not prompts[h] and not exclusive[h],string.format("Blocked menu input %08X",h))
    end
    assert(paused==0)
end
local function checkRelease()
    checkCapture()
    for _=1,3 do advance(1) checkCapture() end
    held=nil advance(1)
    local count=blocks
    advance(2)
    assert(blocks==count and not next(prompts) and not next(exclusive) and not table.find(drawn,"Options"))
end
local hook
fake.spawn={on_ped=function(f) hook=f return 1 end}
advance(30)
assert(not hook and #objectives==0 and markers==0 and not next(controls),"both mods ran together")
sees("Perpetuity Extended")
assert(table.concat(drawn," "):find("The original Perpetuity is on",1,true))
-- A save that can't be read must never start or replace a campaign.
unread="not_read"
scripts[2]=nil
advance(45)
assert(not hook and extraSlots.campaigns==nil and loadedSlot=="CAMP0015")
assert(table.concat(drawn," "):find("couldn't read this story save",1,true))
unread=nil loadNumber+=1
advance(16)
assert(hook and not table.concat(drawn," "):find("The original Perpetuity is on",1,true))
print("PASS Extended waits for the original and for an unreadable save, then starts with VISE alone")
advance(4)
local function civilians(x,y,z)
    for n=0,7 do
        assert(not hook({source="game_hook",x=x+32+n*4,y=y,z=z,model="0xFD8BE3600D59CC8B"}))
    end
end
assert(hook and w.job and w.job.site==(if cfg.hunts then 0 else 3))
assert(not table.find(drawn,"New message from John Dog"),"resume replayed an old offer")
-- Full production campaign plus VISE director on a flat mock section of Leonida.
local j=assert(w.job)
local h=assert(j.hunt)
assert(cfg.hunts and not j.active and j.owner=="Civilian" and j.site==0)
-- Old districts had a smaller circle. Loading an active or deferred contract
-- upgrades its radius once, retaining the target and any recognition state.
do
    local saved={bases={},rosterVersion=2,job=table.clone(j),retired=table.clone(j)}
    for _,copy in ipairs({saved.job,saved.retired}) do
        copy.hunt=table.clone(h)
        copy.hunt.radius=h.radius/1.5
    end
    saved.job.active=true
    saved.retired.status="Passed"
    S.updateNames(saved)
    S.updateNames(saved)
    for _,copy in ipairs({saved.job,saved.retired}) do
        assert(copy.hunt.radius==h.radius and copy.uid==j.uid and not copy.hunt.found)
    end
end
if recovery then
    -- The first release could never stage a party here when the pedestrian
    -- queries returned no route. Exercise the truck stop in the real director.
    h.x,h.y,h.z,h.radius,h.index,h.seed,h.label=-3271.6,-2961.4,8.8,165,43,1680255121,"Leonida Truck Stop"
end
local view,draw=nil,Interface.draw
Interface.draw=function(ui,v) view=v draw(ui,v) end
local function PIC() end
local function enter(k) advance(1,k) advance(1) end
-- Walk to a setting the way a player would, by its name and never its number.
local function setting(page,name)
    if not view.settings then enter("Q") end
    if view.page and view.page~=page then enter("BACKSPACE") end
    if view.tabs then enter("ENTER") end
    local function pick(want)
        if view.cards then -- two to a row
            local n for i,r in ipairs(view.settings) do if r[1]==want then n=i end end
            for _=1,4 do local a,b=math.ceil(view.selected/2),math.ceil(n/2) if a>b then enter("UP") elseif a<b then enter("DOWN") end end
            if view.selected<n then enter("RIGHT") elseif view.selected>n then enter("LEFT") end
            assert(view.selected==n and not view.tabs) return
        end
        for _=1,30 do if view.settings[view.selected][1]==want then return end enter("DOWN") end
        for _=1,30 do if view.settings[view.selected][1]==want then return end enter("UP") end
        error(want.." is not on this page")
    end
    if not view.page then pick(({screen="Look and screen",jobs="Jobs and alerts",controls="Controls",tours="Walkthroughs",compat="Compatibility",about="About and restart"})[page]) enter("ENTER") end
    assert(view.page==page)
    pick(name)
    return view.settings[view.selected]
end
local function gameplay()
    enter("F3") enter("Q")
    if view.tabs then enter("ENTER") end
    assert(view.selected==1 and view.settings[1][1]=="Gameplay")
    enter("ENTER")
    assert(view.featureGroups and view.settings[1][1]=="Contracts only")
    sees("Contracts only")
end
do
    enter("F3") enter("Q")
    if view.tabs then enter("ENTER") end
    assert(#view.settings==7 and view.settings[1][1]=="Gameplay" and not view.page)
    local r=setting("about","Version")
    assert(view.version==r[2] and r[2]:find("^1%.0%.0 RC%d+$"),r[2])
    assert(r[3]:find(r[2].." is built on Perpetuity 0.5.16 by wShimp",1,true))
    sees("Playing") sees("Campaign 15")
    enter("DOWN") enter("DOWN")
    assert(view.settings[view.selected][1]=="Use for every save" and view.settings[view.selected][2]=="Off")
    enter("ENTER") assert(view.settings[view.selected][2]=="On","the shared campaign switch did nothing")
    enter("ENTER") assert(view.settings[view.selected][2]=="Off")
    enter("DOWN") assert(view.settings[view.selected][1]=="Start a new campaign" and view.primary=="Start over")
    enter("ENTER") assert(view.primary=="Confirm" and view.back=="Cancel") enter("BACKSPACE") assert(view.page=="about" and view.primary=="Start over")
    enter("DOWN")
    assert(view.settings[view.selected][1]=="Restart mod" and view.primary=="Restart")
    enter("ENTER") assert(view.primary=="Confirm" and view.back=="Cancel")
    enter("BACKSPACE") assert(view.page=="about" and view.primary=="Restart","cancel left the restart armed")
    enter("BACKSPACE") assert(not view.page and view.settings[view.selected][1]=="About and restart","back lost the place")
    enter("F3")
    print("PASS Options shows this mod's own version, credit and campaign")
end
do
    gameplay()
    enter("DOWN") enter("A")
    assert(view.settings[2][2]=="Off" and store.features.contracts==false)
    enter("B")
    assert(view.settings and not view.featureGroups and view.selected==1)
    enter("F3") enter("F3")
    assert(view.row.status=="Paused" and not view.primary)
    enter("RIGHT") enter("ENTER")
    assert(w.job==j and not j.active and w.dogSent==1)
    enter("F3")
    gameplay() enter("DOWN") enter("ENTER")
    assert(view.settings[2][2]=="On" and w.job==j)
    enter("BACKSPACE") enter("F3")
    print("PASS hold and resume the exact same unanswered letter with keyboard and controller")
end
enter("F3")
assert(view.pane=="actions" and not view.tabs,"the menu should be ready to use")
enter("LEFT")
assert(view.pane=="list")
enter("RIGHT")
assert(view.pane=="actions")
sees("Take the job")
assert(view.enclosure:find(j.name,1,true) and view.enclosure:find(h.label,1,true))
assert(view.contract.tier==1 and view.contract.group=="2 guards")
-- The letter never says what the job is. The card has to.
assert(view.answer and view.answer.title=="What to do","offer has no plain instruction")
assert(view.answer.body:find("Kill "..j.name.." for $",1,true) and view.answer.body:find("Take the job",1,true))
sees("Get clear") sees("Not now") sees("John checks back later.")
assert(#objectives==0,"an offer already has its own alert")
do
    local said,replies=texts()
    assert(said[#said]:find("Neutralize "..j.name..". He",1,true)==1 and said[#said]:find(h.label,1,true) and said[#said]:find("It pays $",1,true) and #said>=2 and said[1]:find("You don't know me",1,true)==1 and replies=="I'll do it | Who are they? | What pays extra? | Not now",replies.." / "..table.concat(said," / "))
    assert(#gtaPhone.notices==0,"loading a save replayed an old offer")
end
enter("ENTER")
assert(j.active)
assert(view.answer.body=="Go to "..h.label.." and search the area. The letter ends with directions.",view.answer.body)
local reminder="John's texts and Contracts have the directions."
assert(view.jobHint==reminder and view.enclosure:find("I'd start",1,true))
assert(w.feed[1].text==reminder,"Accept should refer to the email")
do
    local said,replies=texts()
    assert(said[#said]=="me: I'll do it" and replies=="","he answered at once") advance(80) said,replies=texts()
    local go="Go to "..h.label.." and search the area."
    assert(said[#said-1]:sub(-#go)==go and said[#said-2]=="me: I'll do it" and said[#said]:find("I'd start",1,true)==1 and replies:find("^What now%? | What pays extra%?") and replies:find("I can't do this one",1,true),replies.." / "..table.concat(said," / "))
end
sees("GPS area")
enter("ENTER")
assert(gpsCalls>0 or routes>0)
local tasks={}
local seats
local models={}
local binoculars,fov=0x9B1C613C,55
local ground=if recovery then "missing" else "normal"
local streetProbe,upperProbe=false,false
local routeQueries=0
fake.perf.now_ms=function() return time end
local phoneCall=fake.native.call
fake.native.call=function(name,sig,...)
    if name:find("^VISE::_SMS_") or name=="VISE::_PHONE_NOTIFY" then return phoneCall(name,sig,...) end
    local a,b,c,d,e,f=...
    if name=="MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD" then
        if roof then
            -- A solid building: only its roof answers there.
            local level=if (a-roof.x)^2+(b-roof.y)^2<27^2 then roof.z else roof.street
            if c<level then return false end
            buffer.writef32(d,0,level) buffer.writef32(e,8,1) return true
        end
        if ground=="missing" then return false end
        local z=if ground=="normal" then h.z else h.z-5
        if ground=="stacked" then
            -- Gino's street looks level at every nearby sample. Only the
            -- higher probe sees a second surface covering that same spot.
            z=h.z-1
            if c>=z+12 then upperProbe=math.abs(c-z-18)<.01 z=h.z+6 else streetProbe=true end
        elseif ground=="roof" then z=h.z+7
        elseif ground=="edge" and math.abs(c-(z+1.9))<.05 then z+=.6 end
        buffer.writef32(d,0,z) buffer.writef32(e,8,if ground=="steep" then .5 else 1) return true
    elseif recovery and (name=="PATH::GET_SAFE_COORD_FOR_PED" or name=="PATH::_FIND_CLOSEST_NAVMESH_POINT") then
        routeQueries+=1
        if name=="PATH::GET_SAFE_COORD_FOR_PED" then return false end
        return 0,0,0
    elseif recovery and name=="INTERIOR::GET_INTERIOR_AT_COORDS" then
        return if ground=="inside" then 19 elseif ground=="actual" or ground=="stacked" or ground=="conflict" then 89089 else 0
    elseif recovery and name=="INTERIOR::IS_COLLISION_MARKED_OUTSIDE" then return ground~="inside"
    elseif recovery and name=="INTERIOR::GET_INTERIOR_FROM_COLLISION" then return if ground=="conflict" then 89089 else 0
    elseif name=="ENTITY::IS_ENTITY_ON_SCREEN" then return true
    elseif name=="CAMERA::GET_FINAL_RENDERED_CAM_FOV" then return fov
    elseif name=="CAMERA::GET_FINAL_RENDERED_CAM_COORD" then return player.x,player.y,player.z
    elseif name=="CAMERA::GET_FINAL_RENDERED_CAM_ROT" then return 0,0,0
    elseif name=="TASK::TASK_COMBAT_PED" then tasks[a]=b
    elseif name=="TASK::TASK_USE_NEAREST_SCENARIO_TO_COORD" then seats=seats or {} table.insert(seats,a) return
    elseif name=="PED::IS_PED_USING_ANY_SCENARIO" then return true
    elseif name=="PED::IS_PED_HUMAN" then return true
    elseif name=="PED::GET_PED_MAX_HEALTH" then return entities[a].cap or 100
    elseif name=="PED::SET_PED_MAX_HEALTH" then entities[a].cap=b return
    elseif name=="ENTITY::GET_ENTITY_HEALTH" then return entities[a].hp or 100
    elseif name=="ENTITY::SET_ENTITY_HEALTH" then entities[a].hp=b return end
    return native(name,sig,...)
end
local old=w.bases[3].head.uid
player.x,player.y,player.z=h.x,h.y-100,h.z
if recovery then
    h.guards=3
    j.chapter,j.name,j.rank,j.model=19,"Tobias Kline","Captain","0x3B629271B16A085E"
    player.z=h.z-5
    local begin=ids
    advance(35)
    enter("F3")
    if view.tabs then enter("ENTER") end
    if view.pane=="list" then enter("RIGHT") end
    assert(view.retrySpawn and view.pane=="actions")
    sees("Retry spawn")
    enter("RIGHT") assert(view.choice==1)
    for _,case in ipairs({"missing","inside","conflict","roof","edge","steep"}) do
        ground=case enter("ENTER") advance(4)
        assert(not h.found and j.active and ids==begin and view.choice==1,case)
    end
    assert(routeQueries>0)
    ground="stacked" player.z=h.z-1
    enter("ENTER") advance(8)
    assert(streetProbe and upperProbe,"stacked terrain needs both a street and an overhead probe")
    assert(ids==begin and not h.guard1 and not h.guard2 and not h.guard3 and j.active and not h.found,
        "Gino's party spawned under a second surface")
    player.z=h.z-5
    ground="actual"
    enter("ENTER") enter("ENTER")
    advance(45)
    assert(ids==begin+4 and not h.found and not h.lastX and j.active,"manual retry leaked or duplicated")
    assert(h.guard1 and h.guard2 and h.guard3 and not h.guard4)
    enter("ENTER") advance(8)
    assert(ids==begin+4 and h.field and view.jobHint==reminder)
    assert(view.enclosure:find("Look "..h.field:gsub("the pin",h.label),1,true),"Missing corrected address in the letter")
    local reminders=0
    for _,item in ipairs(w.feed) do
        assert(not item.text:find("the pin",1,true),"Direction leaked outside the letter")
        if item.text==reminder then reminders+=1 end
    end
    assert(reminders==2,"Expected reminders on acceptance and arrival")
    enter("RIGHT") assert(view.choice==2)
    enter("LEFT") assert(view.choice==1)
    enter("F3")
    for id,e in pairs(entities) do
        if id~=p then assert(math.abs(e.z-player.z)<.02,"landmark height used") end
    end
    print("PASS truck stop, no path, unsafe terrain, newer measured level, repeated F3 retry, no duplicates or free sighting")

    -- The measured diner exterior returns a building ID even in the road.
    player.x+=600 advance(8)
    h=table.clone(require("../src/venues")[37])
    assert(h.poi==523)
    h.seed,h.index,h.guards,h.edition=441495412,37,3,2
    j.hunt,j.name,j.chapter,j.model=h,"Amir Saad",32,"0x58F87C69C353258B"
    player.x,player.y,player.z=-5165.8,6935.2,35.8
    local dinerBase=fake.native.call
    local count=ids
    fake.native.call=function(name,sig,...)
        local x,y,z,d,e=...
        if name=="MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD" then
            buffer.writef32(d,0,38.2) buffer.writef32(e,8,1) return true
        elseif name=="INTERIOR::GET_INTERIOR_AT_COORDS" then return if x>h.x then 256513 else 89089
        elseif name=="INTERIOR::IS_COLLISION_MARKED_OUTSIDE" then return true
        elseif name=="INTERIOR::GET_INTERIOR_FROM_COLLISION" then return 0 end
        return dinerBase(name,sig,...)
    end
    advance(55)
    assert(ids==count+4 and h.guard1 and h.guard2 and h.guard3 and not h.found and j.active,"diner exterior rejected")
    print("PASS Amir Saad and three guards at Lennie's, exterior overlapping interior volumes")
    fake.native.call=dinerBase
    ground="normal"

    -- Replay Gino's with the street unloaded over a flat garage floor.
    -- Seed 670570 starts at -963.09, -1010.88, exactly the reported bad spot.
    player.x+=600 advance(8)
    h=table.clone(require("../src/venues")[23])
    assert(h.poi==460 and h.radius==145 and h.limit==36)
    h.seed,h.index,h.guards,h.edition=670570,23,3,2
    j.hunt=h
    player.x,player.y,player.z=h.x,h.y-100,h.z
    local savedNative=fake.native.call
    local firstX,firstY,streaming,changed,arrivals=nil,nil,true,false,0
    local stale=false
    local function garage(x,y) return (x+963.1)^2+(y+1010.9)^2<12^2 end
    fake.native.call=function(name,sig,...)
        local a,b,c,d,e=...
        if name=="MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD" then
            if not firstX then firstX,firstY=a,b end
            local unstable=changed and (a-firstX)^2+(b-firstY)^2<1
            buffer.writef32(d,0,if unstable then 2.6 else 1.6)
            buffer.writef32(e,8,1)
            return true
        elseif name=="STREAMING::HAS_MODEL_LOADED" and streaming then return false
        elseif name=="VISE::_CREATE_PED" then
            if (b-firstX)^2+(c-firstY)^2<1 then stale=true end
            local result=savedNative(name,sig,...)
            arrivals+=1
            -- First creation falls through its deck before the director
            -- returns the actor. It must be discarded and retried.
            if arrivals==1 then entities[string.format("%016d",ids)].z-=2.2 end
            return result
        end
        return savedNative(name,sig,...)
    end
    begin=ids
    advance(3)
    assert(firstX and not garage(firstX,firstY) and ids==begin,"Gino's garage accepted as outdoor ground")
    assert(math.abs(firstX+1013.24)<.1 and math.abs(firstY+1010.40)<.1,"expected the next frontage probe")
    changed=true advance(6)
    streaming=false advance(64)
    assert(not stale,"ground changed during model loading but a spawn still went through")
    assert(arrivals==5 and not entities[string.format("%016d",begin+1)],"wrong deck accepted or duplicate party")
    local lead
    for id=begin+2,ids do
        local actor=assert(entities[string.format("%016d",id)])
        assert(not garage(actor.x,actor.y) and math.abs(actor.z-1.6)<.01)
        assert((actor.x-firstX)^2+(actor.y-firstY)^2>=1,"landing changed while loading")
        if not lead then lead=actor end
        assert((actor.x-lead.x)^2+(actor.y-lead.y)^2<=12^2,"guard left target's deck")
    end
    assert(h.guard1 and h.guard2 and h.guard3 and not h.found and j.active)
    assert(h.x==-990.5 and h.y==-1020.3 and h.radius==145 and (lead.x-h.x)^2+(lead.y-h.y)^2<=36^2)
    print("PASS Gino's garage excluded, ground rechecked, wrong deck retried and team kept by the same landmark")

    -- Replay Rafael's live save. Everything inside the original 40 m
    -- landing limit reads as a showroom. A route alone is not access.
    local function dealership(mode)
        player.x+=600 advance(8)
        h=table.clone(require("../src/venues")[4])
        assert(h.label=="Status Auto Imports" and h.radius==140 and h.limit==40)
        h.seed,h.index,h.guards,h.edition=449532763,4,3,2
        j.hunt,j.name,j.chapter,j.model=h,"Rafael Paz",29,"0x5E71AA00C46D8770"
        local outside=mode=="frontage" or mode=="blocked"
        player.x,player.y=h.x,h.y+(if outside then 100 else -31)
        player.z=h.z+(if mode=="upstairs" then 4 else .85)
        screenX=nil
        local before,roofs,nav,spills,arrivals=ids,0,0,0,0
        local function room(x,y)
            if outside and (x-h.x)^2+(y-h.y)^2>(if mode=="frontage" then 43 else 61)^2 then return 0 end
            if mode=="inside" and ids==before+1 and spills==0 then
                local first=entities[string.format("%016d",ids)]
                if (x-first.x)^2+(y-first.y)^2>3^2 then spills+=1 return 0 end
            end
            return 27
        end
        fake.native.call=function(name,sig,...)
            local x,y,z,d,e=...
            if name=="INTERIOR::IS_COLLISION_MARKED_OUTSIDE" then return false
            elseif name=="INTERIOR::GET_INTERIOR_AT_COORDS" then return room(x,y)
            elseif name=="INTERIOR::GET_INTERIOR_FROM_ENTITY" then
                if x~=p then arrivals+=1 return if mode=="wrong room" then 17 else 27 end
                return if outside or mode=="locked" then 0 else 27
            elseif name=="INTERIOR::IS_INTERIOR_READY" then return mode~="loading"
            elseif name=="PATH::_FIND_CLOSEST_NAVMESH_POINT" then
                nav+=1
                if mode=="no mesh" then return 0,0,0 end
                return x,y,if mode=="wrong deck" then z+3 else z
            elseif name=="MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD" then
                local level=h.z
                if z>h.z+12 then
                    roofs+=1
                    if mode~="inside" and room(x,y)>0 then level+=6 end
                end
                buffer.writef32(d,0,level) buffer.writef32(e,8,1)
                return true
            end
            return savedNative(name,sig,...)
        end
        advance(41)
        if mode=="wrong room" then
            assert(arrivals>0 and not h.found and not h.guard1)
            for id=before+1,ids-1 do assert(not entities[string.format("%016d",id)],"wrong-room actor left behind") end
            return
        elseif not outside and mode~="inside" then
            assert(ids==before and not h.found and not h.guard1,"inaccessible room allowed: "..mode)
            return
        end
        assert(ids==before+4 and h.guard1 and h.guard2 and h.guard3 and not h.found and j.active,mode)
        local target=assert(entities[string.format("%016d",before+1)])
        local d=(target.x-h.x)^2+(target.y-h.y)^2
        assert(d<=76^2 and h.field and h.radius==140 and h.limit==40)
        if outside then
            assert(d>40^2 and roofs>0)
            if mode=="frontage" then assert((target.x+571.8)^2+(target.y-1415)^2<7^2) end
        else
            assert(nav>=8 and spills==1 and roofs==1 and arrivals==4,"room ignored, guard outside or exterior roof check applied indoors")
        end
        for id=before+2,ids do
            local escort=assert(entities[string.format("%016d",id)])
            assert(room(escort.x,escort.y)==room(target.x,target.y) and (escort.x-target.x)^2+(escort.y-target.y)^2<=12^2)
        end
    end
    for _,mode in ipairs({"locked","loading","upstairs","no mesh","wrong deck","wrong room","frontage","blocked","inside"}) do dealership(mode) end
    print("PASS Rafael Paz / same-floor indoor party, locked showroom, unloaded or mismatched navigation, EV charger and street fallback")
    return
end
advance(54)
local lead,guards=nil,{}
for id,e in pairs(entities) do
    if id==p then continue end
    assert(not models[e.model] and (h.x-e.x)^2+(h.y-e.y)^2<h.radius^2)
    models[e.model]=true
    if e.model:upper()==j.model:upper() then lead=id else table.insert(guards,id) end
end
assert(lead and #guards==2,"search party failed "..ids.." "..tostring(logs))
assert(table.find(objectives,"Go to "..h.label.." and search the area."),"objective line missing on the way there")
assert(objectives[#objectives]=="Find "..j.name..". Look from within 25 m or use binoculars.",objectives[#objectives])
assert(entities[lead].hp==200,"target wasn't hardened")
assert(seats and #seats==1 and seats[1]==lead,"the target never sat down, or was told more than once")
assert(not h.found and not next(tasks))
local row=entities[lead]
if not lethal then
    -- This approach used to permit a street party, then delete it at 70 m.
    -- Check every tick so a brief spawn or a cancelled visit cannot slip by.
    assert((player.x-row.x)^2+(player.y-row.y)^2>70^2)
    local count,serial,sightings=ids,w.serial,w.sightings
    local party=table.clone(entities)
    cfg.encounters=true
    w.tension=90 w.encounterAt=0
    for frame=1,160 do
        if frame==121 then player.x,player.y=row.x,row.y-63 end
        advance(1)
        assert(not w.event and not findMarker("Nearby encounter"),"street event inside contract search")
        assert(w.tension>=90 and w.encounterAt==0,"search consumed a future encounter")
        assert(ids==count,"extra NPC spawned during search")
        for id,actor in pairs(party) do assert(entities[id]==actor,"original party changed during approach") end
        assert(w.serial==serial and w.sightings==sightings,"search created a new identity or sighting")
        assert(w.job==j and not h.found and not h.lastX and not j.contactClock and findMarker("Search area - "))
    end
    cfg.encounters=false
    print("PASS search keeps the original party and tension without street events, extra people or early identification")
    local journal=w.sightings
    enter("F3")
    assert(setting("jobs","Easy contract mode")[2]=="Off" and not w.options.easy)
    enter("ENTER")
    local pin=assert(findMarker("Target - "..j.name))
    assert(w.options.easy and store.options.easy and view.settings[view.selected][2]=="On")
    assert(pin.x==row.x and pin.y==row.y and not findMarker("Search area - "))
    assert(not h.found and not h.lastX and w.sightings==journal and not w.options.diagnostics)
    enter("A")
    assert(not w.options.easy and not store.options.easy and findMarker("Search area - "))
    assert(not findMarker("Target - "..j.name) and not h.found and not h.lastX and w.sightings==journal)
    enter("F3")
    gameplay() enter("A")
    assert(store.features.only and view.settings[2][2]=="On" and view.settings[3][2]=="Off")
    enter("DOWN") enter("DOWN") enter("ENTER")
    assert(view.featureNote and store.features.only and not S.enabled(w,"sites"))
    enter("F3")
    assert(w.job==j and not h.found and ids==count and findMarker("Search area - "))
    for id,actor in pairs(party) do assert(entities[id]==actor,"preset replaced a live actor") end
    print("PASS Contracts only keeps the original live search, party and settings")
    -- One switch hides every hint and brings them back.
    local function guidanceRow()
        enter("F3")
        return setting("jobs","Job guidance")
    end
    assert(guidanceRow()[2]=="On")
    enter("ENTER")
    assert(view.settings[view.selected][2]=="Off" and store.options.searchTips==false)
    enter("F3") advance(1)
    assert(objectives.cleared==#objectives,"guidance off left a step on the line")
    local count=#objectives
    advance(20)
    assert(#objectives==count)
    guidanceRow()
    enter("ENTER")
    assert(view.settings[view.selected][2]=="On" and store.options.searchTips)
    enter("F3") advance(2)
    assert(#objectives==count+1 and objectives[#objectives]=="Find "..j.name..". Look from within 25 m or use binoculars.")
    print("PASS Job guidance hides and restores the steps")
end
if lethal then
    row.hurt=p row.dead=true
    advance(1)
    assert(not h.found and not w.job and not w.claim and w.pending==j.fee+2*j.reward)
    for _,id in ipairs(guards) do assert(entities[id] and tasks[id]==p,"first shot was lethal, guard failed to retaliate") end
    advance(25)
    for _,id in ipairs(guards) do assert(entities[id]) end
    player.x+=600 advance(3)
    for _,id in ipairs(guards) do assert(not entities[id]) end
    print("PASS lethal shot before identification still draws both escorts, no premature marker and one settlement")
    -- Away from the finished job, local combat still postpones street events.
    local original,underFire=fake.native.call,true
    fake.native.call=function(name,...)
        if name=="PED::COUNT_PEDS_IN_COMBAT_WITH_TARGET_WITHIN_RADIUS" then return if underFire then 1 else 0 end
        return original(name,...)
    end
    player.x,player.y,player.z=site.x+500,site.y,h.z
    screenX=nil -- Off-camera placement is available on this stretch of road.
    screenX=nil -- Allow an off-camera street cast once combat has settled.
    cfg.encounters=true
    w.tension=90 w.encounterAt=0
    advance(8)
    assert(not w.event and w.tension>=90)
    underFire=false
    advance(24)
    assert(not w.event,"no grace period after local combat")
    for _=1,60 do advance(1) if w.event then break end end
    assert(w.event and w.tension>=90,"encounters failed to resume on the open road")
    print("PASS open road encounters wait for local combat to end")
    return
end
player.x,player.y=row.x,row.y-43
advance(3)
assert(not h.found,"camera alone leaked identity")
screenX=.5 player.equipped=binoculars fov=12 visible=false
advance(5)
assert(not h.found,"wall leaked identity")
visible=true screenX=.99 advance(5)
assert(not h.found,"clipped label counted")
screenX=.5 advance(5)
assert(not h.found,"passing the target briefly revealed the crosshair")
advance(4)
assert(h.found,"binocular label didn't identify target")
advance(2)
assert(objectives[#objectives]:find("^Kill "..j.name.."%.") or objectives[#objectives]:find("^Watch "..j.name.." unseen"),objectives[#objectives])
sees(j.name)
enter("F3")
for _=1,4 do enter("RB") end
local present=false
for _,person in ipairs(view.people or {}) do
    if person.uid==j.uid then
        assert(person.name==j.name and person.role=="Contract target" and person.status=="Seen" and person.life and person.sighting)
        present=true
    end
end
assert(present,"named target missing from People")
enter("F3")
player.equipped=nil fov=55
advance(3)
assert(not table.find(drawn,j.name) and h.found)
enter("F3")
if view.tab==5 then for _=1,3 do enter("LB") end end
enter("DOWN") sees("GPS target") enter("F3")
row.hurt=p
advance(1)
assert(w.job==j and j.flags.quiet==false)
for _,id in ipairs(guards) do assert(tasks[id]==p,"bodyguard ignored a shot at client") end
table.clear(tasks)
advance(12)
row.dead=true
advance(2)
assert(w.job==nil and w.jobs==1 and w.pending>=j.fee and w.bases[3].head.uid==old and not w.claim)
assert(objectives[#objectives]:find("Job done. Get clear. $",1,true)==1,objectives[#objectives])
for _,s in ipairs(objectives) do assert(not s:find("the pin",1,true),"direction leaked to the objective line") end
print("PASS offer, search, identify and finish each show one plain step")
local earned=w.pending
for _,id in ipairs(guards) do assert(entities[id] and tasks[id]==p,"escorts evaporated") end
enter("F3") enter("DOWN")
assert(view.enclosure:find(h.label,1,true) and view.row.name==j.name)
enter("F3")
advance(215)
assert(w.pending==earned and w.jobs==1)
for _,id in ipairs(guards) do assert(not entities[id]) end
assert(entities[lead]==row,"contract victim deleted with the surviving detail")
print("PASS release defaults, mail, area GPS, distinct party, buff, LOS, lens, crosshairs, retaliation, receipt and cleanup")

-- At an actual operation in Contracts only, leave population and controls to GTA.
local spawned=ids
player.x,player.y,player.z=site.x,site.y,site.z
cfg.encounters=true cfg.wars=true w.warAt=w.t w.encounterAt=w.t w.tension=100
advance(60)
assert(S.enabled(w,"only") and ids==spawned and not w.war and not w.event and not view.siteCard)
assert(not findMarker(site.label),"operation marker leaked into Contracts only")
local model=World.groups[site.owner].models[1]
assert(not hook({source="game_hook",x=site.x,y=site.y,z=site.z,model=model}))
enter("U")
assert(not view.ask and not view.talk and not table.find(drawn,"Questioning"))
gameplay() enter("A")
assert(not S.enabled(w,"only") and S.enabled(w,"sites") and S.enabled(w,"questions"))
enter("B") enter("F3")
advance(30)
assert(findMarker(site.label),"site markers did not return")
-- Another mod resets the game while this menu is open.
advance(1,cfg.key) assert(table.find(drawn,"Options") and neighbors.open==true,"menu did not open or say so")
neighbors["vise.mods.restore_all"]()
advance(1) assert(not table.find(drawn,"Options") and neighbors.open==false,"the menu ignored a shared reset")
advance(2) local quiet=blocks advance(2)
assert(blocks==quiet and not neighbors.wrong,"controls stayed blocked after a shared reset")
print("PASS Contracts only leaves operations alone and restores the original campaign")
do
    local said,replies=texts()
    for _,m in ipairs(gtaPhone.log) do assert(not m.text:find("the pin",1,true),"direction leaked to a text") end
    -- The next letter arrives as GTA's own alert, without the mod's popup.
    if w.job then S.pass(w) advance(12) end
    local function offer()
        w.offerWorld=nil
        S.offer(w,player.x,player.y)
        local job=assert(w.job)
        assert(not job.active and job.hunt)
        advance(2)
        return job
    end
    gtaPhone.close() advance(16)
    local alerts=#gtaPhone.notices
    local job=offer()
    assert(#gtaPhone.notices==alerts+1 and not table.find(drawn,"New message from John Dog"),"two alerts, or none")
    said,replies=texts()
    assert(said[#said]:find("Neutralize "..job.name..". ",1,true)==1 and replies:find("^I'll do it | ") and replies:find(" | Not now$"),replies)
    -- Asking first costs nothing.
    gtaPhone.pick(john(),"Who are they?") advance(64) said,replies=texts()
    assert(w.job==job and not job.active and said[#said]:find("guard",1,true) and said[#said-1]=="me: Who are they?",table.concat(said," / "))
    gtaPhone.pick(john(),"Not now") advance(40)
    assert(not w.job and w.retired==job and job.status=="Passed")
    said,replies=texts()
    assert(said[#said]:lower():find("later",1,true) and replies:find("^Any work?") and replies:find("How are you, John?",1,true),replies.." / "..table.concat(said," / "))
    -- Between jobs you can write to him first. Everything he says comes from the running game.
    gtaPhone.close() advance(8) w.pending+=1250
    gtaPhone.close() advance(8) gtaPhone.pick(john(),"When do I get paid?") advance(40) said=texts() assert(said[#said]:find("9 AM",1,true) and said[#said]:find("$",1,true),said[#said])
    w.pending-=1250 local plan=w.plan
    w.plan={site=1,uid=w.bases[1].head.uid,attacker=if w.bases[1].owner=="M7" then "Kings" else "M7",at=(w.lastCalendar or w.world)+7200}
    gtaPhone.close() advance(8) gtaPhone.pick(john(),"Heard anything?") advance(40) said,replies=texts()
    assert(said[#said]:find("Guardia",1,true) and said[#said]:find(" [AP]M") and replies=="Set my GPS | Thanks, John | Any work?",said[#said].." / "..replies)
    local before=routes+gpsCalls gtaPhone.pick(john(),"Set my GPS") advance(40) assert(routes+gpsCalls>before,"the tip set no route") said=texts()
    w.plan=plan gtaPhone.close() advance(8) gtaPhone.pick(john(),"How are you, John?") advance(60) said,replies=texts()
    assert(said[#said-2]=="me: How are you, John?" and replies:sub(-9)=="Any work?",replies)
    gtaPhone.close() advance(8)
    job=offer()
    gtaPhone.pick(john(),"I'll do it") advance(80)
    assert(w.job==job and job.active)
    said,replies=texts()
    assert(said[#said-1]:find(" Go to ",1,true) or said[#said-1]:find(" Find ",1,true),said[#said-1])
    enter("F3") sees("Get clear") sees("Job taken") enter("F3")
    print("PASS a job can be offered, passed, taken and followed on GTA's phone")
    -- Off in Options removes him. The popup comes back.
    S.pass(w) advance(12)
    w.options.texts=false advance(2)
    assert(not john())
    offer()
    -- It waits its turn behind other alerts.
    for _=1,40 do if table.find(drawn,"New message from John Dog") then break end advance(8) end
    sees("New message from John Dog")
    w.options.texts=true advance(2)
    assert(john())
    -- Names from the overhaul reach the menu, and saves keep GTA's.
    job=w.job
    local label=job.hunt.label
    local before=Interface.show
    Interface.show=function(s) return if type(s)=="string" then (s:gsub(label:gsub("%p","%%%0"),"Renamed Place")) else s end
    enter("F3") enter("DOWN")
    assert(table.concat(drawn," "):find("Renamed Place",1,true) and not table.concat(drawn," "):find(label,1,true),table.concat(drawn," / "))
    assert(job.hunt.label==label)
    enter("F3") Interface.show=before
    print("PASS his texts switch off in Options, and renamed places reach the menu")
end
do
    -- John's app: open it on the phone, take a job, set GPS, read the letter, ask for work.
    local id for n,a in pairs(gtaPhone.apps) do if a.name=="perpetuity_john_dog" then id=n end end
    assert(id,"no app on the home screen") local app=gtaPhone.apps[id]
    local function launch() gtaPhone.launch(id) advance(4) assert(view.app,"the page did not open") end
    local job=assert(w.job) assert(not job.active and app.dot,"a waiting job shows no dot")
    -- The press that opened the app is still down. It must not answer the job.
    held="A" gtaPhone.launch(id) advance(6) assert(view.app and w.job==job and not job.active,"the opening press took the job")
    held=nil advance(2) enter("BACKSPACE") advance(8)
    launch() assert(not view.open and not app.dot) sees("John Dog") sees("Job waiting") sees(job.name) sees("Take the job") sees("Not now")
    PIC("app-offer")
    -- The player can still move and look. Only the page's own buttons are held back.
    local n=0 for _ in pairs(controls) do n+=1 end assert(n>0,"the page's buttons reached the game")
    enter("2") assert(not w.job and view.app) sees("Between jobs") sees("Any work?") PIC("app-idle")
    w.offerWorld=nil S.offer(w,player.x,player.y) job=assert(w.job) advance(2) sees(job.name)
    enter("1") assert(job.active) sees("On the job") sees("Set GPS") PIC("app-job")
    advance(3,"1") advance(2) assert(not view.app,"GPS did not close the page")
    -- Directions and dropping the job are on its second page. The menu stays shut.
    advance(8) launch() enter("3") sees("What now?") sees("Drop the job") enter("1") assert(view.app and not view.open and view.app.text:find("I'd start",1,true),view.app.text)
    enter("3") enter("3") assert(w.job==job) sees("Yes, drop the job") PIC("app-drop") enter("3") assert(not w.job and w.retired.status=="Abandoned" and not view.open)
    enter("BACKSPACE") advance(8) w.offerWorld=nil S.offer(w,player.x,player.y) job=assert(w.job) S.accept(w) advance(12)
    -- Closing: Backspace, putting the phone away, or GTA's selection moving.
    advance(8) launch() enter("BACKSPACE") assert(not view.app and not gtaPhone.overlay)
    advance(8) launch() gtaPhone.open=false advance(2) assert(not view.app)
    advance(8) launch() gtaPhone.focus,gtaPhone.stock=nil,true advance(2) assert(not view.app) gtaPhone.stock=nil gtaPhone.open=false
    -- The menu key closes it and does not open the menu on top.
    advance(8) launch() enter("F3") assert(not view.app and not view.open) gtaPhone.open=false
    advance(16) assert(not next(controls),"controls stayed blocked")
    S.pass(w) advance(12)
    -- On the map: pick his icon for GPS, take the job there, and the route moves to the search area.
    w.offerWorld=nil S.offer(w,player.x,player.y) job=assert(w.job) advance(12)
    local _,icon=findMarker("Job offer - "..job.name) assert(icon,"no offer on the map")
    -- Scripts still run while the pause map is open, so presses there must not reach the page.
    selectedIcon=icon advance(12) assert(not view.app,"the page opened behind the pause map") enter("1") enter("ENTER") assert(not job.active)
    player.x+=1 advance(6) assert(view.app and not job.active,"choosing the icon did nothing")
    enter("ESC") assert(not view.app,"the page stayed under the pause menu") advance(8)
    selectedIcon=nil advance(8) player.x+=1 advance(4) assert(not view.app) selectedIcon=icon advance(8) player.x-=2 advance(6) assert(view.app) sees("Take the job") sees("Backspace   Close") PIC("app-map")
    enter("1") advance(12) assert(job.active and not view.app,"still open after taking it")
    local _,area=findMarker("Search area - ") assert(area and selectedIcon==area,"GPS did not follow the job") assert(not findMarker("Job offer - "))
    advance(16) S.pass(w) advance(12)
    print("PASS a job can be taken from its icon on the map")
    print("PASS John's app plays a job without the menu and gets out of the way")
end
do
    -- A whole job without a shot: find them, talk, let them go, and John moves on.
    if not w.job then w.offerWorld=nil S.offer(w,player.x,player.y) end
    local job=w.job
    if not job.active then assert(S.accept(w)) end
    local h,known=job.hunt,{}
    for id in pairs(entities) do known[id]=true end
    player.x,player.y,player.z=h.x,h.y-90,h.z
    screenX=nil visible=true
    local who
    for _=1,60 do
        advance(4)
        for id,e in pairs(entities) do if not known[id] and e.model:upper()==job.model:upper() then who=id end end
        if who then break end
    end
    local e=entities[assert(who,"the target never came")]
    screenX=.5
    player.x,player.y,player.z=e.x,e.y-20,e.z
    for _=1,40 do if h.found then break end advance(1) end
    assert(h.found,"never identified up close")
    player.x,player.y=e.x,e.y-2
    advance(3)
    assert(not talkPrompt and table.concat(drawn," "):find("or right mouse to talk",1,true),"no hint")
    w.options.gamePrompt=true advance(3)
    assert(talkPrompt and talkPrompt.text=="Talk" and talkPrompt.on,"no prompt")
    assert(not table.concat(drawn," "):find("right mouse to talk",1,true),"two hints at once")
    table.clear(heard)
    talkPrompt.done=true advance(2)
    assert(film.on and film.cam and not talkPrompt)
    assert(heard[1]=="talkopen","no sound")
    local t=assert(view.talk,"no talk") -- the target, in their own words
    assert(t.name==job.name and t.role=="John Dog's target" and w.job==job)
    sees(job.name)
    local before=blocks advance(2) assert(blocks>before,"you could walk off mid sentence")
    advance(1,"BACKSPACE") advance(5)
    assert(not view.talk and not film.on and not film.cam,"the camera stayed")
    assert(heard[#heard]=="talkclose",heard[#heard])
    before=blocks advance(2) assert(blocks==before,"controls stayed held")
    -- Holding the focus button talks for as long as you hold it.
    for _,hold in ipairs({"LT","RMB"}) do
        player.gun=true target=who held=hold advance(8) assert(not view.talk,"it opened over a drawn gun")
        held=nil advance(2) player.gun=nil held=hold advance(5)
        local on=assert(view.talk,hold.." did nothing") assert(on.hold==hold and film.on)
        sees(if hold=="LT" then "Let go of LT/L2" else "Let go")
        local row=on.row
        advance(1,if hold=="LT" then "DPAD_DOWN" else "S") assert(view.talk and view.talk.row==row+1,"no cycling") assert(table.find(heard,"talkmove"))
        held=nil advance(3) assert(not view.talk and not film.on,"letting go did nothing")
        held=hold advance(5) assert(view.talk==on and on.row==row+1,"it started over")
        held=nil advance(3)
    end
    -- D-pad Right belongs to GTA again.
    held="LT" advance(5) advance(1,"DPAD_RIGHT") held=nil advance(5) assert(not view.talk)
    target=nil advance(8)
    -- The usual key works beside the prompt.
    advance(1,"U") advance(1)
    assert(view.talk.node=="again","they forgot you walked off")
    local function say(test)
        for n,x in ipairs(view.talk.items) do if test(x.choice) then
            while view.talk.row<n do advance(1,"DOWN") end
            advance(1,"ENTER") advance(1)
            return true
        end end
    end
    for _=1,8 do
        if say(function(c) return c.act=="spare" end) then break end
        assert(say(function(c) return c.to and not c.act end))
    end
    local pending,jobs=w.pending,w.jobs
    assert(not w.job and w.retired.status=="Let go" and w.retired.said and w.pending==pending and w.jobs==jobs)
    assert(store.known,"a promise was not saved")
    assert(heard[#heard]=="talkdeal","letting them go made no sound")
    assert(say(function(c) return c.act=="leave" end) and not view.talk)
    advance(10)
    local said=texts()
    assert(said[#said]:find(w.retired.said:sub(1,20),1,true),said[#said])
    assert(ordered[who]=="wander" or ordered[who]=="walk","nobody told the target to go")
    local others=0
    for id in pairs(entities) do if not known[id] and id~=who then others+=1 assert(ordered[id]=="follow","a guard stayed at the post") end end
    assert(others>=1)
    screenX=.5 advance(300) assert(entities[who],"vanished in front of you")
    player.x+=400 advance(12)
    assert(not entities[who],"they never left")
    -- The old letter says so, in John's own words.
    enter("F3") if view.tabs then enter("ENTER") end
    for _=1,4 do if view.row and view.row.status=="Let go" then break end enter("DOWN") end
    assert(view.row.status=="Let go" and view.row.name==job.name)
    assert(table.concat(drawn," "):gsub("%s+"," "):find(w.retired.said:sub(1,20),1,true),"the letter kept its old ending")
    assert(table.find(drawn,"No fee") and not table.concat(drawn," "):find("of 2 bonuses",1,true),"it still counted bonuses")
    enter("F3")
    w.offerWorld=nil S.offer(w,player.x,player.y)
    assert(w.job and w.job.chapter==job.chapter+1,"John didn't move on")
    -- A building stands on the pin, and you come over a hill level with its roof.
    assert(S.accept(w))
    local q=w.job.hunt
    roof={x=q.x,y=q.y,z=q.z+5,street=q.z}
    known={} for id in pairs(entities) do known[id]=true end
    player.x,player.y,player.z=q.x,q.y-90,q.z+5
    screenX=nil
    local people=0
    for _=1,60 do
        advance(4) people=0
        for id,e in pairs(entities) do if not known[id] then people+=1 assert(e.z<q.z+2,"somebody stands on the roof") end end
        if people>=3 then break end
    end
    assert(people>=3,"nobody found solid ground: "..people)
    roof=nil player.z=q.z
    S.pass(w) advance(12)
    print("PASS a target can be found, talked to, left, talked to again and let go, and the next letter comes")
end
do
    -- The key can be changed in the menu itself, and the old one lets go.
    enter("F3")
    assert(setting("controls","Menu hotkey")[2]=="F3")
    enter("ENTER")
    for _=1,30 do if view.settings[view.selected][2]=="Home" then break end enter("RIGHT") end
    sees("Page Down")
    enter("ENTER")
    assert(w.options.menuKey=="Home" and store.options.menuKey=="Home" and store.options.keyMark=="default")
    enter("HOME") assert(not view.open)
    enter("F3") assert(not view.open,"the old key still opens the menu")
    enter("HOME") assert(view.open) enter("HOME")
    enter("HOME")
    assert(setting("controls","Controller shortcut")[2]:find("D-pad Up",1,true))
    enter("ENTER") enter("RIGHT") enter("BACKSPACE") assert(w.options.menuPad=="Up","cancel kept the change")
    enter("ENTER") enter("RIGHT") enter("ENTER")
    assert(w.options.menuPad=="Left" and store.options.menuPad=="Left")
    enter("HOME")
    print("PASS the menu key and controller shortcut change in Options")
end
do
    -- A theme previews while you choose, comes back on cancel and is shared by every campaign.
    enter("HOME")
    assert(setting("screen","Theme")[2]=="Sunset")
    enter("ENTER") assert(view.editing and view.primary=="Apply")
    enter("RIGHT") assert(view.settings[view.selected][2]~="Sunset")
    enter("BACKSPACE") assert(not view.editing and view.settings[view.selected][2]=="Sunset","cancel kept the theme")
    enter("ENTER") enter("RIGHT") enter("ENTER")
    local picked=view.settings[view.selected][2]
    assert(not view.editing and picked~="Sunset" and view.arrange.theme==picked)
    enter("ENTER") enter("LEFT") enter("ENTER") assert(view.arrange.theme=="Sunset")
    print("PASS themes preview, cancel and save")
    -- Arranging hides the menu, moves one item and leaves the rest alone.
    setting("screen","Arrange your screen") enter("ENTER")
    assert(view.arranging and view.arrange.editing) sees("Arrange your screen") sees("Messages")
    local a=view.arrange
    enter("RIGHT") enter("BACKSPACE")
    assert(not a.editing and not a.moved("notices") and view.open and view.page=="screen","cancel kept the move")
    enter("ENTER") advance(1) enter("LEFT") enter("UP") enter("SPACE") assert(a.mode=="Size") enter("RIGHT") enter("TAB") enter("H")
    assert(not a.shown("step"))
    enter("ENTER")
    assert(not a.editing and a.moved("notices") and a.size("notices")>100 and not a.moved("site") and not a.shown("step"))
    enter("ENTER") advance(1) enter("R") enter("TAB") enter("R") enter("ENTER")
    assert(not a.moved("notices") and a.shown("step"),"reset did not bring the item back")
    enter("ENTER") advance(1) enter("H") enter("TAB") enter("H") enter("DELETE") assert(a.shown("notices") and a.shown("step")) enter("BACKSPACE")
    assert(setting("screen","Menu motion")[2]=="On") enter("ENTER") assert(view.settings[view.selected][2]=="Off" and store.options.motion==false)
    enter("ENTER") assert(store.options.motion==true)
    -- Messages have three places. Picking one also brings back messages that were moved by hand.
    assert(setting("screen","Where messages appear")[2]=="Right side")
    enter("ENTER") enter("RIGHT") assert(view.settings[view.selected][2]=="Top center") enter("BACKSPACE") assert(store.options.messages=="right")
    enter("ENTER") enter("RIGHT") enter("RIGHT") enter("ENTER") assert(store.options.messages=="phone" and view.settings[view.selected][2]=="Phone notification")
    enter("ENTER") enter("RIGHT") enter("ENTER") assert(store.options.messages=="right")
    print("PASS arrange your screen moves, resizes, hides, cancels and resets")
    -- The checks page reads VISE without changing anything.
    setting("compat","VISE") assert(not view.primary and #view.settings>=7)
    enter("ENTER") assert(view.page=="compat")
    enter("HOME") assert(not view.open)
    print("PASS Compatibility lists what it found")
end
do
    -- Another mod brings a job, and it plays like one of John's.
    assert(neighbors.heard[1].name=="ready")
    local wasOpen=view.open
    if w.job then S.pass(w) end
    local home=require("../src/venues")[1]
    local ok,why=neighbors["perpetuityextended.add_job"]({mod="Diner Jobs",id="dinerjobs.rosa",client="Rosa Quintero",target="Walt Avery",
        letter="He has eaten here for nine years and never once paid. He calls it a tab. I call it nine years.",place="Rosa's Diner",x=home.x,y=home.y,z=home.z,fee=1500})
    assert(ok,why)
    if w.added then w.added.turn=nil end
    neighbors.heard={} w.offerWorld=nil w.offerAt=0 S.offer(w,player.x,player.y) assert(w.job.added,"John kept the turn") advance(2)
    assert(neighbors.heard[1],"nothing was announced")
    assert(neighbors.heard[1].name=="job_offered" and neighbors.heard[1].job.target=="Walt Avery")
    if view.open then enter("HOME") end
    enter("HOME") assert(view.open) for _=1,8 do if view.tab==1 then break end enter("Q") end
    sees("Walt Avery") sees("Rosa Quintero") assert(view.subject:find("Diner Jobs",1,true),view.subject)
    assert(table.concat(drawn," "):find("nine years and never once paid",1,true) and table.concat(drawn," "):find("I'd start",1,true),"the letter is missing")
    -- SHOT-addon
    enter("DOWN") for _=1,4 do if view.pane=="list" then break end enter("LEFT") end
    assert(view.pane=="list",tostring(view.pane)) enter("DOWN") assert(view.row.name~="Walt Avery",view.row.name) enter("UP") assert(view.row.name=="Walt Avery")
    enter("HOME") assert(not view.open)
    local j=w.job assert(S.accept(w)) advance(2)
    player.x,player.y,player.z=j.hunt.x,j.hunt.y-60,j.hunt.z
    local lead for _=1,80 do advance(2) for id,e in pairs(entities) do if e.model==j.model then lead=id end end if lead then break end end
    assert(lead,"nobody came to the diner")
    j.hunt.found=true S.jobEvent("target_found",j)
    -- This one is worth following. GTA's objective line says so, and no meter does.
    while (j.hunt.seed*48271)%2147483647%4~=0 do j.hunt.seed+=1 end
    local e=entities[lead] player.x,player.y,player.z=e.x,e.y-35,e.z advance(6)
    assert(not view.tail) assert(table.find(objectives,"Optional: follow Walt Avery to 2 stops without being warned off. Or make the kill now."),objectives[#objectives])
    -- Everybody faces north. Behind them, or with a wall between, nobody notices.
    -- In plain view an eye appears, and the guard who speaks is named.
    local guard for _,g in pairs(entities) do if g~=e and g.x and (g.x-e.x)^2+(g.y-e.y)^2<14^2 then guard=g end end
    assert(guard,"no guard came along")
    local function stand(y,seconds) for _=1,seconds do player.x,player.y,player.z=guard.x,guard.y+y,guard.z advance(1) if view.marks or #(view.notices or {})>9 then break end end end
    local south=0 for _,g in pairs(entities) do if g.x and (g.x-e.x)^2+(g.y-e.y)^2<40^2 then south=math.min(south,g.y-guard.y) end end
    watching=true stand(south-3,20) assert(not view.marks,"noticed from behind")
    watching=false stand(5,20) assert(not view.marks,"noticed through a wall")
    watching=true stand(5,20) assert(view.marks and view.marks[1],"nobody noticed") assert(view.marks[1].angle and not view.marks[1].x,"off screen needs a direction") PIC("arrow")
    local before=screenX screenX=.5 for _=1,60 do stand(5,1) if view.marks and view.marks[1].level>.5 then break end end
    assert(view.marks[1].x==.5 and not view.marks[1].angle,"on screen needs an eye") PIC("eye") screenX=before
    local spoke
    for _=1,120 do player.x,player.y,player.z=guard.x,guard.y+5,guard.z advance(1)
        for _,n in ipairs(view.notices or {}) do if n.body=='"That\'s close enough. Back off."' then spoke=n.title end end
        if spoke then break end
    end
    assert(spoke and spoke:find("^%[.+ %- Private security%] Said:$"),tostring(spoke)) sees(spoke) PIC("said")
    watching=false
    local due=w.pending assert(S.completeHunt(w,j)) advance(4)
    assert(w.pending>due and not w.job)
    local names={} for i,e in ipairs(neighbors.heard) do names[i]=e.name end
    assert(table.concat(names," "):find("^job_offered job_accepted target_found job_finished"),table.concat(names," "))
    neighbors["perpetuityextended.remove_job"]("dinerjobs.rosa")
    advance(80)
    if wasOpen~=view.open then enter("HOME") end
    print("PASS a job from another mod shows its own letter, spawns, pays and is announced")
end
do
    -- The menu tour sits on top of the real pages.
    enter("HOME") setting("tours","The menu") assert(view.primary=="Start")
    enter("ENTER") assert(view.tour and view.tour.tab==1 and view.tab==1 and view.open) sees("Contracts: John's files.")
    enter("ENTER") assert(view.tab==3 and view.tour.tab==3) sees("Crew: the people you hire.")
    enter("BACKSPACE") assert(not view.tour and view.open) enter("HOME") enter("HOME")
    assert(setting("tours","The menu")[2]=="New") enter("ENTER")
    for _=1,7 do enter("ENTER") end
    assert(not view.tour and view.open and setting("tours","The menu")[2]=="Watched")
    -- A tour of places closes the menu, holds the controls and gives everything back.
    local madeBefore=film.made
    setting("tours","Your first job") enter("ENTER") advance(8)
    assert(view.tour and not view.open,view.settings and view.settings[view.selected][3]) sees("John Dog has a name for you.")
    assert(film.made==madeBefore+1 or view.tour.map)
    local held=blocks advance(2) assert(blocks>held,"the player could walk away during a walkthrough")
    for _=1,5 do
        enter("ENTER")
        -- Every frame between two world updates still carries the card.
        for _=1,8 do time+=17 tick(.017) drawn={} render() assert(view.tour,"the card blinked") end
        advance(6) assert(view.tour)
    end
    assert(film.on and film.x)
    local still=0
    for _=1,12 do local x,y=film.x,film.y time+=17 tick(.017) if film.x==x and film.y==y then still+=1 end end
    assert(still==0,"the camera stood still for "..still.." of 12 frames")
    assert(film.on==true and film.cam)
    enter("ENTER") advance(4)
    assert(not view.tour and not film.on and not film.cam and not film.focus,"the camera stayed behind")
    local quiet=blocks advance(2) assert(blocks==quiet,"controls stayed blocked after a walkthrough")
    -- Another mod's reset ends it as well.
    enter("HOME") setting("tours","Your first job") enter("ENTER") advance(6) assert(view.tour)
    neighbors["vise.mods.restore_all"]() advance(2)
    assert(not view.tour and not film.on and not film.cam and not film.focus)
    enter("HOME") setting("tours","Offer walkthroughs") enter("ENTER") assert(view.settings[view.selected][2]=="Off") enter("ENTER") enter("HOME")
    print("PASS walkthroughs play over the menu and the map, and give the camera back")
end
do
    -- A whole run in the real menu and main loop: choose, load, deliver, get paid.
    local grow for i,s in ipairs(World.sites) do if s.label=="Industrial Weed Grow" then grow=i end end
    local place=World.sites[grow]
    local kept=w.bases[grow].owner
    if w.job then S.pass(w) end
    cfg.encounters=false w.event=nil w.warAt=w.t+9999 w.war=nil w.plan=nil w.claim=nil
    w.bases[grow].owner=World.player w.bases[grow].vacantUntil=nil
    player.x,player.y,player.z=place.x+900,place.y,place.z advance(20)
    w.runs.stock.weed=20 w.runs.heat=0 w.runs.tip=nil w.runs.tipAt=w.t+9999
    -- SHOT-ready
    enter("HOME") for _=1,3 do enter("E") end
    assert(view.tab==2 and not view.tabs) sees("Your product") sees("Choose a buyer")
    -- SHOT-runs
    assert(view.runs.pane=="product" and view.runs.sel==1 and view.runs.rows[1].have>=20)
    enter("ENTER") enter("DOWN") enter("ENTER") assert(view.primary=="Drive it myself") sees("Send my crew")
    -- SHOT-act
    enter("BACKSPACE") assert(view.open and view.runs.pane=="buyer") enter("ENTER") enter("ENTER")
    local a=assert(w.runs.active) assert(not view.open and a.stage=="collect") advance(3)
    assert(store.runs and type(store.runs.main)=="string","the run was not saved")
    assert(findMarker("Pick up - Industrial Weed Grow"),"no marker for the pickup")
    assert(view.run and view.run.title=="Industrial Weed Grow")
    -- SHOT-hud
    a.ambush=false
    local truck="CAR0000000000001" entities[truck]={x=place.x,y=place.y,z=place.z,model="truck"} player.ride=truck
    player.x,player.y=place.x,place.y advance(35)
    assert(a.stage=="deliver" and w.runs.stock.weed<20,"the load was not picked up") assert(findMarker("Deliver - "..a.to))
    -- Reloading a save in the middle of a run is covered by the save test.
    local spot for _,q in ipairs(require("../src/venues")) do if q.label==a.to then spot=q end end
    local due=w.pending
    player.x,player.y,player.z=spot.x,spot.y,spot.z entities[truck].x,entities[truck].y,entities[truck].z=spot.x,spot.y,spot.z
    advance(35)
    assert(not w.runs.active and w.pending==due+a.pay,"the run did not pay") assert(not findMarker("Deliver - ") and w.runs.heat>0)
    player.ride=nil entities[truck]=nil advance(3)
    -- H explains the page, and Contracts only puts everything away.
    enter("HOME") for _=1,3 do enter("E") end enter("H") advance(4) assert(view.tour and view.tour.title=="Drug runs") enter("BACKSPACE") advance(4)
    w.bases[grow].owner=kept advance(3)
    assert(w.runs.stock.weed==0)
    print("PASS a drug run goes from the menu to the pickup, the buyer and BuckMe")
end
do
    -- A closing button that never reads as let go must not keep looking and fighting blocked.
    enter("HOME") assert(view.open)
    held="BACKSPACE" advance(1,"BACKSPACE") assert(not view.open)
    advance(2) assert(next(controls),"the closing press leaked into the game")
    advance(14)
    assert(not next(controls) and not next(prompts),"controls stayed blocked")
    held=nil advance(2)
    print("PASS controls come back after closing, even with a stuck button")
end

-- Longer scenes played through the whole mod.
do
local function text() return table.concat(drawn," / ") end
local function check(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function watch(s) local got for _,n in ipairs(w.feed) do if (n.who.." "..n.text):find(s,1,true) then got=n end end return got end
local grow,place for i,s in ipairs(World.sites) do if s.label=="Industrial Weed Grow" then grow,place=i,s end end
local function ready()
    if w.job then S.pass(w) end
    cfg.encounters=false w.event=nil w.warAt=w.t+9999 w.war=nil w.plan=nil w.claim=nil
    w.bases[grow].owner=World.player w.bases[grow].vacantUntil=nil
    w.runs.stock.weed=20 w.runs.heat=0 w.runs.tip=nil w.runs.tipAt=w.t+9999 w.runs.active=nil w.runs.owed=0 w.runs.crew={}
    player.ride=nil player.x,player.y,player.z=place.x+900,place.y,place.z advance(20)
end
local truck="CAR0000000000009"
local function drive(x,y,z) entities[truck]=entities[truck] or {model="truck"} local e=entities[truck] e.x,e.y,e.z=x,y,z player.ride=truck player.x,player.y,player.z=x,y,z end
local function spotOf(l) for _,q in ipairs(require("../src/venues")) do if q.label==l then return q end end end
local function open(n) for _=1,3 do if not view.open then break end enter("F3") end enter("F3") if view.tabs==nil then end for _=1,9 do if view.tab==n then break end enter("E") end if view.tabs then enter("ENTER") end assert(view.tab==n,"tab "..tostring(view.tab)) end
local function load()
    ready()
    enter("HOME") for _=1,3 do enter("E") end assert(view.tab==2)
    enter("ENTER") enter("ENTER") enter("ENTER")
    local a=assert(w.runs.active,"no run") drive(place.x,place.y,place.z) advance(35) assert(a.stage=="deliver") return a
end
check("dying with a load loses it, clears the marker and says so",function()
    local a=load() a.ambush=false advance(4)
    local due=w.pending player.dead=true advance(8) player.dead=nil player.ride=nil advance(60)
    assert(not w.runs.active,"still running") assert(w.pending==due) assert(watch("Run lost"),"nothing said") assert(not findMarker("Deliver - "),"marker left")
end)
check("crew sent with a load are never your bodyguard, are saved, and pay once after what you owe",function()
    ready() w.runs.owed=100
    local function hire() local q=S.identity(w,"Civilian") assert(S.crew.hire(w,{uid=q.uid,name=q.name,owner="Civilian",role="Local",status="Met"})) return (S.crew.find(w,q.uid)) end
    local one,two=hire(),hire() advance(4)
    local prior=S.guard.active S.guard.active=function() return one.uid end
    enter("HOME") for _=1,3 do enter("E") end enter("ENTER") enter("ENTER") if view.primary~="Send my crew" then enter("RIGHT") end if view.primary~="Send my crew" then enter("DOWN") end enter("ENTER")
    S.guard.active=prior
    local c=assert(w.runs.crew[1],"nobody left") assert(c.uid==two.uid,"the bodyguard was sent away")
    if view.open then enter("HOME") end advance(3)
    assert(#w.runs.crew==1) assert(store.runs and store.runs.crew,"not saved")
    c.odds=0 c.back=w.t local due=w.pending advance(6) assert(#w.runs.crew==0 and w.pending==due+c.pay-100 and w.runs.owed==0,"pay "..w.pending-due.." of "..c.pay)
end)
check("a world reset leaves nobody from an ambush behind",function()
    local a=load() a.ambush=true a.odds=50 a.police=false local s=spotOf(a.to) local known={} for id in pairs(entities) do known[id]=true end visible=false
    drive(s.x+110,s.y,s.z) advance(120) local foes={} for id in pairs(entities) do if not known[id] then table.insert(foes,id) end end assert(#foes>=2)
    neighbors["vise.mods.restore_all"]() advance(3) mission=true advance(6)
    for _,id in ipairs(foes) do assert(not entities[id],"ambusher left behind") end mission=false advance(30) w.runs.active=nil player.ride=nil player.x+=900 advance(10)
end)
check("an offered walkthrough starts with its key",function()
    if w.job then S.pass(w) end w.crew=w.crew or {}
    for _=1,700 do advance(1) if text():find("Walkthrough:",1,true) then break end end
    assert(text():find("Walkthrough:",1,true),"never offered") advance(1,"H") advance(8) assert(view.tour,"H did nothing") enter("BACKSPACE") advance(4)
end)
do
    -- Gang news: his text, GTA's alert, and no card of ours. Quick mode's pace.
    w.options.quick=true
    if w.job then S.pass(w) end w.offerWorld=w.world+99999 gtaPhone.close() advance(700)
    local before=#gtaPhone.notices
    S.say(w,"Turf","The test family took the old pier.") advance(4)
    local n=gtaPhone.notices[#gtaPhone.notices]
    assert(#gtaPhone.notices==before+1 and n.title=="John Dog" and n.text:find("The test family took the old pier.",1,true),n.text)
    for _,c in ipairs(view.notices or {}) do assert(not c.body:find("test family",1,true),"told twice") end
    w.options.texts=false advance(2) S.say(w,"Turf","The test family lost the old pier.") advance(4)
    local card=false for _,c in ipairs(view.notices or {}) do card=card or c.body:find("lost the old pier",1,true)~=nil end
    assert(card,"without his texts the card has to show") w.options.texts=true advance(2)
    print("PASS gang news arrives as a text from John, or as a card without him")
end
check("a bribe pays now, and breaking a promise costs reputation",function()
  for _,W in ipairs({"bribe","spare"}) do
    if w.job then S.pass(w) end w.offerWorld=nil S.offer(w,player.x,player.y) local job=w.job assert(S.accept(w))
    local h,known=job.hunt,{} for id in pairs(entities) do known[id]=true end
    player.x,player.y,player.z=h.x,h.y-90,h.z screenX=nil visible=true
    local who for _=1,60 do advance(4) for id,e in pairs(entities) do if not known[id] and e.model:upper()==job.model:upper() then who=id end end if who then break end end
    local e=entities[assert(who,"no target")] screenX=.5 player.x,player.y,player.z=e.x,e.y-20,e.z for _=1,40 do if h.found then break end advance(1) end assert(h.found)
    player.x,player.y=e.x,e.y-2 advance(3) advance(1,"U") advance(1) assert(view.talk,"no talk")
    local function say(test) for n,x in ipairs(view.talk.items) do if test(x.choice) then while view.talk.row<n do advance(1,"DOWN") end advance(1,"ENTER") advance(1) return true end end end
    local due,deal=w.pending,S.deal(job) for _=1,8 do if say(function(c) return c.act==W end) then break end assert(say(function(c) return c.to and not c.act end),"dead end") end
    assert(not w.job) assert(w.pending==due+(if W=="bribe" then deal else 0),"money "..w.pending-due) assert(store.pending==w.pending and store.known,"not saved")
    if view.talk then say(function(c) return c.act=="leave" end) end
    w.rep=3 entities[who].hurt=p entities[who].dead=true advance(12) assert(w.rep==(if W=="spare" then 2 else 3),W.." rep "..w.rep) player.x+=700 advance(12)
  end
end)
check("the leads page lists what you learned",function()
    if w.job then S.pass(w) end require("../src/known").learn(w,"forger","Len Massey") require("../src/known").learn(w,"breath","Ramon Vidal")
    enter("HOME") for _=1,9 do if view.tab==5 then break end enter("E") end enter("ENTER") if view.primary=="Done" then enter("BACKSPACE") end
    for _=1,8 do if view.filter==7 then break end enter("LEFT") end enter("ENTER") assert(view.filter==7 and view.leads and view.leads.total>=2,"leads "..tostring(view.leads and view.leads.total))
    enter("HOME")
end)
check("messages can go to the phone",function()
    if view.open then enter("HOME") end w.options.messages="phone" local n=#gtaPhone.notices S.say(w,"Crew","A test message for the phone.") advance(8)
    local g=gtaPhone.notices[#gtaPhone.notices] assert(#gtaPhone.notices>n and tostring(g.title):find("Crew") and tostring(g.text):find("test message")) w.options.messages="right"
end)
check("a new hire says something in their own words",function()
    if w.job then S.pass(w) end ready() local q=S.identity(w,"Civilian") assert(S.crew.hire(w,{uid=q.uid,name=q.name,owner="Civilian",role="Local",status="Met"})) advance(4)
    local s for _,x in ipairs(drawn) do if tostring(x):find('"',1,true) then s=x end end assert(s)
end)
check("a favor comes back a day later",function()
    require("../src/known").owe(w,777123,"Len Massey",250) local due=w.pending w.world+=90000 for k in pairs({}) do end game+=90000 advance(12)
    assert(watch("wouldn't forget"))
end)
local function noted(s) for _=1,60 do if text():find(s,1,true) then return true end advance(1) end return false end
w.event=nil w.runs.active=nil w.warAt=w.t+9999 if view.open then enter("HOME") end player.ride=nil if w.job then S.pass(w) end advance(12)
local function offer() w.offerWorld=nil S.offer(w,player.x,player.y) advance(4) return assert(w.job) end
local job=offer()
check("taking a job in the menu sets the GPS",function()
    custom=false selectedIcon=nil
    enter("HOME") for _=1,8 do if view.tab==1 then break end enter("Q") end
    for _=1,4 do if view.pane=="actions" then break end enter("RIGHT") end
    local g=gpsCalls enter("ENTER") assert(job.active) enter("HOME") advance(12)
    assert(gpsCalls==g+1,"gpsCalls "..g.." -> "..gpsCalls)
    local _,area=findMarker("Search area - ") assert(selectedIcon==area)
end)
check("the step card is on screen",function()
    advance(4) assert(view.step and view.step.title==job.hunt.label,"no step in view") sees(job.hunt.label)
end)
check("after dying the job and its route come back",function()
    local g=gpsCalls selectedIcon=nil player.dead=true advance(8) player.dead=nil advance(40)
    assert(w.job==job,"job gone") assert(noted("Still on the job"),"no notice: "..text():sub(1,300)) assert(gpsCalls==g+1,"no route "..gpsCalls-g)
end)
check("the target has a health bar, and the summary follows",function()
    local h=job.hunt local known={} for id in pairs(entities) do known[id]=true end
    player.x,player.y,player.z=h.x,h.y-90,h.z
    local who for _=1,60 do advance(4) for id,e in pairs(entities) do if not known[id] and e.model:upper()==job.model:upper() then who=id end end if who then break end end
    local e=entities[assert(who,"no target")]
    screenX=.5 visible=true player.x,player.y,player.z=e.x,e.y-20,e.z
    for _=1,40 do if h.found then break end advance(1) end assert(h.found)
    assert(not view.boss) e.cap=e.cap or 100 e.hp=e.cap*.5 advance(3) assert(view.boss and view.boss.name==job.name,"no health bar")
    sees("Contract target")
    e.hurt=p e.dead=true advance(3) assert(not w.job,"not finished")
    assert(noted(job.name.." is done"),"no summary: "..text():sub(1,500))
end)
advance(200) player.x+=600 advance(12)
check("John warns you by text that the target is in danger, the map and labels follow, and saving him pays",function()
    if view.open then enter("HOME") end
    if w.job then S.pass(w) end
    w.options.texts=true w.options.searchTips=true advance(8)
    -- Move his letters on to Oscar Leal.
    w.dogSent=26 w.letters=nil Mail.init(w) w.offerWorld=nil S.offer(w,player.x,player.y)
    local job=assert(w.job) assert(job.name=="Oscar Leal",job.name) assert(S.accept(w))
    local h=job.hunt h.guards=2
    local known={} for id in pairs(entities) do known[id]=true end
    player.x,player.y,player.z=h.x,h.y-90,h.z screenX=nil visible=true
    local him,men
    for _=1,80 do
        advance(4) him,men=nil,{}
        for id,e in pairs(entities) do if not known[id] then if e.model:upper()==job.model:upper() then him=id else table.insert(men,id) end end end
        if him and #men>=2 then break end
    end
    local e=entities[assert(him,"he never came")] assert(#men>=2,"nobody was with him")
    screenX=.5 player.x,player.y,player.z=e.x,e.y-20,e.z
    for _=1,120 do if h.twist then break end advance(1) end
    assert(h.found and h.twist=="known" and w.job==job,"John never spoke up") advance(60)
    local said=table.concat(texts()," ") assert(said:find("I had this the wrong way around",1,true) and said:find("aren't with Oscar Leal",1,true),said)
    assert(objectives[#objectives]:find("Protect Oscar Leal",1,true),objectives[#objectives])
    assert(findMarker("Protect - Oscar Leal") and not findMarker("Target - Oscar Leal"),"the map still calls him a target")
    local pending,jobs=w.pending,w.jobs
    for _,id in ipairs(men) do entities[id].hurt=p entities[id].dead=true end
    advance(60)
    assert(not w.job and w.reply.saved and w.jobs==jobs+1 and w.pending==pending+w.reply.amount,"saving him paid nothing")
    assert(entities[him] and not entities[him].dead) assert(ordered[him]=="wander" or ordered[him]=="walk","he stayed on the ground")
    assert(not findMarker("Protect - Oscar Leal"))
    assert(noted("Oscar Leal is safe"),"the summary: "..text():sub(1,400))
    enter("HOME") assert(table.concat(drawn," ")) enter("HOME")
    player.x+=600 advance(40) assert(not entities[him],"he never left")
end)
advance(200)
check("messages wait for the end of a walkthrough, and its own invitation goes away",function()
    if w.job then S.pass(w) end w.options.messages="right"
    player.x,player.y,player.z=World.sites[grow].x+900,World.sites[grow].y,World.sites[grow].z advance(1200)
    local function shown(s) return text():find(s,1,true)~=nil end
    enter("HOME") setting("tours","Your first job") enter("ENTER") advance(6) assert(view.tour)
    S.say(w,"Crew","Kept for later")
    for _=1,160 do advance(1) assert(view.tour) assert(not shown("Kept")) end
    enter("BACKSPACE") advance(2) if view.open then enter("HOME") end local seen for _=1,900 do advance(1) seen=seen or shown("Kept") end assert(seen,"the message was lost")
    if view.open then enter("HOME") end
end)
check("closing the menu any way puts back a look you did not save",function()
    local before=store.screen and store.screen.theme
    enter("HOME") setting("screen","Theme") enter("RIGHT") advance(2) enter("HOME") assert(not view.open)
    assert((store.screen and store.screen.theme)==before)
end)
check("starting a new campaign keeps the old one with the saves you made before",function()
    if view.open then enter("HOME") end
    enter("HOME") setting("about","Start a new campaign") assert(view.primary=="Start over") local old=w
    w.pending=4321 enter("ENTER") assert(view.primary=="Confirm") enter("ENTER") advance(60)
    assert(not view.open and loadedSlot~="CAMP0015","still in the old campaign") local new=assert(extraSlots[loadedSlot..".campaign"],"the new campaign was not saved")
    assert((new.pending or 0)==0 and store.pending==4321,"the old campaign changed")
end)
check("a shared campaign pays in whichever story you play",function()
    extraSlots.shared="CAMP0015" loadNumber+=1 loadedSlot="CAMP0030" advance(400)
    local b=bank game+=2*86400 advance(60) game+=86400 advance(200) assert(bank>b,"never paid")
end)
end
