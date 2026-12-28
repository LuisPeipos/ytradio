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
-- Se reescribe entero en cada guardado (dedup por URL); una entrada que ya
-- terminó (>=95%) o que apenas empezó (<30s) se retira en vez de guardarse.

local HISTORY_FILE = os.getenv("YTRADIO_HISTORY_FILE")
if not HISTORY_FILE or HISTORY_FILE == "" then
    return
end

local DONE_THRESHOLD = 0.95
local MIN_POSITION = 30 -- segundos mínimos para contar como "empezado"
-- Duración mínima (en minutos) para entrar en la lista: sin ella se llenaría de
-- canciones saltadas. Se cambia con YTRADIO_MIN_MINUTES; 0 lo guarda todo.
local MIN_DURATION = (tonumber(os.getenv("YTRADIO_MIN_MINUTES") or "") or 10) * 60
local SAVE_INTERVAL = 15 -- segundos entre guardados mientras suena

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
    -- Se escribe aparte y se renombra: si matan mpv a mitad, el historial
    -- anterior queda entero. El pid evita que dos mpv compartan temporal.
    local tmp = path .. ".tmp" .. mp.get_property("pid", "")
    local f, err = io.open(tmp, "w")
    if not f then
        mp.msg.error("no se pudo guardar el historial: " .. tostring(err))
        return
    end
    for _, e in ipairs(list) do
        f:write(string.format("%s\t%s\t%s\t%s\t%s\n", e.ts, e.pos, e.dur, e.title, e.url))
    end
    local ok
    ok, err = f:close()
    if ok then
        ok, err = os.rename(tmp, path)
    end
    if not ok then
        os.remove(tmp)
        mp.msg.error("no se pudo guardar el historial: " .. tostring(err))
    end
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
        if not entries[url] then
            return
        end
        entries[url] = nil -- terminado o casi sin empezar: fuera del pendiente
    elseif dur < MIN_DURATION and not entries[url] then
        return -- demasiado corto; lo que ya estaba en la lista se sigue actualizando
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

-- Al cerrar la pestaña (SIGHUP) mpv muere sin pasar por on_unload, así que
-- también se guarda cada pocos segundos mientras suena, y al pausar.
local timer = mp.add_periodic_timer(SAVE_INTERVAL, save_position)
mp.observe_property("pause", "bool", function(_, paused)
    if paused then
        timer:stop()
        save_position()
    else
        timer:resume()
    end
end)
