# Hito 3: Infraestructura como Código y patrón Reconciler

**Nube:** Microsoft Azure · **Herramienta:** Terraform · **Cómputo:** Azure Container Apps

## 1. Infraestructura

El código está en [`infra/`](../infra) y se divide en tres módulos:

| Módulo | Qué crea |
|---|---|
| [`network`](../infra/modules/network) | Red virtual (VNet), una subred pública para la app y otra privada, tablas de rutas y grupos de seguridad (NSG) |
| [`compute`](../infra/modules/compute) | El entorno de Container Apps y la aplicación en contenedor |
| [`persistence`](../infra/modules/persistence) | Una cuenta de almacenamiento con Azure Files, montada en `/data` |

**Seguridad de la red (mínimo privilegio):**
- **App:** solo acepta tráfico web (puertos 80 y 443). Todo lo demás está bloqueado.
- **Subred privada:** solo acepta conexiones desde la app y no tiene salida a Internet.

**Declarativo e idempotente:** el código describe cómo debe quedar la infraestructura (el **estado esperado**), y Terraform decide los pasos para conseguirlo. Por eso cumple la **idempotencia**: repetir el mismo procedimiento da el mismo resultado, y si se aplica dos veces seguidas la segunda vez no cambia nada. Este `plan` sin cambios es también una **auditoría**: el reconciliador comprueba que la representación de la infraestructura es exacta y, como no hay diferencias, no hace nada.

<!-- Pega aquí docs/logs/06-plan-idempotencia.txt -->
```
No changes. Your infrastructure matches the configuration.
```

## 2. Estado remoto y secretos

**Almacén de estados (*state store*):** el fichero `terraform.tfstate` es la representación auditada del mundo que usa Terraform. Se guarda de forma remota en Azure Storage (creado en [`infra/bootstrap`](../infra/bootstrap)), no en el ordenador. Está protegido así:
- **Versionado:** se pueden recuperar versiones anteriores.
- **Sin acceso público** y cifrado.
- **Bloqueo:** si alguien ejecuta Terraform mientras otro lo está usando, se rechaza.

![Estado en Azure](img/hito3/02-tfstate-blob.png)

Prueba del bloqueo, con dos terminales a la vez:

![Error de bloqueo](img/hito3/03-lock-error.png)

**Secretos:**
- **Inicio de sesión:** se hace con `az login`, así que no hay contraseñas ni claves en el código.
- **Archivos fuera de Git:** `terraform.tfvars` y `backend.hcl` están excluidos en el `.gitignore`. Al repositorio solo se suben sus plantillas `.example`.

## 3. Experimento del patrón Reconciler

El patrón Reconciler trabaja con dos representaciones de la infraestructura: el **estado esperado** (lo declarado en el código) y el **estado real** (lo que existe en Azure). Su objetivo es que el estado real coincida con el esperado. Terraform implementa los métodos del patrón así:

| Método del Reconciler | En Terraform | En este experimento |
|---|---|---|
| `GetExpected()` | Ficheros `.tf` y `.tfvars` | Código con mínimo 0 y máximo 1 réplicas (paso 1) |
| `GetActual()` | Fase de *refresh*: consulta en tiempo real a la API de Azure | `terraform plan` lee las réplicas reales: mínimo 2 y máximo 3 (paso 3) |
| `Reconcile()` | `terraform plan` (grafo y diferencias) + `terraform apply` (ejecución) | Detecta la diferencia y la corrige (pasos 3 y 4) |
| `Destroy()` | `terraform destroy` (recorre el grafo de dependencias en orden inverso) | Sección 4 |

### Paso 1: Estado esperado (`GetExpected()`)
```bash
terraform apply
```
![Apply inicial](img/hito3/05-apply-ok.png)
![Escalado original: mínimo 0, máximo 1](img/hito3/07-container-app.png)

### Paso 2: Cambio manual en el estado real (drift)
En el Portal de Azure cambié a mano las réplicas de la app: el **mínimo pasó de 0 a 2** y el **máximo de 1 a 3**.

![Cambio manual en el portal](img/hito3/10-drift-portal.png)

### Paso 3: Observación (`GetActual()` y comparación)
```bash
terraform plan
```
<!-- Pega aquí docs/logs/11-plan-drift.txt -->
```
```
Terraform consulta la API de Azure (`GetActual()`), compara el estado real con el esperado y muestra exactamente qué ha cambiado (`min_replicas` y `max_replicas`): a la izquierda el valor real y a la derecha el esperado.

![Plan con la diferencia](img/hito3/11-plan-drift.png)

### Paso 4: Reconciliación (`Reconcile()`)
```bash
terraform apply
```
<!-- Pega aquí docs/logs/12-apply-reconcile.txt -->
```
```
![Apply de corrección](img/hito3/12-apply-reconcile.png)
![Portal restaurado: mínimo 0, máximo 1](img/hito3/13-portal-restaurado.png)
![Sin cambios pendientes](img/hito3/14-no-changes.png)

**Conclusión:**
- **Regla 4 del patrón:** el estado real vuelve a coincidir con el esperado. El `plan` final sin cambios lo verifica: el usuario obtiene exactamente lo que se pretendía o un error.
- **Auditoría:** cada reconciliación es implícitamente una auditoría. Si nada ha cambiado no hace nada, y si algo ha cambiado lo corrige.
- **Diferencia con un controlador:** Kubernetes ejecuta el patrón en un bucle de control continuo (*control loop*). Terraform solo lo ejecuta cuando se lanza `plan` o `apply`. Para convertirlo en un controlador bastaría con ejecutar `terraform plan` de forma periódica, que es lo que se hará en el Hito 4 dentro del pipeline de CI/CD.

## 4. Destrucción de la infraestructura (`Destroy()`)

Al terminar se destruye toda la infraestructura para no generar gastos. Terraform recorre el grafo de dependencias en orden inverso: primero la aplicación y por último la red.
```bash
terraform destroy
```
<!-- Pega aquí docs/logs/14-destroy.txt -->
```
Destroy complete! Resources: XX destroyed.
```
![Destroy](img/hito3/15-destroy-ok.png)
![Portal vacío](img/hito3/16-portal-vacio.png)

Solo se conserva el almacenamiento del estado de Terraform, que se reutilizará en los siguientes hitos y apenas tiene coste.
