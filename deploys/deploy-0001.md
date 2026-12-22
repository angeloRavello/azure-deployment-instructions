# deploy-0001: Activar Microsoft.Storage en la red del AKS

> **Estado:** PENDIENTE

**Objetivo:** que los pods del AKS usen las queues del storage account a través de su red virtual (VNet).

**Qué cambia en Azure:**

- **PASO 5:** activa `Microsoft.Storage` en las subredes que usa el AKS.
- **PASO 8:** agrega esas subredes a las redes permitidas del storage account.

Los demás pasos solo consultan. Ningún paso consulta y cambia a la vez. No se borra nada ni se cierra ningún acceso que ya exista.

**Orden:** del PASO 3 al PASO 6 se deja listo el AKS. Del PASO 7 al PASO 9 se configura el storage account para que lo acepte.

**Cuándo ejecutarlo:** en el horario acordado. Durante el PASO 5 las conexiones abiertas entre el AKS y cualquier storage account pueden cortarse unos segundos.

## Antes de empezar

Necesitas:

- El **bloque de variables** que te entregaron: un texto con líneas que empiezan por `export`. No lo cambies.
- Un usuario de Azure con estos roles: *Reader* sobre el grupo de recursos, *Network Contributor* sobre la VNet del AKS y *Storage Account Contributor* sobre el storage account. Un usuario *Contributor* u *Owner* del grupo de recursos también sirve si la VNet está en ese mismo grupo.

Cómo ejecutar:

- Haz los pasos en orden y todos en **la misma ventana de Cloud Shell**, sin cerrarla ni recargar la página.
- Copia **el bloque completo** de cada subpaso, pégalo en Cloud Shell con **Ctrl+V** (en Mac, **Cmd+V**) y presiona **Enter**. Si el navegador pide permiso para usar el portapapeles, haz clic en **Permitir**.
- Cuando termine, selecciona con el ratón el resultado, presiona **Ctrl+C** (en Mac, **Cmd+C**) y pégalo en los comentarios de la tarea. Escribe encima el código que indica el subpaso, por ejemplo `3.A`.
- Copia el texto tal como sale, sin editarlo. No hacen falta capturas.

**Si aparece `ERROR`, o el resultado no es el que dice «Debe salir»:** pégalo en los comentarios y detente. No hagas los pasos siguientes.

**Si Cloud Shell se cierra:** repite del PASO 1 al PASO 4, y continúa en el paso donde estabas. Repetir los pasos no duplica ningún cambio.

---

## **PASO 1: Cargar las variables**

- **Componente:** [Azure Cloud Shell](../services/cloud-shell.md)
- **Modifica Azure:** no

Las variables contienen los nombres de los recursos de este deploy. Todos los pasos las usan, por eso van primero.

**A. Abrir Cloud Shell.** Entra a <https://portal.azure.com>, inicia sesión y haz clic en el icono de Cloud Shell `>_`, arriba a la derecha. Si pregunta el tipo de consola, elige **Bash**. Si se abrió en PowerShell, haz clic en **Switch to Bash** (*Cambiar a Bash*).

**B. Pegar el bloque de variables.** Copia completo el bloque de variables que te entregaron, pégalo en Cloud Shell y presiona **Enter**. Cada línea `export` deja una variable disponible mientras no se cierre la sesión. No muestra ningún resultado; el subpaso C lo comprueba.

**C. Ver las variables cargadas.** `env` lista las variables de la sesión, `grep` deja solo las de este deploy y `sort` las ordena.

```bash
env | grep -E '^[A-Z]_[A-Z0-9_]+=' | sort
```

- **Debe salir:** `A_AKS_001`, `A_RESOURCE_GROUP`, `A_STORAGE_001` y `A_SUBSCRIPTION_ID`, cada una con su valor y sin los símbolos `<` y `>`.
- **Copiar en los comentarios como:** `1.C`

---

## **PASO 2: Comprobar el acceso a la suscripción**

- **Componente:** [Azure Cloud Shell](../services/cloud-shell.md)
- **Modifica Azure:** no

Comprueba que tu usuario puede ver la suscripción donde están los recursos.

**A. Ver la suscripción.** `az account show` lee los datos de una suscripción; `--subscription` indica cuál. `--query` elige solo su nombre, su identificador y su estado.

```bash
az account show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --query "{nombre:name, id:id, estado:state}"
```

- **Debe salir:** `"estado": "Enabled"`.
- **Copiar en los comentarios como:** `2.A`

---

## **PASO 3: Consultar la red del AKS**

- **Componente:** [Azure Kubernetes Service (AKS)](../services/aks.md)
- **Modifica Azure:** no

Muestra cómo está conectado el AKS y obtiene las subredes que usa, que son las que se modificarán.

**A. Ver la configuración de red.** `az aks show` lee el clúster. `--subscription`, `--resource-group` y `--name` indican cuál. `--query` elige la región, el estado y el tipo de red.

```bash
az aks show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_AKS_001" \
  --query "{nombre:name, region:location, estado:provisioningState, pluginRed:networkProfile.networkPlugin, modoPlugin:networkProfile.networkPluginMode, salida:networkProfile.outboundType}"
```

- **Debe salir:** `"estado": "Succeeded"`.
- **Copiar en los comentarios como:** `3.A`

**B. Ver las subredes de cada grupo de nodos.** Es el mismo comando, pero muestra los *node pools*: `subred` es la de los nodos y `subredPods` la de los pods. `subredPods` puede ser `null`: significa que los pods usan la subred de los nodos.

```bash
az aks show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_AKS_001" \
  --query "agentPoolProfiles[].{pool:name, subred:vnetSubnetId || vnetSubnetID, subredPods:podSubnetId || podSubnetID}"
```

- **Debe salir:** `subred` con un texto que empieza por `/subscriptions/`. Si `subred` es `null`, detente.
- **Copiar en los comentarios como:** `3.B`

**C. Guardar las subredes en una variable.** Repite la consulta y guarda los identificadores en la variable `A_AKS_001_SUBNETS`. `--output tsv` hace que el resultado salga como texto simple, sin comillas ni llaves; no crea ningún archivo. Después, `grep` descarta los vacíos y `sort -u` quita los repetidos. No muestra ningún resultado; el PASO 4 lo comprueba.

```bash
A_AKS_001_SUBNETS=$(az aks show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_AKS_001" \
  --query "agentPoolProfiles[].[vnetSubnetId || vnetSubnetID, podSubnetId || podSubnetID][]" \
  --output tsv | grep '^/subscriptions/' | sort -u)
```

- **Debe salir:** nada.
- **Copiar en los comentarios:** nada.

---

## **PASO 4: Consultar las subredes del AKS**

- **Componente:** [Azure Virtual Network (VNet)](../services/virtual-network.md)
- **Modifica Azure:** no

Muestra cómo están las subredes **antes** del cambio y anota cuáles no tienen todavía `Microsoft.Storage`. El PASO 5 solo cambiará esas.

**A. Ver los servicios activos en cada subred.** `for` repite el comando con cada subred guardada en el PASO 3. `az network vnet subnet show` lee la subred; `--ids` la identifica por completo. En `servicios` salen los que ya tiene activos; `null` o `[]` significa ninguno.

```bash
for SUBRED in $A_AKS_001_SUBNETS; do
  az network vnet subnet show \
    --ids "$SUBRED" \
    --query "{subred:name, rango:addressPrefix, rangos:addressPrefixes, servicios:serviceEndpoints[].service}"
done
```

- **Debe salir:** un resultado por cada subred. Si no sale ninguno, detente.
- **Copiar en los comentarios como:** `4.A`

**B. Guardar las subredes pendientes en una variable.** Lee otra vez cada subred. El filtro de `--query` devuelve su identificador solo si no tiene `Microsoft.Storage`, y el resultado queda en la variable `A_AKS_001_SUBNETS_PENDING`. `--output tsv` lo da como texto simple. No muestra ningún resultado; el subpaso C lo comprueba.

```bash
A_AKS_001_SUBNETS_PENDING=$(for SUBRED in $A_AKS_001_SUBNETS; do
  az network vnet subnet show \
    --ids "$SUBRED" \
    --query '[@][?!(serviceEndpoints[?starts_with(service, `"Microsoft.Storage"`)])].id' \
    --output tsv
done)
```

- **Debe salir:** nada.
- **Copiar en los comentarios:** nada.

**C. Ver las subredes pendientes.** `declare -p` muestra el contenido de una variable de la sesión. Sale todo seguido: `\n` separa una subred de la siguiente.

```bash
declare -p A_AKS_001_SUBNETS_PENDING
```

- **Debe salir:** las subredes que en `4.A` no tenían `Microsoft.Storage`. Si todas lo tenían, sale vacío (`""`): no es un error, continúa.
- **Copiar en los comentarios como:** `4.C`

---

## **PASO 5: Activar Microsoft.Storage en las subredes del AKS**

- **Componente:** [Azure Virtual Network (VNet)](../services/virtual-network.md)
- **Modifica Azure:** **sí**, las subredes pendientes del PASO 4

Activa el *service endpoint* `Microsoft.Storage`. Con él, el tráfico de la subred hacia los storage accounts va por la red interna de Azure, y el storage account puede reconocer de qué subred viene.

**A. Activar el servicio.** `for` repite el comando con cada subred pendiente. `az network vnet subnet update` cambia la subred, y `--add serviceEndpoints` agrega el servicio a la lista sin quitar los demás. Puede tardar unos minutos.

```bash
for SUBRED in $A_AKS_001_SUBNETS_PENDING; do
  az network vnet subnet update \
    --ids "$SUBRED" \
    --add serviceEndpoints service=Microsoft.Storage \
    --query "{subred:name, estado:provisioningState, servicios:serviceEndpoints[].service}"
done
```

- **Debe salir:** un `"estado": "Succeeded"` por cada subred de `4.C`. Si `4.C` salió vacío, no sale nada.
- **Copiar en los comentarios como:** `5.A`

---

## **PASO 6: Comprobar las subredes**

- **Componente:** [Azure Virtual Network (VNet)](../services/virtual-network.md)
- **Modifica Azure:** no

Lee las subredes en Azure para confirmar el cambio del PASO 5.

**A. Ver los servicios activos.** Es el mismo comando que `4.A`.

```bash
for SUBRED in $A_AKS_001_SUBNETS; do
  az network vnet subnet show \
    --ids "$SUBRED" \
    --query "{subred:name, rango:addressPrefix, rangos:addressPrefixes, servicios:serviceEndpoints[].service}"
done
```

- **Debe salir:** en cada subred, `servicios` incluye `Microsoft.Storage` y los que ya salían en `4.A`.
- **Copiar en los comentarios como:** `6.A`

---

## **PASO 7: Consultar el storage account**

- **Componente:** [Azure Queue Storage](../services/queue-storage.md)
- **Modifica Azure:** no

Muestra desde dónde acepta conexiones el storage account **antes** del cambio.

**A. Ver las reglas de acceso.** `az storage account show` lee la cuenta. `--query` elige su región, si acepta acceso público y qué subredes e IP permite. No muestra claves.

```bash
az storage account show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_STORAGE_001" \
  --query "{cuenta:name, region:location, accesoPublico:publicNetworkAccess, accionPorDefecto:networkRuleSet.defaultAction, subredesPermitidas:networkRuleSet.virtualNetworkRules[].virtualNetworkResourceId, ipsPermitidas:networkRuleSet.ipRules[].ipAddressOrRange}"
```

- **Debe salir:** la misma `region` que en `3.A`, y `"accesoPublico"` con el valor `"Enabled"` o `null`. Si la región es distinta o el acceso es otro, detente.
- **Copiar en los comentarios como:** `7.A`

---

## **PASO 8: Permitir las subredes del AKS en el storage account**

- **Componente:** [Azure Queue Storage](../services/queue-storage.md)
- **Modifica Azure:** **sí**, la lista de redes permitidas del storage account

El PASO 5 abrió el camino desde la red. Este paso hace que el storage account acepte esas subredes. Solo agrega: no quita redes permitidas ni cambia el acceso público.

**A. Agregar las subredes.** `az storage account network-rule add` agrega cada subred; `--account-name` indica la cuenta y `--subnet` el identificador completo de la subred. Si ya estaba permitida, no la duplica.

```bash
for SUBRED in $A_AKS_001_SUBNETS; do
  az storage account network-rule add \
    --subscription "$A_SUBSCRIPTION_ID" \
    --resource-group "$A_RESOURCE_GROUP" \
    --account-name "$A_STORAGE_001" \
    --subnet "$SUBRED" \
    --query "{cuenta:name, estado:provisioningState}"
done
```

- **Debe salir:** un `"estado": "Succeeded"` por cada subred.
- **Copiar en los comentarios como:** `8.A`

---

## **PASO 9: Comprobar el storage account**

- **Componente:** [Azure Queue Storage](../services/queue-storage.md)
- **Modifica Azure:** no

Lee el storage account en Azure para confirmar el cambio del PASO 8.

**A. Ver las reglas de acceso.** Es el mismo comando que `7.A`.

```bash
az storage account show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_STORAGE_001" \
  --query "{cuenta:name, region:location, accesoPublico:publicNetworkAccess, accionPorDefecto:networkRuleSet.defaultAction, subredesPermitidas:networkRuleSet.virtualNetworkRules[].virtualNetworkResourceId, ipsPermitidas:networkRuleSet.ipRules[].ipAddressOrRange}"
```

- **Debe salir:** `subredesPermitidas` incluye todas las subredes de `3.B` y las que ya salían en `7.A`.
- **Copiar en los comentarios como:** `9.A`

---

## Cómo revertir

**Haz esta parte solo si te lo piden.** Si abriste una ventana nueva de Cloud Shell, repite antes el PASO 1 y el PASO 3.

Para quien pide revertir: estos comandos actúan sobre todas las subredes del AKS. Compara antes `4.A` y `7.A`: si alguna ya tenía `Microsoft.Storage` o ya estaba permitida, no uses estos comandos, porque quitarían algo anterior a este deploy.

## **REVERTIR 1: Quitar las subredes del storage account**

- **Componente:** [Azure Queue Storage](../services/queue-storage.md)
- **Modifica Azure:** **sí**, la lista de redes permitidas del storage account

Deshace el PASO 8. Va primero, porque depende de lo que hizo el PASO 5.

**A. Quitar las subredes.** `az storage account network-rule remove` quita cada subred del AKS de la lista. Las demás redes permitidas no se tocan.

```bash
for SUBRED in $A_AKS_001_SUBNETS; do
  az storage account network-rule remove \
    --subscription "$A_SUBSCRIPTION_ID" \
    --resource-group "$A_RESOURCE_GROUP" \
    --account-name "$A_STORAGE_001" \
    --subnet "$SUBRED" \
    --query "{cuenta:name, estado:provisioningState}"
done
```

- **Debe salir:** un `"estado": "Succeeded"` por cada subred.
- **Copiar en los comentarios como:** `R1.A`

---

## **REVERTIR 2: Comprobar el storage account**

- **Componente:** [Azure Queue Storage](../services/queue-storage.md)
- **Modifica Azure:** no

Lee el storage account en Azure para confirmar el cambio.

**A. Ver las reglas de acceso.** Es el mismo comando que `7.A`.

```bash
az storage account show \
  --subscription "$A_SUBSCRIPTION_ID" \
  --resource-group "$A_RESOURCE_GROUP" \
  --name "$A_STORAGE_001" \
  --query "{cuenta:name, region:location, accesoPublico:publicNetworkAccess, accionPorDefecto:networkRuleSet.defaultAction, subredesPermitidas:networkRuleSet.virtualNetworkRules[].virtualNetworkResourceId, ipsPermitidas:networkRuleSet.ipRules[].ipAddressOrRange}"
```

- **Debe salir:** `subredesPermitidas` igual que en `7.A`.
- **Copiar en los comentarios como:** `R2.A`

---

## **REVERTIR 3: Consultar los servicios que se conservan**

- **Componente:** [Azure Virtual Network (VNet)](../services/virtual-network.md)
- **Modifica Azure:** no

Anota qué servicios debe conservar cada subred, para no quitarlos en REVERTIR 4.

**A. Guardar los servicios en una variable.** Por cada subred, `--query` devuelve una línea con su identificador y todos sus servicios menos `Microsoft.Storage`. El resultado queda en la variable `A_AKS_001_SUBNETS_KEEP`. No muestra ningún resultado; el subpaso B lo comprueba.

```bash
A_AKS_001_SUBNETS_KEEP=$(for SUBRED in $A_AKS_001_SUBNETS; do
  az network vnet subnet show \
    --ids "$SUBRED" \
    --query '[[id, join(`" "`, serviceEndpoints[?service!=`"Microsoft.Storage"`].service || `[]`)]]' \
    --output tsv
done)
```

- **Debe salir:** nada.
- **Copiar en los comentarios:** nada.

**B. Ver los servicios que se conservan.** `declare -p` muestra el contenido de una variable de la sesión. Sale todo seguido: `\n` separa una subred de la siguiente.

```bash
declare -p A_AKS_001_SUBNETS_KEEP
```

- **Debe salir:** cada subred, seguida de `\t` y de los servicios que tenía en `4.A`. Si falta alguna subred, detente.
- **Copiar en los comentarios como:** `R3.B`

---

## **REVERTIR 4: Desactivar Microsoft.Storage en las subredes**

- **Componente:** [Azure Virtual Network (VNet)](../services/virtual-network.md)
- **Modifica Azure:** **sí**, las subredes que usa el AKS

Deshace el PASO 5: deja cada subred solo con los servicios anotados en REVERTIR 3.

**A. Quitar el servicio.** `while read` recorre la variable línea por línea y separa la subred de sus servicios. `az network vnet subnet update --service-endpoints` guarda esa lista en la subred; si no queda ninguno, `[]` guarda la lista vacía. `< /dev/null` evita que el comando consuma las líneas siguientes.

```bash
while read -r SUBRED SERVICIOS; do
  az network vnet subnet update \
    --ids "$SUBRED" \
    --service-endpoints ${SERVICIOS:-[]} \
    --query "{subred:name, estado:provisioningState, servicios:serviceEndpoints[].service}" < /dev/null
done <<< "$A_AKS_001_SUBNETS_KEEP"
```

- **Debe salir:** por cada subred, `"estado": "Succeeded"` y `servicios` sin `Microsoft.Storage`.
- **Copiar en los comentarios como:** `R4.A`

---

## **REVERTIR 5: Comprobar las subredes**

- **Componente:** [Azure Virtual Network (VNet)](../services/virtual-network.md)
- **Modifica Azure:** no

Lee las subredes en Azure para confirmar el cambio.

**A. Ver los servicios activos.** Es el mismo comando que `4.A`.

```bash
for SUBRED in $A_AKS_001_SUBNETS; do
  az network vnet subnet show \
    --ids "$SUBRED" \
    --query "{subred:name, rango:addressPrefix, rangos:addressPrefixes, servicios:serviceEndpoints[].service}"
done
```

- **Debe salir:** los mismos `servicios` que en `4.A`.
- **Copiar en los comentarios como:** `R5.A`
