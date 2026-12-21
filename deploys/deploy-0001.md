# deploy-0001: Revisar la red entre AKS y Azure Queue

> **Estado:** PENDIENTE

**Objetivo final:** que los pods del AKS usen las queues del storage account por la red privada (VNet), sin pasar por internet.

**Qué hace este deploy:** solo consulta cómo está configurado todo hoy. **No crea, modifica ni borra nada en Azure.** Con el resultado se preparará el siguiente deploy.

## Antes de empezar

Necesitas:

- El archivo `variables.sh` que te entregaron. No cambies su nombre ni su contenido.
- Un usuario de Azure con permiso de lectura (rol *Reader*) sobre los recursos.

Cómo ejecutar:

- Haz los pasos en orden, del PASO 1 al PASO 8.
- En cada paso copia **el bloque completo**, pégalo en Cloud Shell y presiona **Enter**.
- Espera a ver la línea `FIN PASO` o la palabra `ERROR` antes de continuar.
- No tienes que copiar ningún resultado: todo se guarda solo en un archivo que enviarás **una única vez**, en el PASO 8.

**Si aparece la palabra `ERROR`:** no intentes corregirlo por tu cuenta.

- En el PASO 1: repítelo una vez. Si vuelve a fallar, detente y escribe en los comentarios de la tarea: `deploy-0001: ERROR en el PASO 1`.
- En el PASO 2: detente y ve directo al PASO 8.
- Del PASO 3 al PASO 7: continúa con el paso siguiente.

**Si Cloud Shell se cierra o se desconecta:** vuelve a abrirlo y repite el paso en el que estabas. Si indica que `variables.sh` no existe, empieza otra vez desde el PASO 1.

---

## **PASO 1: Subir el archivo de variables**

- **Componente:** [Azure Cloud Shell](../services/cloud-shell.md)
- **Modifica Azure:** no

`variables.sh` contiene los nombres de los recursos que se van a consultar. Todos los pasos lo leen, por eso va primero.

**Subpasos**

**A. Abrir el portal.** Entra a <https://portal.azure.com> e inicia sesión.

**B. Abrir Cloud Shell.** Haz clic en el icono de Cloud Shell `>_`, arriba a la derecha. Si pregunta el tipo de consola, elige **Bash**. Si se abrió en PowerShell, haz clic en **Switch to Bash** (*Cambiar a Bash*).

**C. Borrar el archivo anterior.** Copia y pega este bloque. `rm -f` borra de Cloud Shell cualquier `variables.sh` anterior, para no usar uno viejo por error; si no hay ninguno, no pasa nada.

```bash
rm -f ~/variables.sh && echo "[1.C] OK - listo para subir variables.sh"
```

**D. Subir el archivo.** En la barra de Cloud Shell haz clic en **Manage files** (*Administrar archivos*) > **Upload** (*Cargar*), elige tu archivo `variables.sh` y espera el aviso de que terminó.

**E. Comprobar que llegó.** Copia y pega este bloque. `ls -l` busca el archivo en tu carpeta personal (`~`) y confirma que llegó.

```bash
ls -l ~/variables.sh && echo "[1.E] OK - FIN PASO 1" || echo "[1.E] ERROR - variables.sh no existe, repite el subpaso D"
```

**Resultado esperado:** `[1.E] OK - FIN PASO 1`.

---

## **PASO 2: Comprobar las variables y el acceso**

- **Componente:** [Azure Cloud Shell](../services/cloud-shell.md)
- **Modifica Azure:** no

Comprueba que el archivo está completo y que tu usuario puede ver las suscripciones. También inicia el reporte `deploy-0001.txt`; si repites este paso, el reporte empieza de cero y debes repetir los siguientes.

**Subpasos**

**A. Preparar y cargar el archivo.** `sed` quita los caracteres invisibles que Windows agrega al final de cada línea. `source` lee el archivo y deja disponibles las variables.

**B. Mostrar las variables.** `env` lista las variables y `grep` deja solo las de este deploy. Si alguna está vacía o conserva los símbolos `< >` de la plantilla, marca `ERROR`.

**C. Comprobar las suscripciones.** `az account show` muestra el nombre y el estado de cada suscripción. Falla si tu usuario no tiene acceso.

```bash
(
echo "===== PASO 2: VARIABLES Y ACCESO ===== $(date -u '+%Y-%m-%d %H:%M UTC')"

echo "[2.A] Cargar variables.sh"
sed -i 's/\r$//' ~/variables.sh && source ~/variables.sh && echo "[2.A] OK" || { echo "[2.A] ERROR"; exit 1; }

echo "[2.B] Variables cargadas"
env | grep -E '^[A-Z]_(SUBSCRIPTION_ID|RESOURCE_GROUP|[A-Z0-9_]+_[0-9]{3})=' | sort
FALTAN=0
for VARIABLE in A_SUBSCRIPTION_ID A_RESOURCE_GROUP A_AKS_001 A_STORAGE_001; do
  VALOR=$(printenv "$VARIABLE")
  case "$VALOR" in
    ""|*"<"*|*">"*) echo "Falta el valor de $VARIABLE"; FALTAN=1 ;;
  esac
done
[ "$FALTAN" -eq 0 ] && echo "[2.B] OK" || { echo "[2.B] ERROR"; exit 1; }

echo "[2.C] Acceso a las suscripciones"
for SUSCRIPCION in $(env | sed -n 's/^[A-Z]_SUBSCRIPTION_ID=//p' | sort -u); do
  az account show --subscription "$SUSCRIPCION" --query "{nombre:name, id:id, estado:state}" --output yaml \
    && echo "[2.C] OK" || echo "[2.C] ERROR en la suscripcion $SUSCRIPCION"
done
echo "===== FIN PASO 2 ====="
) 2>&1 | tee ~/deploy-0001.txt
```

**Resultado esperado:** `[2.A] OK`, `[2.B] OK`, un `[2.C] OK` por cada suscripción y `FIN PASO 2`.

---

## **PASO 3: Consultar la red del AKS**

- **Componente:** [Azure Kubernetes Service (AKS)](../services/aks.md)
- **Modifica Azure:** no

Muestra cómo se conectan a la red los nodos y los pods, y en qué subred están.

**Subpasos**

**A. Configuración general.** `az aks show` lee el clúster. `--subscription`, `--resource-group` y `--name` indican cuál. `--query` elige solo los datos útiles: estado, tipo de red, rangos de IP e identidad. `--output yaml` los muestra uno por línea.

**B. Subred de cada grupo de nodos.** Es el mismo comando, pero muestra los *node pools*. Si `subred` sale `null`, Azure creó la red del clúster automáticamente; no es un error.

```bash
(
source ~/variables.sh || exit 1
echo "===== PASO 3: RED DEL AKS ====="

echo "[3.A] Configuracion general"
az aks show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_AKS_001" \
  --query "{nombre:name, ubicacion:location, estado:provisioningState, encendido:powerState.code, version:kubernetesVersion, grupoNodos:nodeResourceGroup, bloqueoGrupoNodos:nodeResourceGroupProfile.restrictionLevel, pluginRed:networkProfile.networkPlugin, modoPlugin:networkProfile.networkPluginMode, politicaRed:networkProfile.networkPolicy, rangoPods:networkProfile.podCidr, rangoServicios:networkProfile.serviceCidr, salida:networkProfile.outboundType, apiPrivada:apiServerAccessProfile.enablePrivateCluster, oidc:oidcIssuerProfile.enabled, workloadIdentity:securityProfile.workloadIdentity.enabled}" \
  --output yaml \
  && echo "[3.A] OK" || echo "[3.A] ERROR"

echo "[3.B] Subred de cada grupo de nodos"
az aks show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_AKS_001" \
  --query "agentPoolProfiles[].{pool:name, modo:mode, nodos:count, subred:vnetSubnetId || vnetSubnetID, subredPods:podSubnetId || podSubnetID}" \
  --output yaml \
  && echo "[3.B] OK" || echo "[3.B] ERROR"
echo "===== FIN PASO 3 ====="
) 2>&1 | tee -a ~/deploy-0001.txt
```

**Resultado esperado:** `[3.A] OK`, `[3.B] OK` y `FIN PASO 3`.

---

## **PASO 4: Consultar la VNet del AKS**

- **Componente:** [Azure Virtual Network (VNet)](../services/virtual-network.md)
- **Modifica Azure:** no

Muestra los rangos de IP ocupados, para saber dónde cabe la conexión privada, y qué servidor DNS usan los nodos.

**Subpasos**

**A. Encontrar la VNet.** Lee del AKS la subred del primer grupo de nodos; todos los grupos comparten la misma VNet. De ese identificador se obtiene la VNet. Si no hay subred, `az network vnet list` busca la VNet que Azure creó en el grupo de recursos de los nodos.

**B. Rangos y DNS.** `az network vnet show` lee la VNet; `--ids` la identifica por completo, con su suscripción y su grupo. Si `servidoresDns` sale vacío o `null`, usa el DNS de Azure.

**C. Subredes.** Muestra el rango de cada subred y las reglas que tiene asociadas (NSG y tabla de rutas).

**D. Conexiones con otras VNets.** Muestra los *peerings*. Si sale `[]`, no hay ninguno; no es un error.

```bash
(
source ~/variables.sh || exit 1
echo "===== PASO 4: VNET DEL AKS ====="

echo "[4.A] Encontrar la VNet"
SUBRED_ID=$(az aks show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_AKS_001" \
  --query "agentPoolProfiles[0].vnetSubnetId || agentPoolProfiles[0].vnetSubnetID" \
  --output tsv) || { echo "[4.A] ERROR al leer el AKS"; exit 1; }

case "$SUBRED_ID" in
  /subscriptions/*)
    echo "Origen: VNet propia"
    VNET_ID="${SUBRED_ID%/subnets/*}"
    ;;
  *)
    echo "Origen: VNet creada automaticamente por AKS"
    GRUPO_NODOS=$(az aks show \
      --subscription "$A_SUBSCRIPTION_ID" \
      --resource-group "$A_RESOURCE_GROUP" \
      --name "$A_AKS_001" \
      --query nodeResourceGroup \
      --output tsv)
    VNET_ID=$(az network vnet list \
      --subscription "$A_SUBSCRIPTION_ID" \
      --resource-group "$GRUPO_NODOS" \
      --query "[0].id" \
      --output tsv)
    ;;
esac
echo "VNet: $VNET_ID"
[ -n "$VNET_ID" ] && echo "[4.A] OK" || { echo "[4.A] ERROR - no se encontro la VNet"; exit 1; }

echo "[4.B] Rangos y DNS"
az network vnet show --ids "$VNET_ID" \
  --query "{nombre:name, grupo:resourceGroup, ubicacion:location, rangos:addressSpace.addressPrefixes, servidoresDns:dhcpOptions.dnsServers}" \
  --output yaml \
  && echo "[4.B] OK" || echo "[4.B] ERROR"

echo "[4.C] Subredes"
az network vnet show --ids "$VNET_ID" \
  --query "subnets[].{nombre:name, rango:addressPrefix, rangos:addressPrefixes, nsg:networkSecurityGroup.id, tablaRutas:routeTable.id, politicasPrivateEndpoint:privateEndpointNetworkPolicies, privateEndpoints:privateEndpoints[].id, serviceEndpoints:serviceEndpoints[].service, delegaciones:delegations[].serviceName}" \
  --output yaml \
  && echo "[4.C] OK" || echo "[4.C] ERROR"

echo "[4.D] Conexiones con otras VNets"
az network vnet show --ids "$VNET_ID" \
  --query "virtualNetworkPeerings[].{nombre:name, estado:peeringState, vnetRemota:remoteVirtualNetwork.id, rangosRemotos:remoteAddressSpace.addressPrefixes}" \
  --output yaml \
  && echo "[4.D] OK" || echo "[4.D] ERROR"
echo "===== FIN PASO 4 ====="
) 2>&1 | tee -a ~/deploy-0001.txt
```

**Resultado esperado:** `[4.A] OK`, `[4.B] OK`, `[4.C] OK`, `[4.D] OK` y `FIN PASO 4`.

---

## **PASO 5: Consultar el storage account y sus queues**

- **Componente:** [Azure Queue Storage](../services/queue-storage.md)
- **Modifica Azure:** no

Muestra desde dónde acepta conexiones el storage account y qué queues tiene. No lee los mensajes ni muestra claves.

**Subpasos**

**A. Configuración de acceso.** `az storage account show` lee la cuenta. Muestra si acepta tráfico público, qué redes permite y si admite el uso de claves.

**B. Lista de queues.** Primero obtiene el identificador de la cuenta. Luego `az rest --method get` pide a la API de administración de Azure los nombres de las queues. Se hace así porque funciona con el rol *Reader* y aunque la cuenta tenga cerrado el acceso público.

```bash
(
source ~/variables.sh || exit 1
echo "===== PASO 5: STORAGE Y QUEUES ====="

echo "[5.A] Configuracion de acceso"
az storage account show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_STORAGE_001" \
  --query "{nombre:name, ubicacion:location, tipo:kind, sku:sku.name, accesoPublico:publicNetworkAccess, accionPorDefecto:networkRuleSet.defaultAction, excepciones:networkRuleSet.bypass, ipsPermitidas:networkRuleSet.ipRules[].ipAddressOrRange, subredesPermitidas:networkRuleSet.virtualNetworkRules[].virtualNetworkResourceId, permiteClaves:allowSharedKeyAccess, tlsMinimo:minimumTlsVersion, direccionQueue:primaryEndpoints.queue}" \
  --output yaml \
  && echo "[5.A] OK" || echo "[5.A] ERROR"

echo "[5.B] Lista de queues"
STORAGE_ID=$(az storage account show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_STORAGE_001" \
  --query id \
  --output tsv) || { echo "[5.B] ERROR al leer el storage account"; exit 1; }
az rest \
  --method get \
  --url "${STORAGE_ID}/queueServices/default/queues?api-version=2023-01-01" \
  --query "value[].name" \
  --output yaml \
  && echo "[5.B] OK" || echo "[5.B] ERROR"
echo "===== FIN PASO 5 ====="
) 2>&1 | tee -a ~/deploy-0001.txt
```

**Resultado esperado:** `[5.A] OK`, `[5.B] OK` y `FIN PASO 5`.

---

## **PASO 6: Buscar conexiones privadas existentes**

- **Componente:** [Azure Private Endpoint](../services/private-endpoint.md)
- **Modifica Azure:** no

Un *private endpoint* es la conexión que da al storage account una IP dentro de la VNet. Se comprueba si ya hay alguno, para no duplicarlo.

**Subpasos**

**A. Buscar en cada suscripción.** `az network private-endpoint list` lista los private endpoints. El filtro de `--query` deja solo los que apuntan a este storage account. En `servicio`, `queue` significa que sirve para las queues; `blob` o `file` son para otros usos. Si sale `[]`, no hay ninguno; no es un error.

```bash
(
source ~/variables.sh || exit 1
echo "===== PASO 6: PRIVATE ENDPOINTS ====="

echo "[6.A] Private endpoints del storage account"
for SUSCRIPCION in $(env | sed -n 's/^[A-Z]_SUBSCRIPTION_ID=//p' | sort -u); do
  echo "Suscripcion: $SUSCRIPCION"
  az network private-endpoint list \
    --subscription "$SUSCRIPCION" \
    --query "[?contains(to_string([privateLinkServiceConnections, manualPrivateLinkServiceConnections]), '/storageAccounts/$A_STORAGE_001')].{nombre:name, grupo:resourceGroup, subred:subnet.id, servicio:privateLinkServiceConnections[].groupIds[], estado:privateLinkServiceConnections[].privateLinkServiceConnectionState.status, servicioManual:manualPrivateLinkServiceConnections[].groupIds[], estadoManual:manualPrivateLinkServiceConnections[].privateLinkServiceConnectionState.status}" \
    --output yaml \
    && echo "[6.A] OK" || echo "[6.A] ERROR en la suscripcion $SUSCRIPCION"
done
echo "===== FIN PASO 6 ====="
) 2>&1 | tee -a ~/deploy-0001.txt
```

**Resultado esperado:** un `[6.A] OK` por cada suscripción y `FIN PASO 6`.

---

## **PASO 7: Buscar la zona DNS privada**

- **Componente:** [Azure Private DNS](../services/private-dns.md)
- **Modifica Azure:** no

La zona `privatelink.queue.core.windows.net` hace que el nombre del storage account apunte a su IP privada. Se comprueba si ya existe y a qué VNets está vinculada.

**Subpasos**

**A. Buscar la zona en cada suscripción.** `az network private-dns zone list` lista las zonas y el filtro deja solo la de queues. Si dice `Zonas encontradas: ninguna`, todavía no existe; no es un error.

**B. VNets vinculadas.** Solo si hay zona. `az network private-dns link vnet list` muestra qué VNets pueden usarla.

**C. Registros.** Solo si hay zona. `az network private-dns record-set a list` muestra qué nombres tiene y a qué IP apuntan.

```bash
(
source ~/variables.sh || exit 1
echo "===== PASO 7: ZONA DNS PRIVADA ====="
ZONA="privatelink.queue.core.windows.net"

for SUSCRIPCION in $(env | sed -n 's/^[A-Z]_SUBSCRIPTION_ID=//p' | sort -u); do
  echo "[7.A] Buscar la zona en la suscripcion $SUSCRIPCION"
  GRUPOS=$(az network private-dns zone list \
    --subscription "$SUSCRIPCION" \
    --query "[?name=='$ZONA'].resourceGroup" \
    --output tsv) || { echo "[7.A] ERROR en la suscripcion $SUSCRIPCION"; continue; }
  echo "Zonas encontradas: ${GRUPOS:-ninguna}"
  echo "[7.A] OK"

  for GRUPO in $GRUPOS; do
    echo "[7.B] VNets vinculadas a la zona del grupo $GRUPO"
    az network private-dns link vnet list \
      --subscription "$SUSCRIPCION" \
      --resource-group "$GRUPO" \
      --zone-name "$ZONA" \
      --query "[].{nombre:name, vnet:virtualNetwork.id, estado:virtualNetworkLinkState}" \
      --output yaml \
      && echo "[7.B] OK" || echo "[7.B] ERROR"

    echo "[7.C] Registros de la zona del grupo $GRUPO"
    az network private-dns record-set a list \
      --subscription "$SUSCRIPCION" \
      --resource-group "$GRUPO" \
      --zone-name "$ZONA" \
      --query "[].{nombre:name, ips:aRecords[].ipv4Address}" \
      --output yaml \
      && echo "[7.C] OK" || echo "[7.C] ERROR"
  done
done
echo "===== FIN PASO 7 ====="
) 2>&1 | tee -a ~/deploy-0001.txt
```

**Resultado esperado:** un `[7.A] OK` por cada suscripción y `FIN PASO 7`. Las líneas `[7.B]` y `[7.C]` solo aparecen si la zona existe.

---

## **PASO 8: Enviar el reporte**

- **Componente:** [Azure Cloud Shell](../services/cloud-shell.md)
- **Modifica Azure:** no

Es el único envío de todo el deploy.

**Subpasos**

**A. Revisar el reporte.** Copia y pega este bloque. Comprueba con `grep` que el reporte tiene del PASO 2 al PASO 7 y cuenta las líneas con error.

```bash
(
echo "===== PASO 8: REVISION DEL REPORTE ====="
for PASO in 2 3 4 5 6 7; do
  grep -q "FIN PASO $PASO " ~/deploy-0001.txt && echo "PASO $PASO: completo" || echo "PASO $PASO: INCOMPLETO"
done
echo "Lineas con error: $(grep -c '^\[[0-9]*\.[A-Z]\] ERROR' ~/deploy-0001.txt)"
echo "[8.A] OK - ya puedes descargar deploy-0001.txt"
) 2>&1 | tee -a ~/deploy-0001.txt
```

**B. Descargar el archivo.** En la barra de Cloud Shell haz clic en **Manage files** (*Administrar archivos*) > **Download** (*Descargar*). Escribe exactamente `deploy-0001.txt` y confirma. Si el navegador muestra un enlace, haz clic en él.

**C. Enviarlo.** Adjunta `deploy-0001.txt` en los comentarios de la tarea, **aunque haya pasos incompletos o errores**. No lo edites. No hacen falta capturas.

**Resultado esperado:** `PASO 2` a `PASO 7` dicen `completo`, `Lineas con error: 0`, y el archivo queda adjunto en los comentarios.

## Cómo revertir

No hace falta: este deploy no cambia nada en Azure.
