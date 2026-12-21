# Azure Cloud Shell

## Qué es
Una terminal dentro del portal de Azure, ya autenticada con tu usuario y con Azure CLI (`az`) instalado. No hay que instalar nada en tu equipo.

## Conceptos
- **Bash / PowerShell:** los dos tipos de consola. Aquí siempre se usa Bash.
- **Carpeta personal (`~`):** donde los bloques guardan datos entre un paso y otro. Si la sesión es efímera (sin almacenamiento), se borra al cerrarse.
- **Inactividad:** la sesión se cierra tras unos 20 minutos sin uso.

## Cómo se usa en este repo
- Solo se copia, se pega y se presiona Enter. No se suben, descargan ni editan archivos.
- Al pegar el bloque de variables se crea `~/variables.sh`. Cada paso lo vuelve a leer, por lo que una desconexión no obliga a empezar de cero si sigue ahí.
- La salida se guarda en `~/deploy-NNNN.txt` con `tee`, que muestra el texto en pantalla y a la vez lo escribe en el archivo. El último paso lo imprime entero para copiarlo y pegarlo en los comentarios.
- `2>&1` hace que los mensajes de error también queden en el reporte.

## Documentación oficial
- <https://learn.microsoft.com/azure/cloud-shell/overview>
