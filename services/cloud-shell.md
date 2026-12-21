# Azure Cloud Shell

## Qué es
Una terminal dentro del portal de Azure, ya autenticada con tu usuario y con Azure CLI (`az`) instalado. No hay que instalar nada en tu equipo.

## Conceptos
- **Bash / PowerShell:** los dos tipos de consola. Aquí siempre se usa Bash.
- **Sesión:** lo que pasa desde que se abre la ventana hasta que se cierra. Las variables solo existen dentro de ella.
- **Inactividad:** la sesión se cierra tras unos 20 minutos sin uso, y las variables se pierden.

## Cómo se usa en este repo
- Solo se copia, se pega y se presiona Enter. No se crea, sube, descarga ni edita ningún archivo.
- Todo el deploy se hace en la misma sesión. Las variables se cargan una vez, en el PASO 1.
- `REPORTE_NNNN+=$({ ... } 2>&1 | tee /dev/stderr)` ejecuta el paso, muestra su salida en pantalla y la agrega a una variable. `2>&1` incluye también los mensajes de error.
- El último paso imprime esa variable para copiarla y pegarla en los comentarios.

## Documentación oficial
- <https://learn.microsoft.com/azure/cloud-shell/overview>
