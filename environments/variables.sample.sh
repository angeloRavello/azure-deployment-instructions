# shellcheck shell=bash
# =============================================================================
# PLANTILLA DE VARIABLES (único archivo de esta carpeta que se versiona)
#
# Cómo usarla:
#   - Copiar a una carpeta propia:   environments/<nombre>/variables.sh
#   - Reemplazar todo lo que está entre < >, incluidos los símbolos < y >.
#   - Entregar a quien ejecuta, como texto, SOLO lo que está debajo de la línea
#     "COPIAR DESDE AQUÍ". Esa persona lo pega en Cloud Shell y el propio
#     bloque guarda las variables; no tiene que subir ningún archivo.
#
# Cómo se organiza:
#   Cada letra (A, B, C...) es un grupo: una suscripción + un grupo de recursos.
#   Los componentes llevan la letra de su grupo y un número:
#     A_STORAGE_001 = primer storage account del grupo A
#     A_STORAGE_002 = segundo storage account del grupo A
#   Si un componente está en otra suscripción o en otro grupo de recursos,
#   agregar un grupo B con sus propias B_SUBSCRIPTION_ID y B_RESOURCE_GROUP.
#
# Para obtener el ID de la suscripción:  az account list --output table
#
# No guardar aquí claves, contraseñas ni cadenas de conexión.
# ========================= COPIAR DESDE AQUÍ =================================

cat > ~/variables.sh <<'FIN_VARIABLES'
# GRUPO A
export A_SUBSCRIPTION_ID="<id-de-la-suscripcion>"
export A_RESOURCE_GROUP="<grupo-de-recursos>"
export A_AKS_001="<nombre-del-aks>"                  # Clúster donde corren los pods
export A_STORAGE_001="<nombre-del-storage-account>"  # Cuenta que contiene las queues
FIN_VARIABLES
echo "VARIABLES GUARDADAS: $(grep -c '^export ' ~/variables.sh)"
