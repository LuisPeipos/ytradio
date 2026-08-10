-- ytradio-history.lua — registra la posición de reproducción para poder
-- retomar podcasts/vídeos largos escuchados a medias con `ytradio continue`.
--
-- Se instala en ~/.config/mpv/scripts/ (vía install.sh). Complementa
-- --save-position-on-quit (que ya deja a mpv retomar SOLO si reabres la
-- misma URL): este script añade el título legible, para poder LISTAR qué
-- hay pendiente sin tener que recordar la URL exacta.
--
-- Formato de ~/.local/share/ytradio/history.tsv: una línea por URL a medias
--   epoch<TAB>posición_seg<TAB>duración_seg<TAB>título<TAB>url
-- Se reescribe entero en cada cierre (dedup por URL); una entrada que ya
-- terminó (>=95%) o que apenas empezó (<30s) se retira en vez de guardarse.

local utils = require("mp.utils")

local DONE_THRESHOLD = 0.95
local MIN_POSITION = 30 -- segundos mínimos para contar como "empezado"

local function history_path()
    local dir = (os.getenv("XDG_DATA_HOME") or (os.getenv("HOME") .. "/.local/share")) .. "/ytradio"
    utils.subprocess({ args = { "mkdir", "-p", dir } })
    return dir .. "/history.tsv"
end

local function read_entries(path)
    local entries = {}
    local f = io.open(path, "r")
    if not f then
        return entries
    end
    for line in f:lines() do
        local ts, pos, dur, title, url = line:match("^(%d+)\t([%d.]+)\t([%d.]+)\t(.*)\t(%S+)$")
        if url then
            entries[url] = { ts = ts, pos = pos, dur = dur, title = title, url = url }
        end
    end
    f:close()
    return entries
end

local function write_entries(path, entries)
    local list = {}
    for _, e in pairs(entries) do
        table.insert(list, e)
    end
    table.sort(list, function(a, b)
        return tonumber(a.ts) > tonumber(b.ts)
    end)
    local f = io.open(path, "w")
    if not f then
        return
    end
    for _, e in ipairs(list) do
        f:write(string.format("%s\t%s\t%s\t%s\t%s\n", e.ts, e.pos, e.dur, e.title, e.url))
    end
    f:close()
end

local function on_end_file()
    local url = mp.get_property("path")
    local title = mp.get_property("media-title") or url
    local pos = mp.get_property_number("time-pos")
    local dur = mp.get_property_number("duration")
    if not url or not pos or not dur or dur <= 0 then
        return
    end

    local path = history_path()
    local entries = read_entries(path)

    if pos < MIN_POSITION or (pos / dur) >= DONE_THRESHOLD then
        entries[url] = nil -- terminado o casi sin empezar: fuera del pendiente
    else
        entries[url] = {
            ts = tostring(os.time()),
            pos = string.format("%.0f", pos),
            dur = string.format("%.0f", dur),
            title = title:gsub("\t", " "),
            url = url,
        }
    end
    write_entries(path, entries)
end

mp.register_event("end-file", on_end_file)
