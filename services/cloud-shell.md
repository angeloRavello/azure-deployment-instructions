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
- El resultado de cada instrucción se copia de la pantalla y se pega en los comentarios con su código, por ejemplo `3.A`.

## Documentación oficial
- <https://learn.microsoft.com/azure/cloud-shell/overview>
