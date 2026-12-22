# Instrucciones del repositorio

Este repo contiene despliegues manuales de Azure: documentos con comandos de Azure CLI que **una persona** copia y pega en Azure Cloud Shell (Bash). El asistente no tiene acceso a Azure: solo conoce el texto que esa persona pega en los comentarios. Todo el contenido se escribe en español.

## Estructura

- `deploys/deploy-NNNN.md`: un archivo por despliegue, con numeración correlativa. `deploy-0001.md` es la referencia de formato.
- `services/<servicio>.md`: qué es cada servicio de Azure, cómo se usa aquí y su documentación oficial.
- `environments/variables.sample.sh`: única plantilla versionada. Los valores reales van en `environments/<nombre>/variables.sh`, que git ignora. Su contenido se entrega como texto y se pega una vez en Cloud Shell.

## Flujo de trabajo

1. Todo cambio se guarda en `master`. No se crean otras ramas ni pull requests salvo petición expresa.
2. **No crees `deploy-NNNN+1` hasta que el usuario confirme que el anterior terminó bien.** Al confirmarlo, cambia su línea `Estado` a `CONFIRMADO` y crea el siguiente.
3. Si un deploy falla, corrige ese mismo archivo mientras esté `PENDIENTE`. Uno `CONFIRMADO` no se modifica: los cambios van en un deploy nuevo.
4. No supongas cómo está configurado un recurso. Si falta información, el deploy debe consultarla antes de cambiar nada.

## Decisiones de arquitectura

- **AKS → Storage (queues): service endpoint.** Se activa `Microsoft.Storage` en las subredes del AKS y se agregan esas subredes a las redes permitidas del storage account. No propongas private endpoint ni DNS privado salvo que el usuario lo pida.
- Para esto el storage account necesita `publicNetworkAccess` activo; el acceso se limita por subred. No cambies su acción por defecto a `Deny` sin que el usuario lo pida: puede cortar a otros clientes.
- `az network vnet subnet update --service-endpoints` **reemplaza** la lista de servicios de la subred. Para activar uno sin quitar los demás usa `--add serviceEndpoints service=<servicio>`.

## Reglas de un deploy

**Dos reglas que se cumplen siempre**
- **Nunca se guarda ningún archivo en Cloud Shell**, ni a mano ni desde un comando: nada de `>`, `>>`, `tee`, `cat > archivo`, `--output-file`, descargas ni archivos temporales. Lo que deba recordarse va en variables de la sesión. Si un comando necesita un YAML o JSON, pásalo en línea o por la entrada estándar (`kubectl apply -f - <<'FIN'`).
- **Un paso lee o escribe, nunca las dos cosas.** Tampoco se mezclan en un mismo comando (`show ... || update ...`, `update --ids $(az ... show ...)`). El orden es siempre: un paso de lectura que muestra el estado actual y guarda en una variable lo que falta cambiar; un paso de escritura que solo cambia lo que dice esa variable; y otro paso de lectura que comprueba el resultado.

**Pasos**
- Solo hay dos niveles: pasos y subpasos. No uses fases, sub-subpasos ni otras listas numeradas; lo que no sea una acción va como texto o viñetas.
- Los pasos se titulan en negrita `## **PASO 1: Título**`, `## **PASO 2: Título**`…
- Los subpasos empiezan con una letra y su título en negrita, `**A. Título.** Explicación`, sin viñeta. Las letras vuelven a empezar en `A` en cada paso.
- Un paso es una acción pequeña y toca como máximo un componente; más de uno solo si es inevitable, explicando por qué.
- **Termina un componente antes de empezar el siguiente.** Agrupa sus pasos seguidos (consultar, cambiar, comprobar) y no intercales pasos de otro. Empieza por el que los demás necesitan: primero se deja listo el AKS y sus subredes, después el storage account. Explica ese orden al inicio del deploy.
- Cada paso indica: qué se hace y por qué, el componente con enlace a su archivo en `services/` y si modifica algo o es solo lectura.
- **Cada subpaso es una sola instrucción**, con su propio bloque. Lleva: explicación detallada del comando y sus opciones, el bloque, **Debe salir** (el resultado esperado) y **Copiar en los comentarios como** `3.A` (número del paso y letra).
- Un paso de escritura debe poder repetirse sin daño: si se repite toda la secuencia, la lectura previa ya no encuentra nada pendiente.
- La reversión va al final, bajo `## Cómo revertir`, como `## **REVERTIR 1: Título**`, `## **REVERTIR 2: Título**`…, del último cambio al primero y con códigos `R1.A`. También separa lectura y escritura. Indica que solo se hace si se lo piden y cuándo no debe usarse.

**Quien ejecuta**
- **Solo puede copiar, pegar y presionar Enter en Cloud Shell.** No tiene acceso a los archivos de esa máquina: nunca le pidas subir, descargar, abrir ni editar un archivo, ni usar `code`, `nano` o `vim`.
- Todo el deploy se ejecuta en **la misma sesión de terminal**. Las variables se declaran una sola vez, en el PASO 1, y lo que deba recordarse entre pasos va en variables de la sesión (`A_AKS_001_SUBNETS`, `A_AKS_001_SUBNETS_PENDING`).
- No des nada por sabido: indica dónde hacer clic, qué pegar, qué debe verse y qué hacer si sale `ERROR`. No le pidas interpretar ni editar comandos. Su única decisión es comparar con **Debe salir**: si no coincide o aparece `ERROR`, lo pega en los comentarios y se detiene.
- No menciones que existen varios ambientes ni sus nombres. Para esa persona solo existe el bloque de variables que recibió como texto y que pega en el PASO 1. Lo que cambie entre ambientes va en una variable.

**Devolver información**
- Quien ejecuta copia el resultado de **cada instrucción, una por una**, y lo pega en los comentarios con su código. No acumules resultados ni prepares un reporte final, salvo que el usuario lo pida.
- **Deja que Azure CLI imprima su propio resultado**, en su formato por defecto. No uses `echo` para títulos, separadores, `OK`/`ERROR` ni para repetir valores; solo si no hay otra forma de mostrar un dato imprescindible.
- Si una instrucción no devuelve nada (`export`, una asignación `X=$(...)`, un `az ... delete`), dilo en su subpaso, y la instrucción siguiente muestra lo que se hizo: `declare -p VARIABLE` si fue una variable; si fue un cambio en Azure, el paso de lectura que sigue.
- Elige con `--query` solo los datos útiles, con nombres claros en español: así el resultado se entiende solo y hay menos que copiar. No uses `--output none` ni `2>/dev/null`.
- Nunca pidas capturas ni archivos adjuntos, y nunca imprimas claves, cadenas de conexión ni tokens.

**Bloques Bash**
- Escribe los comandos de la forma más simple posible, una opción por línea. Usa `for` solo cuando la cantidad de elementos no se conoce de antemano. Evita funciones, condicionales y scripts.
- No uses `exit`: cerraría la sesión.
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
