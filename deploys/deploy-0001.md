# deploy-0001: Activar Microsoft.Storage en la red del AKS

> **Estado:** PENDIENTE

**Objetivo:** que los pods del AKS usen las queues del storage account a través de su red virtual (VNet).

**Qué cambia en Azure:**

- **PASO 6:** activa `Microsoft.Storage` en las subredes que usa el AKS.
- **PASO 7:** agrega esas subredes a las redes permitidas del storage account.

Los demás pasos solo consultan. No se borra nada ni se cierra ningún acceso que ya exista.

**Cuándo ejecutarlo:** en el horario acordado. Durante el PASO 6 las conexiones abiertas entre el AKS y cualquier storage account pueden cortarse unos segundos.

## Antes de empezar

Necesitas:

- El **bloque de variables** que te entregaron: un texto con líneas que empiezan por `export` y una última línea `echo`. No lo cambies.
- Un usuario de Azure con estos roles: *Reader* sobre el grupo de recursos, *Network Contributor* sobre la VNet del AKS y *Storage Account Contributor* sobre el storage account. Un usuario *Contributor* u *Owner* del grupo de recursos también sirve si la VNet está en ese mismo grupo.

Cómo ejecutar:

- Haz los pasos en orden, del PASO 1 al PASO 8.
- En cada paso copia **el bloque completo**, pégalo en Cloud Shell y presiona **Enter**.
- Espera a ver la línea `FIN PASO` o la palabra `ERROR` antes de continuar.
- Para pegar en Cloud Shell usa **Ctrl+V** (en Mac, **Cmd+V**). Si el navegador pide permiso para usar el portapapeles, haz clic en **Permitir**.
- Haz todos los pasos en **la misma ventana de Cloud Shell**, sin cerrarla ni recargar la página. Se cierra sola tras unos 20 minutos sin uso.
- No copies los resultados de cada paso. La sesión los recuerda y los copiarás **una única vez**, en el PASO 8.

**Si aparece la palabra `ERROR`:** no intentes corregirlo por tu cuenta.

- En el PASO 1: repítelo una vez. Si vuelve a fallar, detente y escribe en los comentarios de la tarea: `deploy-0001: ERROR en el PASO 1`.
- En cualquier otro paso: detente, no hagas los siguientes y ve directo al PASO 8.

**Si Cloud Shell se cierra, o aparece `faltan las variables`:** la sesión se perdió. Abre Cloud Shell y empieza otra vez desde el PASO 1; repetir los pasos no duplica ningún cambio.

---

## **PASO 1: Cargar las variables**

- **Componente:** [Azure Cloud Shell](../services/cloud-shell.md)
- **Modifica Azure:** no

El bloque de variables contiene los nombres de los recursos de este deploy. Todos los pasos lo usan, por eso va primero.

**Subpasos**

**A. Abrir el portal.** Entra a <https://portal.azure.com> e inicia sesión.

**B. Abrir Cloud Shell.** Haz clic en el icono de Cloud Shell `>_`, arriba a la derecha. Si pregunta el tipo de consola, elige **Bash**. Si se abrió en PowerShell, haz clic en **Switch to Bash** (*Cambiar a Bash*).

**C. Pegar el bloque de variables.** Copia completo el bloque de variables que te entregaron, pégalo en Cloud Shell y presiona **Enter**. Cada línea `export` deja una variable disponible para los pasos siguientes, mientras no se cierre la sesión. `export` no muestra nada, por eso la última línea imprime las variables cargadas.

**Resultado esperado:** la línea `VARIABLES CARGADAS:` y debajo cada variable con su valor. Si no aparece, es un error: repite el subpaso C.

---

## **PASO 2: Comprobar las variables y el acceso**

- **Componente:** [Azure Cloud Shell](../services/cloud-shell.md)
- **Modifica Azure:** no

Comprueba que las variables están completas y que tu usuario puede ver las suscripciones.

**Subpasos**

**A. Mostrar las variables.** `env` lista las variables y `grep` deja solo las de este deploy. Si alguna está vacía o conserva los símbolos `< >` de la plantilla, marca `ERROR`.

**B. Comprobar las suscripciones.** `az account show` muestra el nombre y el estado de cada suscripción. Falla si tu usuario no tiene acceso.

```bash
REPORTE_0001+=$({
: "${A_SUBSCRIPTION_ID:?ERROR - faltan las variables, vuelve al PASO 1}"
echo "===== PASO 2: VARIABLES Y ACCESO ===== $(date -u '+%Y-%m-%d %H:%M UTC')"

echo "[2.A] Variables cargadas"
env | grep -E '^[A-Z]_(SUBSCRIPTION_ID|RESOURCE_GROUP|[A-Z0-9_]+_[0-9]{3})=' | sort
FALTAN=0
for VARIABLE in A_SUBSCRIPTION_ID A_RESOURCE_GROUP A_AKS_001 A_STORAGE_001; do
  VALOR=$(printenv "$VARIABLE")
  case "$VALOR" in
    ""|*"<"*|*">"*) echo "Falta el valor de $VARIABLE"; FALTAN=1 ;;
  esac
done
[ "$FALTAN" -eq 0 ] && echo "[2.A] OK" || { echo "[2.A] ERROR"; exit 1; }

echo "[2.B] Acceso a las suscripciones"
for SUSCRIPCION in $(env | sed -n 's/^[A-Z]_SUBSCRIPTION_ID=//p' | sort -u); do
  az account show --subscription "$SUSCRIPCION" --query "{nombre:name, id:id, estado:state}" --output yaml \
    && echo "[2.B] OK" || echo "[2.B] ERROR en la suscripcion $SUSCRIPCION"
done
echo "===== FIN PASO 2 ====="
} 2>&1 | tee /dev/stderr)$'\n'
```

**Resultado esperado:** `[2.A] OK`, un `[2.B] OK` por cada suscripción y `FIN PASO 2`.

---

## **PASO 3: Consultar la red del AKS**

- **Componente:** [Azure Kubernetes Service (AKS)](../services/aks.md)
- **Modifica Azure:** no

Muestra cómo se conectan a la red los nodos y los pods, y en qué subred están.

**Subpasos**

**A. Configuración general.** `az aks show` lee el clúster. `--subscription`, `--resource-group` y `--name` indican cuál. `--query` elige solo los datos útiles: estado, tipo de red, rangos de IP e identidad. `--output yaml` los muestra uno por línea.

**B. Subred de cada grupo de nodos.** Es el mismo comando, pero muestra los *node pools*. Si `subred` sale `null`, Azure creó la red del clúster automáticamente; no es un error.

```bash
REPORTE_0001+=$({
: "${A_SUBSCRIPTION_ID:?ERROR - faltan las variables, vuelve al PASO 1}"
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
} 2>&1 | tee /dev/stderr)$'\n'
```

**Resultado esperado:** `[3.A] OK`, `[3.B] OK` y `FIN PASO 3`.

---

## **PASO 4: Consultar la VNet del AKS**

- **Componente:** [Azure Virtual Network (VNet)](../services/virtual-network.md)
- **Modifica Azure:** no

Muestra cómo está la red **antes** del cambio: sus subredes, sus reglas y qué servicios tienen ya acceso directo.

**Subpasos**

**A. Encontrar la VNet.** Lee del AKS la subred del primer grupo de nodos; todos los grupos comparten la misma VNet. De ese identificador se obtiene la VNet. Si no hay subred, `az network vnet list` busca la VNet que Azure creó en el grupo de recursos de los nodos.

**B. Rangos y DNS.** `az network vnet show` lee la VNet; `--ids` la identifica por completo, con su suscripción y su grupo. Si `servidoresDns` sale vacío o `null`, usa el DNS de Azure.

**C. Subredes.** Muestra el rango de cada subred y las reglas que tiene asociadas (NSG y tabla de rutas). En `serviceEndpoints` salen los servicios ya activados; `null` o `[]` significa ninguno.

**D. Conexiones con otras VNets.** Muestra los *peerings*. Si dice `ninguno` o `[]`, no hay; no es un error.

```bash
REPORTE_0001+=$({
: "${A_SUBSCRIPTION_ID:?ERROR - faltan las variables, vuelve al PASO 1}"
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
  --query "subnets[].{nombre:name, rango:addressPrefix, rangos:addressPrefixes, nsg:networkSecurityGroup.id, tablaRutas:routeTable.id, politicasPrivateEndpoint:privateEndpointNetworkPolicies, privateEndpoints:privateEndpoints[].id, serviceEndpoints:serviceEndpoints[].service, politicasServiceEndpoint:serviceEndpointPolicies[].id, delegaciones:delegations[].serviceName}" \
  --output yaml \
  && echo "[4.C] OK" || echo "[4.C] ERROR"

echo "[4.D] Conexiones con otras VNets"
PEERINGS=$(az network vnet show --ids "$VNET_ID" \
  --query "virtualNetworkPeerings[].{nombre:name, estado:peeringState, vnetRemota:remoteVirtualNetwork.id, rangosRemotos:remoteAddressSpace.addressPrefixes}" \
  --output yaml) || { echo "[4.D] ERROR"; exit 1; }
echo "Peerings: ${PEERINGS:-ninguno}"
echo "[4.D] OK"
echo "===== FIN PASO 4 ====="
} 2>&1 | tee /dev/stderr)$'\n'
```

**Resultado esperado:** `[4.A] OK`, `[4.B] OK`, `[4.C] OK`, `[4.D] OK` y `FIN PASO 4`.

---

## **PASO 5: Consultar el storage account y sus queues**

- **Componente:** [Azure Queue Storage](../services/queue-storage.md)
- **Modifica Azure:** no

Muestra desde dónde acepta conexiones el storage account **antes** del cambio y qué queues tiene. No lee los mensajes ni muestra claves.

**Subpasos**

**A. Configuración de acceso.** `az storage account show` lee la cuenta. Muestra si acepta tráfico público, qué redes permite, si admite el uso de claves y si ya tiene conexiones privadas (`conexionesPrivadas`).

**B. Lista de queues.** Primero obtiene el identificador de la cuenta. Luego `az rest --method get` pide a la API de administración de Azure los nombres de las queues. Se hace así porque funciona con el rol *Reader* y aunque la cuenta tenga cerrado el acceso público.

```bash
REPORTE_0001+=$({
: "${A_SUBSCRIPTION_ID:?ERROR - faltan las variables, vuelve al PASO 1}"
echo "===== PASO 5: STORAGE Y QUEUES ====="

echo "[5.A] Configuracion de acceso"
az storage account show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_STORAGE_001" \
  --query "{nombre:name, ubicacion:location, tipo:kind, sku:sku.name, accesoPublico:publicNetworkAccess, accionPorDefecto:networkRuleSet.defaultAction, excepciones:networkRuleSet.bypass, ipsPermitidas:networkRuleSet.ipRules[].ipAddressOrRange, subredesPermitidas:networkRuleSet.virtualNetworkRules[].virtualNetworkResourceId, permiteClaves:allowSharedKeyAccess, tlsMinimo:minimumTlsVersion, conexionesPrivadas:privateEndpointConnections[].privateEndpoint.id, direccionQueue:primaryEndpoints.queue}" \
  --output yaml \
  && echo "[5.A] OK" || echo "[5.A] ERROR"

echo "[5.B] Lista de queues"
STORAGE_ID=$(az storage account show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_STORAGE_001" \
  --query id \
  --output tsv) || { echo "[5.B] ERROR al leer el storage account"; exit 1; }
QUEUES=$(az rest \
  --method get \
  --url "${STORAGE_ID}/queueServices/default/queues?api-version=2023-01-01" \
  --query "value[].name" \
  --output yaml) || { echo "[5.B] ERROR"; exit 1; }
echo "Queues:"
echo "${QUEUES:-ninguna}"
echo "[5.B] OK"
echo "===== FIN PASO 5 ====="
} 2>&1 | tee /dev/stderr)$'\n'
```

**Resultado esperado:** `[5.A] OK`, `[5.B] OK` y `FIN PASO 5`.

---

## **PASO 6: Activar Microsoft.Storage en las subredes del AKS**

- **Componente:** [Azure Virtual Network (VNet)](../services/virtual-network.md)
- **Modifica Azure:** **sí**, las subredes que usa el AKS

Activa el *service endpoint* `Microsoft.Storage`. Con él, el tráfico de la subred hacia los storage accounts va por la red interna de Azure, y el storage account puede reconocer de qué subred viene. Del AKS y del storage account solo se leen datos.

**Subpasos**

**A. Comprobar que se puede aplicar.** `az aks show` obtiene todas las subredes del AKS, la de los nodos y la de los pods si es distinta. También comprueba que el AKS y el storage account están en la misma región y que la cuenta no tiene cerrado el acceso por red. Si algo no se cumple, imprime `ERROR` y se detiene **sin cambiar nada**.

**B. Activar el service endpoint.** Para cada subred, `az network vnet subnet show` lee los servicios que ya tiene. Si `Microsoft.Storage` ya está, no la toca. Si falta, `az network vnet subnet update --service-endpoints` lo agrega. Esa opción reemplaza la lista completa, por eso se le pasan también los servicios que ya había. Cada subred modificada queda anotada en el reporte con la palabra `CAMBIO`, por si hay que revertir.

**C. Comprobar el resultado.** Vuelve a leer cada subred en Azure y confirma que `Microsoft.Storage` aparece.

```bash
REPORTE_0001+=$({
: "${A_SUBSCRIPTION_ID:?ERROR - faltan las variables, vuelve al PASO 1}"
echo "===== PASO 6: ACTIVAR MICROSOFT.STORAGE ====="

echo "[6.A] Comprobar que se puede aplicar"
LISTA=$(az aks show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_AKS_001" \
  --query "agentPoolProfiles[].[vnetSubnetId || vnetSubnetID, podSubnetId || podSubnetID][]" \
  --output tsv) || { echo "[6.A] ERROR al leer el AKS"; exit 1; }
SUBREDES=$(echo "$LISTA" | grep '^/subscriptions/' | sort -u)
[ -n "$SUBREDES" ] || { echo "[6.A] ERROR - el AKS usa una VNet creada automaticamente. No se cambio nada"; exit 1; }
REGION_AKS=$(az aks show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_AKS_001" \
  --query "location" \
  --output tsv) || { echo "[6.A] ERROR al leer el AKS"; exit 1; }
REGION_STORAGE=$(az storage account show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_STORAGE_001" \
  --query "location" \
  --output tsv) || { echo "[6.A] ERROR al leer el storage account"; exit 1; }
ACCESO=$(az storage account show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_STORAGE_001" \
  --query "publicNetworkAccess" \
  --output tsv) || { echo "[6.A] ERROR al leer el storage account"; exit 1; }
echo "Subredes del AKS:"
echo "$SUBREDES"
echo "Region del AKS: $REGION_AKS"
echo "Region del storage: $REGION_STORAGE"
echo "Acceso por red del storage: ${ACCESO:-Enabled (valor por defecto)}"
[ "$REGION_AKS" = "$REGION_STORAGE" ] || { echo "[6.A] ERROR - las regiones son distintas. No se cambio nada"; exit 1; }
case "$ACCESO" in
  Disabled|SecuredByPerimeter) echo "[6.A] ERROR - el storage account tiene cerrado el acceso por red. No se cambio nada"; exit 1 ;;
esac
echo "[6.A] OK"

for SUBRED in $SUBREDES; do
  echo "[6.B] Activar en $SUBRED"
  ACTUALES=$(az network vnet subnet show --ids "$SUBRED" \
    --query "serviceEndpoints[].service" \
    --output tsv) || { echo "[6.B] ERROR al leer la subred"; exit 1; }
  echo "Servicios antes: $(echo ${ACTUALES:-ninguno})"
  if echo "$ACTUALES" | grep -qiE '^Microsoft\.Storage(\.Global)?$'; then
    echo "[6.B] OK - ya estaba activo, no se cambia"
  else
    az network vnet subnet update --ids "$SUBRED" \
      --service-endpoints $ACTUALES Microsoft.Storage \
      --query "{subred:name, estado:provisioningState}" \
      --output yaml || { echo "[6.B] ERROR al activar"; exit 1; }
    echo "CAMBIO subred-activada $SUBRED"
    echo "[6.B] OK - activado"
  fi

  echo "[6.C] Comprobar el resultado"
  FINALES=$(az network vnet subnet show --ids "$SUBRED" \
    --query "serviceEndpoints[].service" \
    --output tsv)
  echo "Servicios ahora: $(echo ${FINALES:-ninguno})"
  echo "$FINALES" | grep -qiE '^Microsoft\.Storage(\.Global)?$' \
    && echo "[6.C] OK" || { echo "[6.C] ERROR"; exit 1; }
done
echo "===== FIN PASO 6 ====="
} 2>&1 | tee /dev/stderr)$'\n'
```

**Resultado esperado:** `[6.A] OK`, un `[6.B] OK` y un `[6.C] OK` por cada subred, y `FIN PASO 6`. Puede tardar unos minutos.

---

## **PASO 7: Permitir las subredes del AKS en el storage account**

- **Componente:** [Azure Queue Storage](../services/queue-storage.md)
- **Modifica Azure:** **sí**, la lista de redes permitidas del storage account

El PASO 6 abrió el camino desde la red. Este paso hace que el storage account acepte esas subredes. Solo agrega: no quita redes permitidas ni cambia el acceso público.

**Subpasos**

**A. Ver las redes permitidas.** Vuelve a obtener las subredes del AKS y muestra las que el storage account ya permite.

**B. Agregar las subredes.** `az storage account network-rule add` agrega cada subred; `--subnet` recibe su identificador completo. Si ya estaba permitida, no la toca. Cada subred agregada queda anotada en el reporte con la palabra `CAMBIO`, por si hay que revertir.

**C. Comprobar el resultado.** Vuelve a leer el storage account y confirma que todas las subredes aparecen.

```bash
REPORTE_0001+=$({
: "${A_SUBSCRIPTION_ID:?ERROR - faltan las variables, vuelve al PASO 1}"
echo "===== PASO 7: PERMITIR SUBREDES EN EL STORAGE ====="

echo "[7.A] Redes permitidas antes"
LISTA=$(az aks show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_AKS_001" \
  --query "agentPoolProfiles[].[vnetSubnetId || vnetSubnetID, podSubnetId || podSubnetID][]" \
  --output tsv) || { echo "[7.A] ERROR al leer el AKS"; exit 1; }
SUBREDES=$(echo "$LISTA" | grep '^/subscriptions/' | sort -u)
[ -n "$SUBREDES" ] || { echo "[7.A] ERROR - el AKS usa una VNet creada automaticamente. No se cambio nada"; exit 1; }
PERMITIDAS=$(az storage account show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_STORAGE_001" \
  --query "networkRuleSet.virtualNetworkRules[].virtualNetworkResourceId" \
  --output tsv) || { echo "[7.A] ERROR al leer el storage account"; exit 1; }
echo "${PERMITIDAS:-ninguna}"
echo "[7.A] OK"

for SUBRED in $SUBREDES; do
  echo "[7.B] Agregar $SUBRED"
  if echo "$PERMITIDAS" | grep -qixF "$SUBRED"; then
    echo "[7.B] OK - ya estaba permitida, no se cambia"
  else
    az storage account network-rule add \
      --subscription "$A_SUBSCRIPTION_ID" \
      --resource-group "$A_RESOURCE_GROUP" \
      --account-name "$A_STORAGE_001" \
      --subnet "$SUBRED" \
      --query "{cuenta:name, estado:provisioningState}" \
      --output yaml || { echo "[7.B] ERROR al agregar"; exit 1; }
    echo "CAMBIO subred-permitida $SUBRED"
    echo "[7.B] OK - agregada"
  fi
done

echo "[7.C] Redes permitidas ahora"
PERMITIDAS=$(az storage account show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_STORAGE_001" \
  --query "networkRuleSet.virtualNetworkRules[].virtualNetworkResourceId" \
  --output tsv) || { echo "[7.C] ERROR al leer el storage account"; exit 1; }
echo "${PERMITIDAS:-ninguna}"
for SUBRED in $SUBREDES; do
  echo "$PERMITIDAS" | grep -qixF "$SUBRED" || { echo "[7.C] ERROR - falta $SUBRED"; exit 1; }
done
echo "[7.C] OK"
echo "===== FIN PASO 7 ====="
} 2>&1 | tee /dev/stderr)$'\n'
```

**Resultado esperado:** `[7.A] OK`, un `[7.B] OK` por cada subred, `[7.C] OK` y `FIN PASO 7`.

---

## **PASO 8: Enviar el reporte**

- **Componente:** [Azure Cloud Shell](../services/cloud-shell.md)
- **Modifica Azure:** no

Es la única vez que tienes que copiar resultados.

**Subpasos**

**A. Mostrar el reporte.** Copia y pega este bloque. `clear` limpia la pantalla, para que solo quede el reporte. Después `grep` comprueba que están del PASO 2 al PASO 7 y cuenta las líneas con error, y se imprime todo lo que mostraron los pasos. Se omiten los valores vacíos (`null`) para que haya menos que copiar.

```bash
(
clear
echo "##### INICIO DEL REPORTE deploy-0001 #####"
if [ -n "$REPORTE_0001" ]; then
  for PASO in 2 3 4 5 6 7; do
    echo "$REPORTE_0001" | grep "FIN PASO $PASO " > /dev/null && echo "PASO $PASO: completo" || echo "PASO $PASO: INCOMPLETO"
  done
  echo "Lineas con error: $(echo "$REPORTE_0001" | grep -c '^\[R\?[0-9]*\.[A-Z]\] ERROR')"
  echo "Lineas del reporte: $(echo "$REPORTE_0001" | grep -vc '^ *[A-Za-z]*: null$')"
  echo "$REPORTE_0001" | grep -v '^ *[A-Za-z]*: null$'
  echo "[8.A] OK"
else
  echo "[8.A] ERROR - no hay reporte en esta sesion"
fi
echo "##### FIN DEL REPORTE deploy-0001 #####"
)
```

**B. Copiar el reporte.** Sube con la rueda del ratón hasta la línea `##### INICIO DEL REPORTE`. Haz clic al principio de esa línea y, sin soltar, arrastra hasta el final de la línea `##### FIN DEL REPORTE`. Con el texto seleccionado presiona **Ctrl+C** (en Mac, **Cmd+C**).

**C. Pegarlo en los comentarios.** Pega el texto en los comentarios de la tarea con **Ctrl+V** (en Mac, **Cmd+V**), **aunque haya pasos incompletos o errores**. Comprueba que se vean la línea de `INICIO` y la de `FIN`; si falta alguna, repite el subpaso B. No edites el texto. No hacen falta capturas.

**Resultado esperado:** del PASO 2 al PASO 7 dice `completo`, `Lineas con error: 0`, y el reporte queda pegado en los comentarios desde `INICIO` hasta `FIN`.

---

## Cómo revertir

**Haz esta parte solo si te lo piden.** Quita únicamente lo que agregó este deploy; lo que ya existía antes no se toca.

Hazlo en la misma ventana de Cloud Shell en la que ejecutaste los pasos. Haz primero REVERTIR PASO 7, luego REVERTIR PASO 6 y, al final, repite el PASO 8 para enviar el reporte.

**Si ya cerraste esa ventana, no hagas nada de esta parte.** Escribe en los comentarios de la tarea: `deploy-0001: necesito revertir`. Las instrucciones se prepararán con el reporte que enviaste.

## **REVERTIR PASO 7: Quitar las subredes del storage account**

- **Componente:** [Azure Queue Storage](../services/queue-storage.md)
- **Modifica Azure:** **sí**, la lista de redes permitidas del storage account

**Subpasos**

**A. Leer lo que se agregó.** `sed` busca en el reporte de esta sesión las subredes que agregó el PASO 7. Si no hay, lo indica y termina sin cambiar nada; no es un error.

**B. Quitar cada subred.** `az storage account network-rule remove` quita de la lista solo las subredes anotadas.

```bash
REPORTE_0001+=$({
: "${A_SUBSCRIPTION_ID:?ERROR - faltan las variables, vuelve al PASO 1}"
echo "===== REVERTIR PASO 7 ====="

echo "[R7.A] Leer lo que se agrego"
SUBREDES=$(echo "$REPORTE_0001" | sed -n 's/^CAMBIO subred-permitida //p' | sort -u)
[ -n "$SUBREDES" ] || { echo "[R7.A] OK - el PASO 7 no hizo cambios en esta sesion, no hay nada que revertir"; echo "===== FIN REVERTIR PASO 7 ====="; exit 0; }
echo "$SUBREDES"
echo "[R7.A] OK"

for SUBRED in $SUBREDES; do
  echo "[R7.B] Quitar $SUBRED"
  az storage account network-rule remove \
    --subscription "$A_SUBSCRIPTION_ID" \
    --resource-group "$A_RESOURCE_GROUP" \
    --account-name "$A_STORAGE_001" \
    --subnet "$SUBRED" \
    --query "networkRuleSet.virtualNetworkRules[].virtualNetworkResourceId" \
    --output yaml \
    && echo "[R7.B] OK" || { echo "[R7.B] ERROR"; exit 1; }
done
echo "===== FIN REVERTIR PASO 7 ====="
} 2>&1 | tee /dev/stderr)$'\n'
```

**Resultado esperado:** `[R7.A] OK`, un `[R7.B] OK` por cada subred y `FIN REVERTIR PASO 7`. La lista que se imprime son las redes que quedan permitidas.

---

## **REVERTIR PASO 6: Desactivar Microsoft.Storage en las subredes**

- **Componente:** [Azure Virtual Network (VNet)](../services/virtual-network.md)
- **Modifica Azure:** **sí**, las subredes que cambió el PASO 6

**Subpasos**

**A. Leer lo que se activó.** `sed` busca en el reporte de esta sesión las subredes que activó el PASO 6. Si no hay, lo indica y termina sin cambiar nada; no es un error.

**B. Quitar Microsoft.Storage.** Lee los servicios de cada subred y vuelve a guardar la lista sin `Microsoft.Storage`. Si no queda ninguno, `[]` guarda la lista vacía.

```bash
REPORTE_0001+=$({
: "${A_SUBSCRIPTION_ID:?ERROR - faltan las variables, vuelve al PASO 1}"
echo "===== REVERTIR PASO 6 ====="

echo "[R6.A] Leer lo que se activo"
SUBREDES=$(echo "$REPORTE_0001" | sed -n 's/^CAMBIO subred-activada //p' | sort -u)
[ -n "$SUBREDES" ] || { echo "[R6.A] OK - el PASO 6 no hizo cambios en esta sesion, no hay nada que revertir"; echo "===== FIN REVERTIR PASO 6 ====="; exit 0; }
echo "$SUBREDES"
echo "[R6.A] OK"

for SUBRED in $SUBREDES; do
  echo "[R6.B] Desactivar en $SUBRED"
  ACTUALES=$(az network vnet subnet show --ids "$SUBRED" \
    --query "serviceEndpoints[].service" \
    --output tsv) || { echo "[R6.B] ERROR al leer la subred"; exit 1; }
  RESTANTES=$(echo "$ACTUALES" | grep -vix 'Microsoft\.Storage')
  az network vnet subnet update --ids "$SUBRED" \
    --service-endpoints ${RESTANTES:-[]} \
    --query "serviceEndpoints[].service" \
    --output yaml \
    && echo "[R6.B] OK" || { echo "[R6.B] ERROR"; exit 1; }
done
echo "===== FIN REVERTIR PASO 6 ====="
} 2>&1 | tee /dev/stderr)$'\n'
```

**Resultado esperado:** `[R6.A] OK`, un `[R6.B] OK` por cada subred y `FIN REVERTIR PASO 6`. La lista que se imprime son los servicios que quedan activos.
