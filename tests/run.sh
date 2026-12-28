#!/usr/bin/env bash
# Pruebas del reintento de arranque, con mpv, fzf, ytfzf y sleep simulados: ./tests/run.sh
# MPV_CODES son los códigos con los que va saliendo mpv en cada llamada.
set -uo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/data/ytradio"

cat > "$TMP/bin/mpv" <<'S'
#!/usr/bin/env bash
echo "${*: -2}" >> "$TMP/calls"
n=$(wc -l < "$TMP/calls")
read -ra codes <<< "$MPV_CODES"
code=${codes[n - 1]}
[ "$code" = KILL ] && kill -9 $$
exit "$code"
S
cat > "$TMP/bin/sleep" <<'S'
#!/usr/bin/env bash
echo "$1" >> "$TMP/sleeps"
[ -z "${INT_ON_SLEEP:-}" ] || kill -INT 0
S
printf '#!/usr/bin/env bash\nhead -1\n' > "$TMP/bin/fzf"
cat > "$TMP/bin/ytfzf" <<'S'
#!/usr/bin/env bash
echo '[{"title":"Tema","channel":"Canal","duration":"1:00","views":"1","date":null,"url":"https://www.youtube.com/watch?v=abc","thumbs":"x"}]'
S
printf '#!/usr/bin/env bash\n' > "$TMP/bin/yt-dlp"
chmod +x "$TMP"/bin/*
printf '1\t754\t7200\tEpisodio\thttps://www.youtube.com/watch?v=xyz\n' > "$TMP/data/ytradio/history.tsv"

failed=0
# check <nombre> <subcomando> <códigos de mpv> <código esperado> <llamadas esperadas>
check() {
  local name=$1 sub=$2 codes=$3 want_rc=$4 want_calls=$5 rc=0 calls sleeps args=()
  [ "$sub" = radio ] && args=(busqueda)
  : > "$TMP/calls"; : > "$TMP/sleeps"
  # setsid: un grupo propio, para que el Ctrl+C simulado no alcance a las pruebas
  TMP="$TMP" MPV_CODES="$codes" PATH="$TMP/bin:$PATH" HOME="$TMP" XDG_DATA_HOME="$TMP/data" \
    setsid -w "$HERE/bin/ytradio" "$sub" ${args[@]+"${args[@]}"} > "$TMP/out" 2>&1 || rc=$?
  calls=$(wc -l < "$TMP/calls"); sleeps=$(wc -l < "$TMP/sleeps")
  if [ "$rc" = "$want_rc" ] && [ "$calls" = "$want_calls" ] && [ "$(sort -u "$TMP/calls" | wc -l)" = 1 ]; then
    echo "ok    $sub: $name"
  else
    echo "FALLA $sub: $name (código $rc, $calls llamadas, $sleeps esperas)"; cat "$TMP/calls" "$TMP/out"; failed=1
  fi
}

for sub in continue radio; do
  check "suena a la primera"              "$sub" "0"     0   1
  check "falla una vez y suena"           "$sub" "2 0"   0   2
  check "falla dos veces y suena"         "$sub" "2 2 0" 0   3
  check "falla siempre: para al tercero"  "$sub" "2 2 2" 2   3
  check "Ctrl+C en mpv no reintenta"      "$sub" "4"     4   1
  check "corte a mitad no reintenta"      "$sub" "3"     3   1
  check "mpv muerto no reintenta"         "$sub" "KILL"  137 1
  INT_ON_SLEEP=1 check "Ctrl+C en la espera lo deja" "$sub" "2 0" 130 1
done
check "retoma en la posición guardada" continue "2 0" 0 2
grep -q -- '--start=754 https://www.youtube.com/watch?v=xyz' "$TMP/calls" || { echo "FALLA: sin --start en el reintento"; failed=1; }
exit "$failed"
