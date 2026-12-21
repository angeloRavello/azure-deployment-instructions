# Instrucciones del repositorio

Este repo contiene despliegues manuales de Azure: documentos con comandos de Azure CLI que **una persona** copia y pega en Azure Cloud Shell (Bash). El asistente no tiene acceso a Azure: solo conoce el texto que esa persona pega en los comentarios. Todo el contenido se escribe en español.

## Estructura

- `deploys/deploy-NNNN.md`: un archivo por despliegue, con numeración correlativa. `deploy-0001.md` es la referencia de formato.
- `services/<servicio>.md`: qué es cada servicio de Azure, cómo se usa aquí y su documentación oficial.
- `environments/variables.sample.sh`: única plantilla versionada. Los valores reales van en `environments/<nombre>/variables.sh`, que git ignora. No es un archivo para subir: es un bloque que, al pegarlo en Cloud Shell, crea allí `~/variables.sh`.

## Flujo de trabajo

1. Todo cambio se guarda en `master`. No se crean otras ramas ni pull requests salvo petición expresa.
2. **No crees `deploy-NNNN+1` hasta que el usuario confirme que el anterior terminó bien.** Al confirmarlo, cambia su línea `Estado` a `CONFIRMADO` y crea el siguiente.
3. Si un deploy falla, corrige ese mismo archivo mientras esté `PENDIENTE`. Uno `CONFIRMADO` no se modifica: los cambios van en un deploy nuevo.
4. No supongas cómo está configurado un recurso. Si falta información, el deploy debe consultarla antes de cambiar nada.

## Decisiones de arquitectura

- **AKS → Storage (queues): service endpoint.** Se activa `Microsoft.Storage` en las subredes del AKS y se agregan esas subredes a las redes permitidas del storage account. No propongas private endpoint ni DNS privado salvo que el usuario lo pida.
- Para esto el storage account necesita `publicNetworkAccess` activo; el acceso se limita por subred. No cambies su acción por defecto a `Deny` sin que el usuario lo pida: puede cortar a otros clientes.
- `az network vnet subnet update --service-endpoints` **reemplaza** la lista: incluye siempre los servicios que la subred ya tenía.

## Reglas de un deploy

**Pasos**
- Solo hay dos niveles: pasos y subpasos. No uses fases, sub-subpasos ni otras listas numeradas; lo que no sea una acción va como texto o viñetas.
- Los pasos se titulan en negrita `## **PASO 1: Título**`, `## **PASO 2: Título**`…
- Los subpasos empiezan con una letra y su título en negrita, `**A. Título.** Explicación`, sin viñeta. Las letras vuelven a empezar en `A` en cada paso.
- Un paso es una acción pequeña y toca como máximo un componente; más de uno solo si es inevitable, explicando por qué.
- Cada paso indica: qué se hace y por qué, el componente con enlace a su archivo en `services/`, si modifica algo o es solo lectura, los subpasos, un único bloque para copiar y el resultado esperado.
- Cada subpaso explica en detalle su comando y sus opciones, e imprime el número del paso y su letra: `[3.A] OK` o `[3.A] ERROR`.
- Si un paso crea o modifica algo, un subpaso comprueba antes si ya existe (para poder repetirlo sin daño) y otro consulta después el resultado real. Anota lo que cambió de verdad en un archivo `~/deploy-NNNN-<cambio>.txt`, para que revertir quite solo eso, e imprímelo en el reporte. Si esa anotación ya no existe al revertir, el bloque se detiene sin cambiar nada.
- La reversión va al final, bajo `## Cómo revertir`, como `## **REVERTIR PASO N: Título**`, del último cambio al primero y con etiquetas `[RN.A]`. Indica que solo se hace si se lo piden.
- Si un paso falla, los que modifican algo después no deben ejecutarse: quien ejecuta se detiene y va al paso de enviar el reporte.

**Quien ejecuta**
- **Solo puede copiar, pegar y presionar Enter en Cloud Shell.** No tiene acceso a los archivos de esa máquina: nunca le pidas subir, descargar, abrir ni editar un archivo, ni usar `code`, `nano` o `vim`.
- Si un paso necesita un archivo (YAML, JSON…), lo crea el propio bloque con `cat > ~/archivo <<'FIN'`.
- Los archivos de Cloud Shell son temporales y pueden borrarse al cerrar la sesión. Úsalos solo como ayuda interna de los bloques y prevé qué pasa si no están. Lo que deba conservarse tiene que salir en el reporte.
- No des nada por sabido: indica dónde hacer clic, qué pegar, qué debe verse y qué hacer si sale `ERROR`. No le pidas decidir, interpretar ni editar comandos.
- No menciones que existen varios ambientes ni sus nombres. Para esa persona solo existe el bloque de variables que recibió como texto y que pega en el PASO 1. Lo que cambie entre ambientes va en una variable.

**Devolver información**
- Un solo envío por deploy: todos los pasos acumulan su salida en `~/deploy-NNNN.txt`, y el último la imprime entera para copiarla de la pantalla y pegarla en los comentarios. Nunca pidas capturas ni archivos adjuntos.
- Ese último paso limpia la pantalla, imprime el reporte entre las líneas `INICIO DEL REPORTE` y `FIN DEL REPORTE` e indica cuántas líneas guardadas tiene, para detectar si se copió incompleto.
- El reporte se copia a mano: imprime solo lo necesario.
- Nunca imprimas claves, cadenas de conexión ni tokens: quedarían en el reporte.

**Bloques Bash**
- Cada bloque es independiente, porque Cloud Shell se cierra por inactividad. Va dentro de `( ... ) 2>&1 | tee -a ~/deploy-NNNN.txt` y empieza con `source ~/variables.sh || exit 1`. Los paréntesis hacen que `exit` no cierre la sesión.
- Pasa siempre `--subscription` y `--resource-group` (o `--ids`) con las variables del grupo del componente. No uses `az account set`: un deploy puede tocar varias suscripciones.
- Las consultas JMESPath con acentos graves van entre comillas simples; entre dobles, Bash las ejecutaría.

## Variables

Se agrupan por letra. Cada letra (`A`, `B`, `C`…) es una combinación de **suscripción + grupo de recursos**, y sus componentes llevan esa letra:

- `A_SUBSCRIPTION_ID` y `A_RESOURCE_GROUP`: se definen una sola vez por grupo.
- `A_<TIPO>_<NNN>`: nombre de un componente del grupo, con número de tres cifras por tipo: `A_AKS_001`, `A_STORAGE_001`, `A_STORAGE_002`.
- `A_<TIPO>_<NNN>_<SUBTIPO>_<NNN>`: algo que vive dentro de un componente, como una queue de un storage account: `A_STORAGE_001_QUEUE_001`.

Reglas:

- **Asume que todo está en el grupo `A`**, salvo que el usuario diga que un componente pertenece a otra suscripción o grupo de recursos. Solo entonces crea `B`, `C`…
- Un comando sobre un componente usa la suscripción y el grupo de recursos de su misma letra: `$A_STORAGE_001` va con `$A_SUBSCRIPTION_ID` y `$A_RESOURCE_GROUP`.
- Cada componente lleva al lado un comentario con su responsabilidad, porque el número no la explica.
- La letra y el número no indican el ambiente, y no se reutilizan ni se cambian una vez usados en un deploy.
- Al necesitar una variable nueva, agrégala a `variables.sample.sh` y avisa al usuario para que la copie en sus archivos.

## Servicios

Antes de usar un servicio en un deploy, comprueba que existe su archivo en `services/`; si no, créalo en el mismo commit. Contenido: qué es, conceptos necesarios para entender los pasos, cómo se usa en este repo y enlaces oficiales.

## Validación

No hay build ni tests. Antes de guardar un deploy, revisa la sintaxis de sus bloques:

```bash
awk '/^```bash$/{f=1;next} /^```$/{f=0} f' deploys/deploy-0001.md | bash -n && echo OK
```

Comprueba también que la plantilla es lo único versionado en `environments/`:

```bash
git ls-files environments
```
