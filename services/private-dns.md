# Azure Private DNS

## Qué es
Un servicio que traduce nombres a IP, visible solo desde las VNets que elijas.

## Conceptos
- **Zona:** para las queues se llama `privatelink.queue.core.windows.net`. El nombre es fijo.
- **Vínculo con la VNet:** sin él, los recursos de esa VNet no ven la zona y siguen recibiendo la IP pública.
- **Registro A:** relaciona el nombre del storage account con la IP de su [private endpoint](private-endpoint.md).
- **Una sola zona por VNet:** una VNet no puede vincularse a dos zonas con el mismo nombre. Por eso se comprueba si ya existe antes de crear otra.
- **DNS propio:** si la VNet usa sus propios servidores DNS, estos deben reenviar las consultas a Azure para ver la zona.

## Cómo se usa en este repo
Hace que los pods del [AKS](aks.md) lleguen a la IP privada de las queues sin cambiar la dirección que usa la aplicación.

## Documentación oficial
- <https://learn.microsoft.com/azure/dns/private-dns-overview>
- <https://learn.microsoft.com/azure/private-link/private-endpoint-dns>
- <https://learn.microsoft.com/cli/azure/network/private-dns>
