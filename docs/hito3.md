# Hito 3: Infraestructura como Código y patrón Reconciler

**Nube:** Microsoft Azure  
**Herramienta:** Terraform  
**Cómputo:** Azure Container Apps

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

**Declarativo e idempotente:** el código describe cómo debe quedar la infraestructura y Terraform decide los pasos para conseguirlo. 

```

No changes. Your infrastructure matches the configuration.

Terraform has compared your real infrastructure against your configuration
and found no differences, so no changes are needed.
```

## 2. Estado remoto y secretos

**Almacén de estados (*state store*):** el fichero `terraform.tfstate` es la representación auditada que usa Terraform. Se guarda de forma remota en Azure Storage (creado en [`infra/bootstrap`](../infra/bootstrap)), no en el ordenador. Está protegido así:
- **Versionado:** se pueden recuperar versiones anteriores.
- **Sin acceso público** y cifrado.
- **Bloqueo:** si alguien ejecuta Terraform mientras otro lo está usando, se rechaza.

![Estado en Azure](img/hito3/02-tfstate-blob.png)

Prueba del bloqueo, con dos terminales a la vez:

![Error de bloqueo](img/hito3/03-lock-error.png)

**Secretos:**
- **Inicio de sesión:** se hace con `az login`.
- **Archivos fuera de Git.** 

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
En el Portal de Azure cambié a mano las réplicas de la app: el mínimo pasó de 0 a 2 y el máximo de 1 a 3.

![Cambio manual en el portal](img/hito3/10-drift-portal.png)

### Paso 3: Observación (`GetActual()` y comparación)
```bash
terraform plan
```

```

Terraform used the selected providers to generate the following execution
plan. Resource actions are indicated with the following symbols:
  ~ update in-place

Terraform will perform the following actions:

  # module.compute.azurerm_container_app.app will be updated in-place
  ~ resource "azurerm_container_app" "app" {
        id                            = "/subscriptions/<SUBSCRIPTION_ID>/resourceGroups/rg-tienda-plus/providers/Microsoft.App/containerApps/ca-tienda-plus"
        name                          = "ca-tienda-plus"
        tags                          = {
            "hito"      = "3"
            "managedBy" = "terraform"
            "project"   = "tienda-plus"
        }
        # (10 unchanged attributes hidden)

      ~ template {
          ~ max_replicas                     = 3 -> 1
          ~ min_replicas                     = 2 -> 0
            # (4 unchanged attributes hidden)

          - http_scale_rule {
              - concurrent_requests = "10" -> null
              - name                = "http-scaler" -> null
            }

            # (2 unchanged blocks hidden)
        }

        # (1 unchanged block hidden)
    }

Plan: 0 to add, 1 to change, 0 to destroy.

─────────────────────────────────────────────────────────────────────────────

Note: You didn't use the -out option to save this plan, so Terraform can't
guarantee to take exactly these actions if you run "terraform apply" now.
```
Terraform consulta la API de Azure (`GetActual()`), compara el estado real con el esperado y muestra exactamente qué ha cambiado (`min_replicas` y `max_replicas`).

![Plan con la diferencia](img/hito3/11-plan-drift.png)

### Paso 4: Reconciliación (`Reconcile()`)
```bash
terraform apply
```

```

Terraform used the selected providers to generate the following execution
plan. Resource actions are indicated with the following symbols:
  ~ update in-place

Terraform will perform the following actions:

  # module.compute.azurerm_container_app.app will be updated in-place
  ~ resource "azurerm_container_app" "app" {
        id                            = "/subscriptions/<SUBSCRIPTION_ID>/resourceGroups/rg-tienda-plus/providers/Microsoft.App/containerApps/ca-tienda-plus"
        name                          = "ca-tienda-plus"
        tags                          = {
            "hito"      = "3"
            "managedBy" = "terraform"
            "project"   = "tienda-plus"
        }
        # (10 unchanged attributes hidden)

      ~ template {
          ~ max_replicas                     = 3 -> 1
          ~ min_replicas                     = 2 -> 0
            # (4 unchanged attributes hidden)

          - http_scale_rule {
              - concurrent_requests = "10" -> null
              - name                = "http-scaler" -> null
            }

            # (2 unchanged blocks hidden)
        }

        # (1 unchanged block hidden)
    }

Plan: 0 to add, 1 to change, 0 to destroy.

Do you want to perform these actions?
  Terraform will perform the actions described above.
  Only 'yes' will be accepted to approve.

  Enter a value: 
module.compute.azurerm_container_app.app: Modifying... [id=/subscriptions/<SUBSCRIPTION_ID>/resourceGroups/rg-tienda-plus/providers/Microsoft.App/containerApps/ca-tienda-plus]
module.compute.azurerm_container_app.app: Modifications complete after 19s [id=/subscriptions/<SUBSCRIPTION_ID>/resourceGroups/rg-tienda-plus/providers/Microsoft.App/containerApps/ca-tienda-plus]

Apply complete! Resources: 0 added, 1 changed, 0 destroyed.

Outputs:

aca_subnet_id = "/subscriptions/<SUBSCRIPTION_ID>/resourceGroups/rg-tienda-plus/providers/Microsoft.Network/virtualNetworks/vnet-tienda-plus/subnets/snet-aca-public"
app_url = "https://ca-tienda-plus.blacksand-7fa89baf.westeurope.azurecontainerapps.io"
container_app_environment_id = "/subscriptions/<SUBSCRIPTION_ID>/resourceGroups/rg-tienda-plus/providers/Microsoft.App/managedEnvironments/cae-tienda-plus"
container_app_name = "ca-tienda-plus"
private_subnet_id = "/subscriptions/<SUBSCRIPTION_ID>/resourceGroups/rg-tienda-plus/providers/Microsoft.Network/virtualNetworks/vnet-tienda-plus/subnets/snet-private-data"
resource_group = "rg-tienda-plus"
storage_account_name = "sttiendaplustzs8hk"
vnet_id = "/subscriptions/<SUBSCRIPTION_ID>/resourceGroups/rg-tienda-plus/providers/Microsoft.Network/virtualNetworks/vnet-tienda-plus"
```
![Apply de corrección](img/hito3/12-apply-reconcile.png)
![Portal restaurado: mínimo 0, máximo 1](img/hito3/13-portal-restaurado.png)
![Sin cambios pendientes](img/hito3/14-no-changes.png)


## 4. Destrucción de la infraestructura (`Destroy()`)

Al terminar se destruye toda la infraestructura para no generar gastos. Terraform recorre el grafo de dependencias en orden inverso: primero la aplicación y por último la red.
```bash
terraform destroy
```

```
Plan: 0 to add, 0 to change, 18 to destroy.
module.network.azurerm_subnet_route_table_association.private: Destruction complete after 5s
module.network.azurerm_subnet_network_security_group_association.private: Destruction complete after 9s
module.compute.azurerm_container_app.app: Destruction complete after 11s
module.compute.azurerm_container_app_environment_storage.data: Destruction complete after 2s
module.persistence.azurerm_storage_share.data: Destruction complete after 0s
module.network.azurerm_route_table.private: Destruction complete after 10s
module.persistence.azurerm_storage_account.data: Destruction complete after 5s
module.persistence.random_string.suffix: Destruction complete after 0s
module.network.azurerm_network_security_group.private: Destruction complete after 10s
module.network.azurerm_subnet.private: Destruction complete after 10s
module.compute.azurerm_container_app_environment.this: Destruction complete after 25m22s
module.network.azurerm_subnet_network_security_group_association.aca: Destruction complete after 4s
module.network.azurerm_subnet_route_table_association.aca: Destruction complete after 8s
module.network.azurerm_network_security_group.aca: Destruction complete after 11s
module.network.azurerm_route_table.public: Destruction complete after 11s
module.network.azurerm_subnet.aca: Destruction complete after 11s
module.network.azurerm_virtual_network.this: Destruction complete after 11s
azurerm_resource_group.main: Destruction complete after 21s
Destroy complete! Resources: 18 destroyed.
```

[Log completo del destroy](logs/14-destroy.txt)

![Destroy](img/hito3/15-destroy-ok.png)
![Portal vacío](img/hito3/16-portal-vacio.png)

Solo se conserva `rg-tienda-plus-tfstate` (el almacén de estados, que se reutilizará en los siguientes hitos). El grupo `NetworkWatcherRG` lo crea Azure automáticamente al crear una VNet; no forma parte del código de Terraform y no genera costes.
