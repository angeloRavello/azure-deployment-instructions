# Azure Private Endpoint

## Qué es
Una tarjeta de red con una IP privada de tu VNet, conectada a un servicio de Azure. Permite usar ese servicio sin pasar por internet.

## Conceptos
- **Servicio (`groupId`):** qué parte del recurso se conecta. Para las queues es `queue`.
- **Subred:** el private endpoint ocupa una IP de una subred.
- **Estado:** debe ser `Approved` para funcionar. `Pending` significa que alguien debe aprobarlo.
- **DNS:** la aplicación sigue usando el nombre normal del servicio. Hace falta una [zona DNS privada](private-dns.md) para que ese nombre apunte a la IP privada.
- **Diferencia con un service endpoint:** este último mantiene la IP pública del servicio y solo autoriza una subred. El private endpoint usa una IP privada.

## Cómo se usa en este repo
Por ahora no se usa. Los pods llegan a las [queues](queue-storage.md) con un [service endpoint](virtual-network.md). Sería la alternativa si hubiera que cerrar por completo el acceso público del storage account.

## Documentación oficial
- <https://learn.microsoft.com/azure/private-link/private-endpoint-overview>
- <https://learn.microsoft.com/azure/storage/common/storage-private-endpoints>
- <https://learn.microsoft.com/cli/azure/network/private-endpoint>
