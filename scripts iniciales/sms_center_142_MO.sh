# sms_center_142_MO.sh
#!/bin/bash

# Definiendo la ip de la conexion al servidor utilizando sftp
ip_sftp="10.90.12.142" #"10.90.2.190"
user="emm"
# pass=""
directorio_remoto=/home/mone/billproxy/billdata/bpsbill/11/backup  #/home/etecsa/Scritps_de_Yoa/pruebas/otras_pruebas_gabriel/carpeta_pruebas/copia_remota
archivo_remoto=/home/etecsa/Scritps_de_Yoa/pruebas/otras_pruebas_gabriel/carpeta_pruebas/142_MO/archivo_remoto_142_MO.txt

directorio_local=/var/opt/OCC/sms-center/10.90.12.142-MO/in/ #/home/etecsa/Scritps_de_Yoa/pruebas/otras_pruebas_gabriel/carpeta_pruebas/copia_local/
archivo_local=/home/etecsa/Scritps_de_Yoa/pruebas/otras_pruebas_gabriel/carpeta_pruebas/142_MO/archivo_local_142_MO.txt

archivos_faltantes=/home/etecsa/Scritps_de_Yoa/pruebas/otras_pruebas_gabriel/carpeta_pruebas/142_MO/archivo_faltante_142_MO.txt

procesamiento=/home/etecsa/Scritps_de_Yoa/pruebas/otras_pruebas_gabriel/carpeta_pruebas/142_MO/$(date +%Y%m%d)_procesamiento_142_MO.log

# directorio_prueba=/home/etecsa/Scritps_de_Yoa/pruebas/otras_pruebas_gabriel/carpeta_pruebas/capeta_copia/

# touch "$procesamiento"
# Para mostrar en la terminal con la ejecución manual
echo "Ejecutándose el script"

exec >> "$procesamiento" 2>&1 #|| { echo "Error configurando el .log"; exit 1;}

ultimo_archivo=$(tail -1 "$archivos_faltantes")

echo "$(date) - Iniciando procesamiento"

echo "$(date) - Conectado al servidor SFTP:$ip_sftp..." #tee $archivo_remoto
sftp $user@$ip_sftp <<EOF | awk -F'/' '{print $NF}' | grep -E '\.unl' > $archivo_remoto
ls $directorio_remoto
bye
EOF
if [ ! -f "$archivo_remoto" ];
then
echo "$(date) - ERROR: No se encontraron archivos remotos. El archivo $archivo_remoto no existe."
exit 1
fi

ls $directorio_local | grep -E '\.unl' > $archivo_local

if [ ! -f "$archivo_local" ];
then
echo "$(date) - ERROR: No se encontraron archivos locales. El archivo $archivo_local no existe."
exit 1
fi

# Limpiar espacios adicionales en el archivo remoto
sed -i 's/[[:space:]]\+$//' "$archivo_remoto"

# Limpiar archivos_faltantes antes de agregar nuevos
> "$archivos_faltantes"

# Comparar archivos
for file in $(cat "$archivo_remoto"); do
  if [[ "$file" > "$ultimo_archivo" ]]; then
    echo "$file" >> "$archivos_faltantes"
  fi
done

if [ ! -f "$archivos_faltantes" ];
then
comm -23 <(sort $archivo_remoto | uniq) <(sort $archivo_local | uniq) > $archivos_faltantes
exit 1
fi


if [ ! -s "$archivos_faltantes" ];
then
echo "$(date) - Noy hay archivos existentes por procesar."
exit 0
fi

# # Preparando comandos faltantes y creando archivo con los comandos necesarios
# # sftp $user@$ip_sftp <<EOF
# # cd $directorio_remoto
archivos_descargados=0
comandos_get=""
while IFS= read -r archivo_faltante;
do
comandos_get+="get $directorio_remoto/$archivo_faltante $directorio_local"$'\n'
((archivos_descargados++))
done < "$archivos_faltantes"



# #Ejecutar comando en SFTP
if [[ -n "$comandos_get" ]]; then
echo "$(date) - Iniciando descarga de archivos."
echo -e "$comandos_get" | sftp $user@$ip_sftp
echo "$(date) - Descarga completada."
else
echo "No hay archivos faltantes por procesar"
fi
bye

# #Contar archivos procesados
total_remotos=$(wc -l < "$archivo_remoto")
total_locales=$(wc -l < "$archivo_local")
total_faltantes=$(wc -l < "$archivos_faltantes")
cantidad_archivos=$((total_locales +archivos_descargados))


# echo "$(date) - Resumen del procesamiento de archivos corruptos SMS-Center"
echo " Archivos remotos: $total_remotos"
echo " Archivos locales: $total_locales"
echo " Archivos faltantes: $total_faltantes"
echo "Archivos locales actualizados:" $cantidad_archivos

exec >> "$procesamiento" 2>&1[etecsa@emmcub05 carpeta_pruebas]$
