# GKE DevOps Lab (4 horas)

Docker → Terraform → GKE → Helm → GitHub Actions → Argo CD (GitOps)

```
app/            App Node.js + Dockerfile
infra/          Terraform: GKE zonal (1 nodo Spot) + Artifact Registry
charts/hello/   Chart de Helm (values.yaml + values-qa.yaml)
argocd/         Application de Argo CD
.github/        Workflow de CI
```

## 0. Setup (20 min)
1. Crea un proyecto en console.cloud.google.com (cuenta nueva = $300 de crédito).
2. Billing → Budgets → alerta en $10.
3. Instala: gcloud, terraform, kubectl (`gcloud components install kubectl gke-gcloud-auth-plugin`), helm y Docker Desktop.
4. `gcloud auth login` y `gcloud auth application-default login`

## 1. Terraform (40 min, ~10 min de espera)
```powershell
cd infra
copy terraform.tfvars.example terraform.tfvars   # pon tu project_id
terraform init
terraform plan
terraform apply
# corre el comando que imprime el output get_credentials
kubectl get nodes
```

## 2. Docker (30 min)
```powershell
gcloud auth configure-docker us-central1-docker.pkg.dev
docker build -t us-central1-docker.pkg.dev/PROJECT/apps/hello:v1 app
docker run -p 8080:8080 us-central1-docker.pkg.dev/PROJECT/apps/hello:v1   # prueba en localhost:8080
docker push us-central1-docker.pkg.dev/PROJECT/apps/hello:v1
```

## 3. Helm a mano (45 min)
Edita `image.repository` en `charts/hello/values.yaml` con tu PROJECT.
```powershell
helm template hello charts/hello -f charts/hello/values-qa.yaml --set image.tag=v1   # ver el YAML generado
helm upgrade --install hello charts/hello -n manual --create-namespace -f charts/hello/values-qa.yaml --set image.tag=v1
kubectl get pods,svc -n manual      # espera la EXTERNAL-IP y ábrela
helm history hello -n manual
helm uninstall hello -n manual      # limpia antes de pasar a Argo CD
```

## 4. GitHub Actions + Argo CD (60 min)
1. Crea un service account con los roles `Artifact Registry Writer`, descarga su llave JSON y **no la subas al repo**.
2. En el repo de GitHub, en Settings → Secrets, crea `GCP_PROJECT_ID` y `GCP_SA_KEY` (con el contenido del JSON).
3. Pon tu usuario en `argocd/application.yaml` y haz push de todo a `main` (el repo debe ser público, o tendrás que darle credenciales a Argo CD).
4. Instala Argo CD:
```powershell
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl port-forward svc/argocd-server -n argocd 8081:443
# usuario: admin. Password:
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}"
# (está en base64: decodifícalo)
kubectl apply -f argocd/application.yaml
```
5. Cambia el mensaje en `app/server.js` y haz push. Actions construye la imagen y hace commit del tag, y Argo CD despliega en el namespace `qa`.

## 5. Ejercicios de entrevista (30 min)
- **Rollback**: en la UI de Argo CD, History → Rollback (o `git revert` del commit del tag: así se hace "de verdad" en GitOps).
- **Drift**: `kubectl scale deploy hello-qa -n qa --replicas=5` y mira cómo selfHeal lo regresa a 2.
- Rompe el readinessProbe (cambia el path) y observa que el rolling update no tumba la versión vieja.

## 6. Limpieza (obligatoria)
```powershell
cd infra
terraform destroy
```
Revisa que no queden Load Balancers ni discos en la consola.

## Preguntas típicas
- **Push vs pull CD**: el pipeline hace `kubectl apply` (push), o Argo CD jala desde Git (pull). Pull no expone credenciales del clúster en CI, Git queda como fuente de verdad y se detecta el drift.
- **Terraform state**: qué es, por qué va en un backend remoto con locking, `plan` vs `apply`, `import`.
- **Helm**: chart, values, release, `upgrade --install`, `rollback`, `template`.
- **GKE Autopilot vs Standard**: en Autopilot Google maneja los nodos y pagas por pod. En Standard tú controlas los node pools.
- **Seguridad**: Workload Identity (en el pod) y Workload Identity Federation (en CI) en lugar de llaves, imágenes sin root, image scanning, RBAC.
- **Estrategias**: rolling, blue/green, canary (Argo Rollouts).
