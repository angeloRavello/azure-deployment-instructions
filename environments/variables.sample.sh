# shellcheck shell=bash
# =============================================================================
# PLANTILLA DE VARIABLES (único archivo de esta carpeta que se versiona)
#
# Cómo usarla:
#   - Copiar a una carpeta propia:   environments/<nombre>/variables.sh
#   - Reemplazar todo lo que está entre < >, incluidos los símbolos < y >.
#   - Entregar ese variables.sh a quien ejecuta el deploy.
#     El archivo siempre debe llamarse variables.sh.
#
# Cómo se organiza:
#   Cada letra (A, B, C...) es un grupo: una suscripción + un grupo de recursos.
#   Los componentes llevan la letra de su grupo y un número:
#     A_STORAGE_001 = primer storage account del grupo A
#     A_STORAGE_002 = segundo storage account del grupo A
#
# No guardar aquí claves, contraseñas ni cadenas de conexión.
# =============================================================================

# --- GRUPO A -----------------------------------------------------------------
# Para obtener el ID de la suscripción:  az account list --output table
export A_SUBSCRIPTION_ID="<id-de-la-suscripcion>"
export A_RESOURCE_GROUP="<grupo-de-recursos>"

export A_AKS_001="<nombre-del-aks>"                  # Clúster donde corren los pods
export A_STORAGE_001="<nombre-del-storage-account>"  # Cuenta que contiene las queues

# --- GRUPO B -----------------------------------------------------------------
# Solo si algún componente está en otra suscripción o en otro grupo de recursos.
# Quitar el símbolo # del inicio de las líneas que se usen.
# export B_SUBSCRIPTION_ID="<id-de-la-suscripcion>"
# export B_RESOURCE_GROUP="<grupo-de-recursos>"
