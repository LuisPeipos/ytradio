# ytradio 🎵

Radio y música de YouTube **en la terminal**, con feeling de Spotify: búsqueda con
miniaturas, mix/radio continuo, controles de escritorio (MPRIS) y título en vivo.

> Es un envoltorio fino y pragmático sobre tres herramientas excelentes:
> **ytfzf** (buscar), **yt-dlp** (extraer) y **mpv** (reproducir).

## Demo

```
$ ytradio radio oliver tree
# → menú con miniaturas → eliges un tema → suena su MIX (lista continua afín)
♪  Oliver Tree - Cowboys Don't Cry
   ▶  00:00:11 ━━●───────────────────────────   7% 00:02:35
```

> 🚧 **TODO**: GIF de demo pendiente. Genéralo con `./scripts/record-demo.sh`
> (graba con asciinema → convierte a GIF con agg) y se incrustará aquí.

## Características
- 🔎 **Búsqueda con miniaturas** dentro de la terminal (vía chafa).
- 📻 **Mix/radio continuo**: a partir de un tema, encadena temas afines.
- ⚡ **Arranque rápido**: `lazy-playlist` → empieza a sonar en segundos, no espera a
  procesar los ~300 temas del mix; `prefetch-playlist` → saltos instantáneos.
- 🎛️ **Controles de escritorio (MPRIS)**: aparece en el widget de medios de GNOME/KDE
  y responde a las teclas multimedia (⏮ ⏯ ⏭). Vía `mpv-mpris`.
- 🏷️ **Título en vivo**, tiempo y barra de progreso, con indicador **▶ / ⏸ PAUSA**.
- 📜 **Historial en pantalla**: cada tema deja su `♪ título` → ves la lista de lo ya sonado.
- ⏯️ **Retomar podcasts/vídeos largos**: `ytradio continue` lista lo que quedó a medias
  (con título y posición) y retoma justo donde lo dejaste, aunque hayan pasado días.
- 🔁 **Reintento al arrancar**: si YouTube rechaza el vídeo antes de que suene (403),
  `radio` y `continue` lo intentan hasta 2 veces más.
- 🤫 **Salida limpia**: silencia el ruido de mpv (URLs, tracks, tags) y deja solo lo útil.

## Uso
```
ytradio radio <búsqueda>   # elige un tema → suena su MIX/radio
ytradio list  <búsqueda>   # busca PLAYLISTS y reproduce la elegida entera
ytradio play  <búsqueda>   # menú con miniaturas (Tab marca, Enter reproduce)
ytradio all   <búsqueda>   # reproduce todos los resultados sin menú
ytradio now                # muestra la canción actual (necesita playerctl)
ytradio continue           # lista lo que quedó a medias y retoma
ytradio --help
```

Controles mientras suena (mpv): `Espacio` pausa · `>`/`<` siguiente/anterior · `←`/`→` 5 s ·
`↓`/`↑` 1 min · `AvPág`/`RePág` 10 min · `g` ir a (`41`, `1:05:00`, `50%`) · `q` salir.
En el escritorio: widget de medios + teclas multimedia.

### Retomar lo que quedó a medias
`ytradio continue` muestra con `fzf` cada episodio o vídeo sin terminar —título,
posición y duración— y al elegirlo lo relanza; mpv retoma solo desde donde
lo dejaste (aunque hayan pasado días). Un tema desaparece de la lista en
cuanto lo terminas de escuchar. Lo hace posible un pequeño hook de mpv
(`scripts/ytradio-history.lua`, instalado por `install.sh`) que registra
título + posición cada 15 segundos, al pausar y al cerrar, así que cerrar la
pestaña de la terminal no la pierde. Solo registra lo que abres con
`ytradio`, no el resto de vídeos que veas con mpv. No cuenta lo que dejes antes
de los 30 segundos, ni lo que dure menos de 10 minutos (para que no se llene de
canciones saltadas; se cambia con `YTRADIO_MIN_MINUTES`).

La lista se guarda en `${XDG_DATA_HOME:-~/.local/share}/ytradio/history.tsv`.

## Instalación
```bash
git clone https://github.com/LuisPeipos/ytradio.git
cd ytradio
./install.sh        # enlaza ytradio en ~/.local/bin y sus scripts en ~/.config/mpv/scripts
```

### Dependencias
| Paquete | Para qué | Debian/Ubuntu |
|---|---|---|
| `ytfzf` | búsqueda + menú | [pystardust/ytfzf](https://github.com/pystardust/ytfzf) |
| `mpv` | reproducción | `apt install mpv` |
| `yt-dlp` | extracción de stream | release oficial de yt-dlp |
| `jq` | leer los resultados de la búsqueda | `apt install jq` |
| `fzf` | menús de `radio` y `continue` | `apt install fzf` |
| `chafa` | miniaturas en terminal | `apt install chafa` |
| `mpv-mpris` *(recomendado)* | controles de escritorio | `apt install mpv-mpris` |
| `playerctl` *(recomendado)* | `ytradio now` + teclas | `apt install playerctl` |

## Configuración
- `YTRADIO_INVIDIOUS` — instancia Invidious para buscar playlists en `list`
  (por defecto `https://inv.thepixora.com`).
- `YTRADIO_MIN_MINUTES` — duración mínima, en minutos, para que algo entre en
  `continue` (por defecto `10`; `0` lo guarda todo). Lo que ya está en la lista no
  se borra al cambiarla. Ejemplo: `export YTRADIO_MIN_MINUTES=20`.

## Créditos
`ytradio` no reinventa nada: orquesta tres herramientas excelentes.
- [ytfzf](https://github.com/pystardust/ytfzf) — búsqueda y menú interactivo.
- [yt-dlp](https://github.com/yt-dlp/yt-dlp) — extracción de streams de YouTube.
- [mpv](https://mpv.io/) + [mpv-mpris](https://github.com/hoyon/mpv-mpris) — reproducción y controles de escritorio.

## Licencia
MIT — ver [LICENSE](LICENSE).
