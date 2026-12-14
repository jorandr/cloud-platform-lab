# Atajos del laboratorio. Antes de usarlos: aws login --profile lab
#
#   make image                   construye la imagen de render y la sube a ECR
#   make upload VIDEO=facturas   sube las tomas de un reel al bucket uploads
#   make render VIDEO=facturas   lanza el render en Fargate y espera a que acabe
#   make logs                    sigue los logs del render en directo
#   make download VIDEO=facturas baja el reel terminado para revisarlo
#   make status                  comprueba que no queda ninguna tarea corriendo

PROFILE  ?= lab
TEMPLATE ?= $(HOME)/Proyectos/contenido
REELS    ?= $(TEMPLATE)/public/reels
# FARGATE_SPOT sale más barato, pero AWS puede interrumpir la tarea
CAPACITY ?= FARGATE
TF        = terraform -chdir=terraform

export AWS_PROFILE := $(PROFILE)

# El backend S3 de Terraform no lee las sesiones de aws login:
# cada receta exporta credenciales temporales antes de leer los outputs.
CREDS = eval "$$(aws configure export-credentials --profile $(PROFILE) --format env)"

.PHONY: help image upload render logs download status check-video

help:
	@sed -n '3,8p' Makefile | sed 's/^# //'

check-video:
	@test -n "$(VIDEO)" || { echo "Falta VIDEO: make $(MAKECMDGOALS) VIDEO=<carpeta>"; exit 1; }

# Sin provenance ni SBOM: Docker no crea un índice con notas y la etiqueta
# inmutable apunta a la imagen, no al certificado (lo que falló en B3).
image:
	@test -z "$$(git -C "$(TEMPLATE)" status --porcelain)" || { echo "La plantilla tiene cambios sin commitear: haz commit primero"; exit 1; }
	@$(CREDS); \
	tag=$$(git -C "$(TEMPLATE)" rev-parse --short=12 HEAD); \
	repo=$$($(TF)/10-platform output -raw ecr_repository_url); \
	docker build --platform linux/arm64 --provenance=false --sbom=false \
	  --build-context app="$(TEMPLATE)" -t "$$repo:$$tag" render/ && \
	aws ecr get-login-password | docker login --username AWS --password-stdin "$${repo%%/*}" && \
	docker push "$$repo:$$tag" && \
	size=$$(aws ecr describe-images --repository-name render --image-ids imageTag=$$tag --query 'imageDetails[0].imageSizeInBytes' --output text) && \
	if [ "$$size" -lt 100000000 ]; then echo "ERROR: la imagen en ECR pesa $$size bytes, no es la imagen de render"; exit 1; fi && \
	echo "Subida $$repo:$$tag ($$((size / 1048576)) MB). Si la etiqueta es nueva, cámbiala en terraform/20-render/variables.tf"

upload: check-video
	@test -d "$(REELS)/$(VIDEO)" || { echo "No existe $(REELS)/$(VIDEO)"; exit 1; }
	@$(CREDS); \
	bucket=$$($(TF)/10-platform output -raw uploads_bucket); \
	aws s3 sync "$(REELS)/$(VIDEO)/" "s3://$$bucket/$(VIDEO)/" --exclude ".DS_Store" && \
	echo "Tomas en s3://$$bucket/$(VIDEO)/ (se borran solas a los 7 días)"

# Lanza la tarea, espera a que pare y dice cuánto ha tardado y cómo ha acabado.
render: check-video
	@$(CREDS); \
	cluster=$$($(TF)/20-render output -raw cluster_name); \
	taskdef=$$($(TF)/20-render output -raw task_definition); \
	subnets=$$($(TF)/10-platform output -json public_subnet_ids | jq -r 'join(",")'); \
	sg=$$($(TF)/10-platform output -raw render_security_group_id); \
	renders=$$($(TF)/10-platform output -raw renders_bucket); \
	arn=$$(aws ecs run-task --cluster "$$cluster" --task-definition "$$taskdef" \
	  --capacity-provider-strategy capacityProvider=$(CAPACITY),weight=1 \
	  --network-configuration "awsvpcConfiguration={subnets=[$$subnets],securityGroups=[$$sg],assignPublicIp=ENABLED}" \
	  --overrides '{"containerOverrides":[{"name":"render","command":["$(VIDEO)"]}]}' \
	  --query 'tasks[0].taskArn' --output text) && \
	test "$$arn" != "None" || { echo "run-task no devolvió ninguna tarea"; exit 1; }; \
	echo "$$arn" > .last-task; \
	echo "Tarea lanzada: $${arn##*/}  (en otra terminal: make logs)"; \
	echo "Esperando a que termine..."; \
	aws ecs wait tasks-stopped --cluster "$$cluster" --tasks "$$arn"; \
	aws ecs describe-tasks --cluster "$$cluster" --tasks "$$arn" \
	  --query 'tasks[0].{inicio:startedAt,fin:stoppedAt,salida:containers[0].exitCode,motivo:stoppedReason}' --output table; \
	aws s3 ls "s3://$$renders/$(VIDEO).mp4" || echo "No hay $(VIDEO).mp4 en $$renders: mira make logs"

logs:
	@$(CREDS); \
	group=$$($(TF)/20-render output -raw log_group); \
	aws logs tail "$$group" --follow --since 30m --format short

download: check-video
	@$(CREDS); \
	renders=$$($(TF)/10-platform output -raw renders_bucket); \
	aws s3 cp "s3://$$renders/$(VIDEO).mp4" "$(TEMPLATE)/Renders/$(VIDEO)-aws.mp4" && \
	echo "Guardado en $(TEMPLATE)/Renders/$(VIDEO)-aws.mp4"

status:
	@$(CREDS); \
	cluster=$$($(TF)/20-render output -raw cluster_name); \
	n=$$(aws ecs list-tasks --cluster "$$cluster" --desired-status RUNNING --query 'length(taskArns)' --output text); \
	echo "Tareas corriendo en $$cluster: $$n"
