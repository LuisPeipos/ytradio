-- ytradio-history.lua — registra la posición de reproducción para poder
-- retomar podcasts/vídeos largos escuchados a medias con `ytradio continue`.
--
-- Se instala en ~/.config/mpv/scripts/ (vía install.sh). Complementa
-- --save-position-on-quit (que ya deja a mpv retomar SOLO si reabres la
-- misma URL): este script añade el título legible, para poder LISTAR qué
-- hay pendiente sin tener que recordar la URL exacta.
--
-- mpv carga este script en TODAS sus reproducciones, pero solo actúa si
-- bin/ytradio lo ha lanzado: YTRADIO_HISTORY_FILE trae la ruta del historial
-- (la carpeta ya la crea bin/ytradio). Sin esa variable no registra nada.
--
-- Formato del historial: una línea por URL a medias
--   epoch<TAB>posición_seg<TAB>duración_seg<TAB>título<TAB>url
-- Se reescribe entero en cada cierre (dedup por URL); una entrada que ya
-- terminó (>=95%) o que apenas empezó (<30s) se retira en vez de guardarse.

local HISTORY_FILE = os.getenv("YTRADIO_HISTORY_FILE")
if not HISTORY_FILE or HISTORY_FILE == "" then
    return
end

local DONE_THRESHOLD = 0.95
local MIN_POSITION = 30 -- segundos mínimos para contar como "empezado"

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
    local f, err = io.open(path, "w")
    if not f then
        mp.msg.error("no se pudo guardar el historial: " .. tostring(err))
        return
    end
    for _, e in ipairs(list) do
        f:write(string.format("%s\t%s\t%s\t%s\t%s\n", e.ts, e.pos, e.dur, e.title, e.url))
    end
    f:close()
end

local function save_position()
    local url = mp.get_property("path")
    local title = mp.get_property("media-title") or url
    local pos = mp.get_property_number("time-pos")
    local dur = mp.get_property_number("duration")
    if not url or not pos or not dur or dur <= 0 then
        return
    end

    -- Si YouTube no despliega el mix, la ruta conserva &list=RD… Se guarda solo el
    -- vídeo: al retomarlo con --start, un mix empezaría TODOS sus temas ahí.
    url = url:gsub("&list=RD[^&]*", "")

    local entries = read_entries(HISTORY_FILE)

    if pos < MIN_POSITION or (pos / dur) >= DONE_THRESHOLD then
        entries[url] = nil -- terminado o casi sin empezar: fuera del pendiente
    else
        entries[url] = {
            ts = tostring(os.time()),
            pos = string.format("%.0f", pos),
            dur = string.format("%.0f", dur),
            title = title:gsub("%c", " "),
            url = url,
        }
    end
    write_entries(HISTORY_FILE, entries)
end

-- on_unload y no end-file: en end-file mpv ya ha descargado el fichero, y
-- posición y duración llegan vacías (y la ruta, vacía o la del tema siguiente).
mp.add_hook("on_unload", 50, save_position)
