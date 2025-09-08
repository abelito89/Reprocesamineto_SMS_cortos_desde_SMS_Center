#!/bin/bash

# =============================================
# CONFIGURACI�N INICIAL
# =============================================
LOG_DIR="/home/etecsa/Scritps_de_Yoa/pruebas/otras_pruebas_gabriel/recovery_logs"
LOG_FILE="${LOG_DIR}/limit_move_$(date +%Y%m%d).log"
MAX_DEST_FILES=8000

declare -a ORIGEN_DIRS=(
    "/var/opt/OCC/sms-center/10.90.12.149-MT/in"
)

declare -a PATTERNS=(
    'prm*.unl'
)

DESTINO="/var/opt/OCC/sms-center/10.90.12.149-MT/in/Entrada"

# =============================================
# FUNCIONES AUXILIARES
# =============================================
init_logging() {
    [ ! -d "$LOG_DIR" ] && mkdir -p "$LOG_DIR"
    exec > >(tee -a "$LOG_FILE") 2>&1
}

progress_bar() {
    local progress=$1 total=$2
    local percent=$((100 * progress / total))
    printf "\rProgreso: [%-50s] %d%%" $(printf "#%.0s" $(seq 1 $((percent/2)))) $percent
}

validate_directory() {
    local dir="$1"
    [ ! -d "$dir" ] && { echo "ERROR: Directorio $dir no existe" >&2; exit 1; }
    [ ! -w "$dir" ] && { echo "ERROR: Sin permisos en $dir" >&2; exit 1; }
}

# =============================================
# VALIDACIONES INICIALES
# =============================================
init_logging
echo "=== Iniciando proceso $(date) ==="

for dir in "${ORIGEN_DIRS[@]}" "$DESTINO"; do
    validate_directory "$dir"
done

# =============================================
# L�GICA PRINCIPAL
# =============================================
current_dest=$(find "$DESTINO" -maxdepth 1 -type f | wc -l)
echo "=== Archivos en destino: $current_dest/$MAX_DEST_FILES ==="

available=$((MAX_DEST_FILES - current_dest))
[ "$available" -le 0 ] && {
    echo "ERROR: Destino lleno. Elimine archivos o aumente MAX_DEST_FILES" >&2
    exit 1
}

read -p "Archivos a mover (m�x $available): " cantidad
[[ "$cantidad" =~ ^[0-9]+$ ]] || { echo "ERROR: Entrada no num�rica" >&2; exit 1; }
[ "$cantidad" -gt "$available" ] && cantidad="$available"

echo "=== Buscando archivos... ==="
archivos=()
find_args=()
for pattern in "${PATTERNS[@]}"; do
    find_args+=("-name" "$pattern" "-o")
done
unset 'find_args[${#find_args[@]}-1]'

while IFS= read -r -d $'\0' file; do
    archivos+=("$file")
done < <(find "${ORIGEN_DIRS[@]}" -type f \( "${find_args[@]}" \) -print0)

total_archivos=${#archivos[@]}
[ "$total_archivos" -eq 0 ] && { echo "ERROR: No se encontraron archivos v�lidos" >&2; exit 1; }
[ "$cantidad" -gt "$total_archivos" ] && cantidad="$total_archivos"

echo "=== Moviendo $cantidad archivos... ==="
contador=0
for ((i=0; i<cantidad; i++)); do
    archivo="${archivos[$i]}"
    [ -f "$archivo" ] || { echo "ERROR: $archivo no existe" >&2; continue; }

    progress_bar $((i+1)) "$cantidad"
    if mv -v "$archivo" "$DESTINO" &>> "$LOG_FILE"; then
        ((contador++))
    else
        echo -e "\nERROR: Fall� el movimiento de $archivo" >&2
    fi
done

echo -e "\n=== Resumen ==="
echo "Archivos movidos: $contador"
echo "Errores: $((cantidad - contador))"
echo "Total en destino: $(find "$DESTINO" -maxdepth 1 -type f | wc -l)/$MAX_DEST_FILES"

sudo chmod -R 777 "$DESTINO" 2>/dev/null
echo "=== Proceso completado $(date) ==="
