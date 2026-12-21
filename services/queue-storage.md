# Azure Queue Storage

## Qué es
Un servicio de colas de mensajes: una aplicación deja mensajes y otra los procesa después. Las queues viven dentro de un **storage account**.

## Conceptos
- **Dirección:** `https://<cuenta>.queue.core.windows.net`. No cambia al usar la red privada; lo que cambia es la IP a la que apunta.
- **Un storage account, varios servicios:** `blob`, `file`, `queue` y `table` tienen direcciones distintas, y cada uno necesita su propio [private endpoint](private-endpoint.md).
- **Acceso público (`publicNetworkAccess`):** crear un private endpoint no cierra el acceso público; se cierra aparte. Hacerlo afecta a toda la cuenta, no solo a las queues.
- **Acción por defecto:** `Allow` acepta cualquier red; `Deny`, solo las permitidas.
- **Red y permisos son cosas distintas:** llegar por la red privada no da acceso a los mensajes. La aplicación también debe autenticarse, con una identidad con rol (por ejemplo *Storage Queue Data Contributor*) o con una clave.

## Cómo se usa en este repo
Es el destino al que se conectan los pods. Variable: `<LETRA>_STORAGE_<NNN>`, por ejemplo `A_STORAGE_001`.

## Documentación oficial
- <https://learn.microsoft.com/azure/storage/queues/storage-queues-introduction>
- <https://learn.microsoft.com/azure/storage/common/storage-network-security>
- <https://learn.microsoft.com/cli/azure/storage/account>
