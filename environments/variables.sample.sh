# shellcheck shell=bash
# =============================================================================
# PLANTILLA DE VARIABLES (único archivo de esta carpeta que se versiona)
#
# Cómo usarla:
#   1. Copiar a una carpeta propia:   environments/<nombre>/variables.sh
#   2. Reemplazar todo lo que está entre < >, incluidos los símbolos < y >.
#   3. Entregar ese variables.sh a quien ejecuta el deploy.
#      El archivo siempre debe llamarse variables.sh.
#
# Formato:  <TIPO>_<ALIAS>_<ATRIBUTO>
#   TIPO      SUB = suscripción, RG = grupo de recursos,
#             AKS = clúster, ST = storage account
#   ALIAS     responsabilidad del componente (MAIN, QUEUES, BACKUPS...)
#   ATRIBUTO  ID, NAME, RG (su grupo) o SUB (su suscripción)
#
# No guardar aquí claves, contraseñas ni cadenas de conexión.
# =============================================================================

# --- 1. Suscripciones --------------------------------------------------------
# Para obtener los ID:  az account list --output table
export SUB_MAIN_ID="<id-de-la-suscripcion>"

# Si hay otra suscripción, agregarla con otro alias:
# export SUB_SHARED_ID="<id-de-otra-suscripcion>"

# --- 2. Grupos de recursos (cada uno indica su suscripción) ------------------
export RG_AKS_NAME="<grupo-de-recursos-del-aks>"
export RG_AKS_SUB="$SUB_MAIN_ID"

# Si el storage está en el mismo grupo que el AKS, repetir el mismo nombre.
export RG_STORAGE_NAME="<grupo-de-recursos-del-storage>"
export RG_STORAGE_SUB="$SUB_MAIN_ID"

# --- 3. Componentes (cada uno apunta a su grupo y suscripción) ---------------
# AKS donde corren los pods.
export AKS_MAIN_NAME="<nombre-del-aks>"
export AKS_MAIN_RG="$RG_AKS_NAME"
export AKS_MAIN_SUB="$RG_AKS_SUB"

# Storage account que contiene las queues.
export ST_QUEUES_NAME="<nombre-del-storage-account>"
export ST_QUEUES_RG="$RG_STORAGE_NAME"
export ST_QUEUES_SUB="$RG_STORAGE_SUB"

# Ejemplo de un segundo storage account con otra responsabilidad:
# export ST_BACKUPS_NAME="<nombre-del-storage-account>"
# export ST_BACKUPS_RG="$RG_STORAGE_NAME"
# export ST_BACKUPS_SUB="$RG_STORAGE_SUB"
