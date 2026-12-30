# Hito 4: Despliegue Continuo, Reconciliación y Seguridad

**Aplicación en vivo:** [https://ca-tienda-plus.ambitiousglacier-78079cf1.westeurope.azurecontainerapps.io/api/v1/products/list](https://ca-tienda-plus.ambitiousglacier-78079cf1.westeurope.azurecontainerapps.io/api/v1/products/list)

## 1. Despliegue Continuo
Pipeline: [`cd.yml`](../.github/workflows/cd.yml)

`CI correcta en main` → `audit` (detecta drift) → `deploy` (Rolling Update)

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
