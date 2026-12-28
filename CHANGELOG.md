# Cambios

## 1.1.1 (2026-12-28)

- `radio` y `continue` reintentan hasta 2 veces cuando YouTube rechaza el vídeo antes de que suene (error 403).
- Pruebas del reintento en `tests/run.sh`.

## 1.1.0 (2026-12-28)

- `continue` guarda la posición y retoma donde lo dejaste, también si cierras la terminal de golpe.
- Se guarda cada 15 segundos y al pausar.
- Solo entran en `continue` los vídeos de 10 minutos o más; se cambia con `YTRADIO_MIN_MINUTES`.
- Barra de progreso, tecla `g` para ir a un punto y saltos de 10 minutos.
- Menú propio de búsqueda en `radio`, con miniaturas.
- `jq` y `fzf` pasan a ser necesarios.

## 1.0.0

- Primera versión: radio y música de YouTube en la terminal.
