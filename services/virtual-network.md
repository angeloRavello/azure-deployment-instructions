# Azure Virtual Network (VNet)

## Qué es
Una red privada dentro de Azure. Los recursos conectados a ella se comunican con IP privadas, sin salir a internet.

## Conceptos
- **Rango (CIDR):** las IP disponibles. Por ejemplo, `10.0.1.0/24` son 256 direcciones; Azure reserva 5 en cada subred.
- **Subred:** una parte del rango de la VNet. Dos subredes no pueden compartir IP.
- **NSG (Network Security Group):** reglas que permiten o bloquean tráfico.
- **Tabla de rutas:** cambia el camino del tráfico, por ejemplo para pasarlo por un firewall.
- **Service endpoint:** se activa por subred y por servicio, por ejemplo `Microsoft.Storage`. El tráfico hacia ese servicio va por la red interna de Azure y el servicio reconoce la subred de origen. El servicio conserva su dirección y su IP pública, así que no hace falta cambiar el DNS ni la aplicación.
- **Efectos de activarlo:** las conexiones abiertas con ese servicio pueden cortarse unos segundos. Además, la subred deja de llegar con su IP pública: si algún storage account permitía al AKS por esa IP, hay que permitir la subred en su lugar.
- **Alcance de `Microsoft.Storage`:** cubre los storage accounts de la misma región y de su región emparejada. Para otras regiones existe `Microsoft.Storage.Global`.
- **Peering:** conecta dos VNets. Sus rangos no pueden solaparse.
- **Servidores DNS:** por defecto se usa el de Azure (`168.63.129.16`). Con uno propio, ese servidor debe saber resolver las [zonas privadas](private-dns.md).

## Cómo se usa en este repo
Es el camino privado entre el [AKS](aks.md) y las [queues](queue-storage.md), con el service endpoint `Microsoft.Storage` activo en las subredes del AKS.

## Documentación oficial
- <https://learn.microsoft.com/azure/virtual-network/virtual-networks-overview>
- <https://learn.microsoft.com/azure/virtual-network/virtual-network-service-endpoints-overview>
- <https://learn.microsoft.com/cli/azure/network/vnet/subnet>
