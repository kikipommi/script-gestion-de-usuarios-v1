#!/bin/bash

mostrar_ayuda() {
echo "Descripcion:"
echo "Este script es una herramienta interactiva para gestionar usuarios."
echo "Permite crear usuarios, agregarlos a grupos, cambiar contraseñas y eliminar usuarios de forma sencilla mediante un menú."
echo "Uso:"
echo "Debe ejecutarse como root (con sudo)."
echo "El script verifica automáticamente si se ejecuto con permisos de root."
echo ""
echo "--help | -h     Muestra este menu de ayuda"
echo ""
echo "Opciones del menú:"
echo "1. Crear usuario"
echo "		Pregunta nombre y shell (por defecto /bin/bash)."
echo "		Opción de crear usuario de sistema (-r, sin /home) o normal (-m)."
echo "		Pregunta si se desea agregar una cuota y establece limite soft y hard"
echo ""
echo "2. Agregar usuario a grupo"
echo "		Agrega el usuario a un grupo secundario."
echo ""
echo "3. Cambiar contraseña"
echo "		Cambia la contraseña del usuario especificado con base en las reglas:"
echo "		La contraseña debe tener al menos 8 caracteres de longitud"
echo "		La contraseña debe contener al menos una mayuscula"
echo "		La contraseña debe contener al menos un numero"
echo ""
echo "4. Borrar usuario"
echo "		Opción de borrar también el directorio /home."
echo ""
echo "5. Configurar periodo de gracia"
echo "		Opcion para cambiar el tiempo del periodo de gracia en formato 'ndays, nhours, nminutes'"
echo "6. Salir"
echo "Cierra el script."
}

# --help
if [[ "$1" == "--help" || "$1" == "-h" ]]; then
    mostrar_ayuda
    exit 0
fi

verificar_root() {
if [ "$EUID" -ne 0 ]; then
	echo "Error: Por favor, ejecuta este script como root." >&2
	exit 1
fi
}

# función para aplicar cuotas
aplicar_cuota() {
local usuario=$1
read -p "¿Deseas asignar cuota de disco a este usuario? (s/n): " asignar
    
if [[ "$asignar" == "s" || "$asignar" == "S" ]]; then
	read -p "Límite SOFT (en kb): " soft
	read -p "Límite HARD (en kb): " hard
        
	setquota -u "$usuario" "$soft" "$hard" 0 0 /
        
	if [ $? -eq 0 ]; then
		echo "Cuota asignada: Soft=$soft kb, Hard=$hard kb en /"
	else
	echo "Error: No se pudo asignar la cuota. Asegúrate de que 'quota' esté instalado." >&2
	fi
fi
}

# cambiar periodo de gracia
configurar_gracia() {
read -p "Introduce el tiempo (ej: 7days, 2hours, 10minutes): " tiempo
    
setquota -t "$tiempo" "$tiempo" /
    
if [ $? -eq 0 ]; then
	echo "Período de gracia actualizado a $tiempo para la partición raíz."
else
	echo "Error al configurar el período de gracia." >&2
fi
}

crear_usuario() {
read -p "Introduce el nombre del nuevo usuario: " nombre_usuario
read -p "Introduce la shell de preferencia (ej. /bin/bash, /bin/sh): " shell_usuario
    
# /bin/bash por defecto
if [ -z "$shell_usuario" ]; then
	shell_usuario="/bin/bash"
fi

read -p "¿Es un usuario de sistema (sin directorio /home)? (s/n): " es_sistema
if [[ "$es_sistema" == "s" || "$es_sistema" == "S" ]]; then
	useradd -r -s "$shell_usuario" "$nombre_usuario"
	if [ $? -ne 0 ]; then
		echo "Error: No se pudo crear el usuario de sistema '$nombre_usuario'." >&2
		return 1
	fi
	echo "Usuario de sistema '$nombre_usuario' creado con éxito."
else
	useradd -m -s "$shell_usuario" "$nombre_usuario"
	if [ $? -ne 0 ]; then
		echo "Error: No se pudo crear el usuario '$nombre_usuario'." >&2
		return 1
	fi
		echo "Usuario '$nombre_usuario' creado con éxito con el shell $shell_usuario."
fi
aplicar_cuota "$nombre_usuario"
}

agregar_grupo() {
read -p "Introduce el nombre del usuario: " nombre_usuario
read -p "Introduce el nombre del grupo secundario: " nombre_grupo
usermod -aG "$nombre_grupo" "$nombre_usuario"
    
if [ $? -eq 0 ]; then
	echo "Usuario '$nombre_usuario' agregado al grupo '$nombre_grupo' correctamente."
else
	echo "Error: No se pudo agregar al grupo. Verifica que el usuario y el grupo existan." >&2
fi
}

cambiar_password() {
read -p "Introduce el nombre del usuario: " nombre_usuario
while true; do
	read -sp "Introduce la nueva contraseña: " pass
	if [[ ${#pass} -lt 8 ]]; then
		echo "Error: La contraseña debe tener al menos 8 caracteres." >&2
	elif [[ ! "$pass" =~ [A-Z] ]]; then
		echo "Error: Debe incluir al menos una mayúscula." >&2
	elif [[ ! "$pass" =~ [0-9] ]]; then
		echo "Error: Debe incluir al menos un número." >&2
	else
		echo "$nombre_usuario:$pass" | chpasswd
		echo "Contraseña actualizada y validada con éxito."
		break
	fi
done
}

borrar_usuario() {
read -p "Introduce el nombre del usuario a borrar: " nombre_usuario
read -p "¿Deseas borrar también su directorio personal (/home/$nombre_usuario)? (s/n): " borrar_home
    
if [[ "$borrar_home" == "s" || "$borrar_home" == "S" ]]; then
	userdel -r "$nombre_usuario"
else
	userdel "$nombre_usuario"
fi
    
if [ $? -eq 0 ]; then
	echo "Usuario '$nombre_usuario' eliminado con éxito."
else
	echo "Error al borrar el usuario." >&2
fi
}

mostrar_menu() {
while true; do
	echo "1. Crear usuario"
	echo "2. Agregar usuario a grupo"
	echo "3. Cambiar contraseña"
	echo "4. Borrar usuario"
	echo "5. Configurar periodo de gracia"
	echo "6. Salir"
	read -p "Opción [1-6]: " opcion

	case $opcion in
		1) crear_usuario ;;
		2) agregar_grupo ;;
		3) cambiar_password ;;
		4) borrar_usuario ;;
		5) configurar_gracia ;;
		6) echo "Saliendo..."; exit 0 ;;
		*) echo "Opción no válida." >&2 ;;
	esac
done
}

verificar_root
mostrar_menu
