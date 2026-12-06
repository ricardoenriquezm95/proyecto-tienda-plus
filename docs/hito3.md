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

**Declarativo:** el código describe cómo debe quedar la infraestructura, y Terraform decide los pasos para conseguirlo. Por eso, si se aplica dos veces seguidas, la segunda vez no cambia nada:

<!-- Pega aquí docs/logs/06-plan-idempotencia.txt -->
```
No changes. Your infrastructure matches the configuration.
```

## 2. Estado remoto y secretos

**Estado remoto:** el estado de Terraform se guarda en Azure Storage (creado en [`infra/bootstrap`](../infra/bootstrap)), no en el ordenador. Está protegido así:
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

El patrón Reconciler compara el **estado deseado** (el código) con el **estado real** (lo que hay en Azure) y corrige las diferencias.

### Paso 1: Estado deseado
```bash
terraform apply
```
![Apply inicial](img/hito3/05-apply-ok.png)
![Escalado original: mínimo 0, máximo 1](img/hito3/07-container-app.png)

### Paso 2: Cambio manual (drift)
En el Portal de Azure cambié a mano las réplicas de la app: el **mínimo pasó de 0 a 2** y el **máximo de 1 a 3**.

![Cambio manual en el portal](img/hito3/10-drift-portal.png)

### Paso 3: Terraform detecta la diferencia
```bash
terraform plan
```
<!-- Pega aquí docs/logs/11-plan-drift.txt -->
```
```
Terraform muestra exactamente qué ha cambiado (`min_replicas` y `max_replicas`) y propone volver a los valores del código.

![Plan con la diferencia](img/hito3/11-plan-drift.png)

### Paso 4: Terraform lo corrige
```bash
terraform apply
```
<!-- Pega aquí docs/logs/12-apply-reconcile.txt -->
```
```
![Apply de corrección](img/hito3/12-apply-reconcile.png)
![Portal restaurado: mínimo 0, máximo 1](img/hito3/13-portal-restaurado.png)
![Sin cambios pendientes](img/hito3/14-no-changes.png)

**Conclusión:** cualquier cambio manual se detecta y se revierte, porque el código es la única fuente de verdad. A diferencia de Kubernetes, Terraform no revisa la infraestructura de forma continua: solo lo hace cuando se ejecuta `plan` o `apply`.

## 4. Destrucción de la infraestructura

Al terminar se borra todo para no generar gastos:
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
