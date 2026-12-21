# Azure Kubernetes Service (AKS)

## Qué es
Kubernetes administrado por Azure. Las aplicaciones corren en **pods**, y los pods corren en **nodos** (máquinas virtuales).

## Conceptos
- **Node pool:** grupo de nodos iguales. Cada nodo está en una subred de una VNet.
- **VNet propia o automática:** al crear el AKS se puede indicar una subred existente. Si no se indica, Azure crea una VNet en el grupo de recursos de los nodos (normalmente `MC_...`).
- **Grupo de recursos de los nodos:** lo administra AKS. Conviene no modificar a mano lo que contiene; además puede estar bloqueado (`restrictionLevel: ReadOnly`).
- **Plugin de red:** define de dónde sale la IP de los pods. Con `azure` (sin modo `overlay`) la IP es de la VNet. Con `overlay` o `kubenet` es de un rango interno, y el tráfico hacia la VNet sale con la IP del nodo. En ambos casos los pods pueden usar un [service endpoint](virtual-network.md) activado en su subred.
- **DNS de los pods:** CoreDNS resuelve los nombres internos y reenvía el resto al DNS de la VNet. Por eso importa qué DNS usa la VNet.
- **Workload Identity:** permite a un pod autenticarse en Azure sin guardar claves. Requiere OIDC activo.

## Cómo se usa en este repo
Es el origen de las conexiones hacia las [queues](queue-storage.md). Variable: `<LETRA>_AKS_<NNN>`, por ejemplo `A_AKS_001`.

## Documentación oficial
- <https://learn.microsoft.com/azure/aks/concepts-network>
- <https://learn.microsoft.com/azure/aks/workload-identity-overview>
- <https://learn.microsoft.com/cli/azure/aks>
