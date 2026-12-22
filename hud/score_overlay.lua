-- KOF '99 MVS (kof99), MAME 0.289. Read-only 1P scoring overlay.
-- No input, RAM writes, state loads, or changes to the game timer.
if _G.kof99_hud then return end
assert(emu.romname() == "kof99", "This overlay only supports kof99")
local machine = manager.machine
local screen = machine.screens[":screen"]
local cpu = machine.devices[":maincpu"]
local ram = cpu.spaces.program
local hud = {}
_G.kof99_hud = hud

local function reset()
    hud.age = 999
    hud.base = nil
    hud.pending = false
    hud.delta = nil
    hud.timer_age = 999
end
reset()
hud.reset = emu.add_machine_reset_notifier(reset)

local function bcd(raw)
    local value, place = 0, 1
    for i = 1, 8 do
        local digit = raw & 15
        if digit > 9 then return nil end
        value = value + digit * place
        place = place * 10
        raw = raw >> 4
    end
    return value
end

-- Scoring code writes the packed BCD bytes separately. Do not count
-- initialization or the value restored when the next fighter enters.
hud.watch = ram:install_write_tap(0x1081fe, 0x1081ff, "p1_base", function()
    local pc = cpu.state.PC.value
    if pc == 0x15bda or pc == 0x15bdc then hud.pending = true end
end)
hud.timer = ram:install_write_tap(0x10a7e6, 0x10a7e7, "round_clock", function()
    if cpu.state.PC.value == 0x2abae then hud.timer_age = 0 end
end)
hud.frame = emu.add_machine_frame_notifier(function()
    hud.age = hud.age + 1
    hud.timer_age = hud.timer_age + 1
    local value = bcd(ram:read_u32(0x1081fc))
    if value and hud.base and hud.pending and value > hud.base then
        hud.delta = value - hud.base
        hud.age = 0
    elseif not value or not hud.base or value < hud.base then
        hud.delta = nil
    end
    hud.pending = false
    hud.base = value
end)
emu.register_frame_done(function()
    if not hud.base or (hud.timer_age > 90 and hud.age > 90) then return end
    local last = hud.delta and hud.age <= 150 and ("+" .. hud.delta) or "--"
    screen:draw_box(116, 44, 204, 55, 0x90203448, 0xc0101722)
    screen:draw_text(119, 45, "P1 BASE: " .. hud.base, 0xfff4f7ff, 0)
    screen:draw_text(165, 45, "LAST: " .. last, 0xffaee68a, 0)
end, "frame")
