# Azure Queue Storage

## Qué es
Un servicio de colas de mensajes: una aplicación deja mensajes y otra los procesa después. Las queues viven dentro de un **storage account**.

## Conceptos
- **Dirección:** `https://<cuenta>.queue.core.windows.net`. No cambia al usar un service endpoint.
- **Un storage account, varios servicios:** `blob`, `file`, `queue` y `table`. Las reglas de red se aplican a toda la cuenta, no solo a las queues.
- **Acceso público (`publicNetworkAccess`):** debe estar activo para usar un [service endpoint](virtual-network.md). Con `Disabled` solo se puede entrar por [private endpoint](private-endpoint.md).
- **Redes permitidas:** lista de subredes e IP que pueden entrar. Una subred solo se puede agregar si tiene activo `Microsoft.Storage`.
- **Acción por defecto:** `Allow` acepta cualquier red; `Deny`, solo las permitidas. Con `Allow`, la lista de redes permitidas no restringe a nadie.
- **Red y permisos son cosas distintas:** llegar por la red no da acceso a los mensajes. La aplicación también debe autenticarse, con una identidad con rol (por ejemplo *Storage Queue Data Contributor*) o con una clave.

## Cómo se usa en este repo
Es el destino al que se conectan los pods. Variable: `<LETRA>_STORAGE_<NNN>`, por ejemplo `A_STORAGE_001`.

## Documentación oficial
- <https://learn.microsoft.com/azure/storage/queues/storage-queues-introduction>
- <https://learn.microsoft.com/azure/storage/common/storage-network-security>
- <https://learn.microsoft.com/cli/azure/storage/account>
