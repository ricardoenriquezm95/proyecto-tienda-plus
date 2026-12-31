# Hito 4: Despliegue Continuo, Reconciliación y Seguridad

**Aplicación en vivo:** [https://ca-tienda-plus.ambitiousglacier-78079cf1.westeurope.azurecontainerapps.io/api/v1/products/list](https://ca-tienda-plus.ambitiousglacier-78079cf1.westeurope.azurecontainerapps.io/api/v1/products/list)

## 1. Despliegue Continuo
Pipeline: [`cd.yml`](../.github/workflows/cd.yml)

`CI correcta en main` -> `audit` (detecta drift) -> `deploy` (Rolling Update)

- **Activación automática:** el workflow se lanza cuando la CI termina bien en `main`.
- **Imágenes:** se descargan de GitHub Container Registry con la etiqueta `sha-<commit>`, que identifica la versión desplegada.
- **Rolling Update:** cada despliegue crea una revisión nueva en Container Apps. La anterior sigue atendiendo el tráfico hasta que la nueva supera su sonda.

![CD en verde](img/hito4/01-cd-ok.png)
![Revisiones](img/hito4/02-revisiones.png)
![Aplicación en vivo](img/hito4/03-app-en-vivo.png)

**Cambios en la infraestructura del Hito 3:** la imagen de ejemplo se sustituye por las tres imágenes del Hito 2, y Azure Files por Azure SQL, que es la persistencia que usa la aplicación.

**Database per Service:** cada microservicio tiene su propia base de datos, tanto en local como en la nube. `orders-service` no accede a la base del catálogo: pide los datos a `catalog-service` por su API.

| Microservicio | En local (Docker Compose) | En Azure |
|---|---|---|
| `catalog-service` | Contenedor SQL Server propio | Servidor Azure SQL propio con `catalog_db` |
| `orders-service` | Contenedor SQL Server propio | Servidor Azure SQL propio con `orders_db` |

## 2. Auditoría del Reconciler
Antes de desplegar, el job `audit` ejecuta `terraform plan -detailed-exitcode`:

| Código | Significado | Resultado |
|---|---|---|
| 0 | Sin diferencias | Se despliega |
| 1 | Error | Se detiene |
| 2 | Drift | Se detiene |

La versión de la imagen la gestiona `cd.yml`, por lo que Terraform ignora ese campo (`ignore_changes`). El resto de la configuración sí se audita.

**1. Cambio manual en el portal:** réplicas máximas de 2 a 5.
![Cambio manual](img/hito4/04-drift-portal.png)

**2. El pipeline detecta el drift y no despliega.**
![Pipeline detenido](img/hito4/05-cd-drift.png)

**3. Reconciliación con `terraform apply`.**
![Reconciliación](img/hito4/06-apply-reconcile.png)

## 3. Seguridad

### Modelo de Responsabilidad Compartida

| Responsable | Qué protege |
|---|---|
| Microsoft | Centros de datos, hardware, sistema operativo y parches de Container Apps y Azure SQL |
| Alumno | Código e imágenes, permisos, secretos, configuración de red, datos y región |

### Secretos
Las contraseñas y los tokens están en GitHub Secrets y llegan a las apps como secretos de Container Apps. GitHub se autentica en Azure con OIDC, un token temporal, así que no hay ninguna contraseña de Azure guardada. No existen claves SSH porque no hay máquinas virtuales.

![GitHub Secrets](img/hito4/08-github-secrets.png)

### Mínimo privilegio
La identidad de GitHub Actions ([`modules/identity`](../infra/modules/identity/main.tf)) solo puede:
1. Leer el grupo de recursos.
2. Actualizar las Container Apps.
3. Leer el estado de Terraform, sin modificarlo.

No puede crear ni borrar bases de datos, cambiar la red ni conceder permisos.

![Roles asignados](img/hito4/07-iam.png)

## 4. Cumplimiento del RGPD
El dato personal que se trata es el correo del cliente, guardado en `orders_db`. Las regiones se fijan de forma explícita en [`production.auto.tfvars`](../infra/production.auto.tfvars) y las dos están en la Unión Europea:

| Recurso | Región |
|---|---|
| Aplicaciones | West Europe (Países Bajos) |
| Bases de datos y sus copias de seguridad | Spain Central (Madrid) |

Las bases de datos están en Madrid porque Azure no permitía crearlas en West Europe con esta suscripción.

![Región de los recursos](img/hito4/09-region-ue.png)
