-- Barra de progreso para la línea de estado del terminal.
-- mpv no tiene una propiedad con la barra, así que este script la calcula y la deja en
-- user-data/ytradio/bar; ytradio la pinta con ${user-data/ytradio/bar} en --term-status-msg.
-- Sin duración conocida (directos) la barra queda vacía.
--
-- mpv carga este script en todas sus reproducciones: sin la variable que pone
-- bin/ytradio no hace nada, para no cambiar teclas (g, RePág, AvPág) en el resto.
if (os.getenv("YTRADIO_HISTORY_FILE") or "") == "" then
    return
end

local WIDTH = 30

-- Modo «ir a» (tecla g): mientras se teclea el destino, la barra muestra el prompt.
local goto_buf = nil

local function update()
    if goto_buf then
        mp.set_property("user-data/ytradio/bar",
            "ir a ▸ " .. goto_buf .. "_   (min · mm:ss · h:mm:ss · 50% — Enter/Esc)")
        return
    end
    local pct = mp.get_property_number("percent-pos")
    if not pct or not mp.get_property_number("duration") then
        mp.set_property("user-data/ytradio/bar", "")
        return
    end
    local filled = math.floor(pct / 100 * WIDTH + 0.5)
    if filled > WIDTH then filled = WIDTH end
    local bar = string.rep("━", filled) .. (filled < WIDTH and "●" .. string.rep("─", WIDTH - filled - 1) or "")
    mp.set_property("user-data/ytradio/bar", string.format("%s %3d%%", bar, math.floor(pct)))
end

mp.set_property("user-data/ytradio/bar", "")
mp.observe_property("percent-pos", "number", update)
mp.observe_property("duration", "number", update)

-- «41» = minuto 41 · «41:30» · «1:05:00» · «50%». Sin ratón en el terminal, esto
-- sustituye a arrastrar la barra.
local GOTO_KEYS = {"0","1","2","3","4","5","6","7","8","9",":","%","BS","ENTER","KP_ENTER","ESC","g"}

local function goto_end()
    goto_buf = nil
    for _, k in ipairs(GOTO_KEYS) do mp.remove_key_binding("ytradio-goto-" .. k) end
    update()
end

local function goto_seek()
    local buf = goto_buf or ""
    goto_end()
    local pct = buf:match("^(%d+)%%$")
    if pct then
        mp.commandv("seek", pct, "absolute-percent")
        return
    end
    local secs, n = 0, 0
    for part in buf:gmatch("[^:]+") do
        secs = secs * 60 + tonumber(part); n = n + 1
    end
    if n == 0 or buf:find("::") or buf:sub(-1) == ":" then return end
    if n == 1 then secs = secs * 60 end   -- un número suelto = minutos
    mp.commandv("seek", tostring(secs), "absolute")
end

local function goto_key(k)
    if k == "ENTER" or k == "KP_ENTER" then return goto_seek() end
    if k == "ESC" or k == "g" then return goto_end() end
    if k == "BS" then
        goto_buf = goto_buf:sub(1, -2)
    elseif #goto_buf < 10 then
        goto_buf = goto_buf .. k
    end
    update()
end

mp.add_key_binding("g", "ytradio-goto", function()
    if not mp.get_property_number("duration") then return end
    goto_buf = ""
    for _, k in ipairs(GOTO_KEYS) do
        mp.add_forced_key_binding(k, "ytradio-goto-" .. k, function() goto_key(k) end)
    end
    update()
end)

-- Saltos largos: ↑/↓ ya son ±1 min de serie; RePág/AvPág ±10 min.
mp.add_key_binding("PGUP", "ytradio-fwd10", function() mp.commandv("seek", "600") end)
mp.add_key_binding("PGDWN", "ytradio-back10", function() mp.commandv("seek", "-600") end)
