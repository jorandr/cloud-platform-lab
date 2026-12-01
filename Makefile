.PHONY: up down

# Levanta la capa efímera (ECS Fargate + ALB) al empezar la sesión
up:
	@echo "TODO: terraform -chdir=terraform/20-ephemeral apply"

# Destruye la capa efímera al acabar la sesión
down:
	@echo "TODO: terraform -chdir=terraform/20-ephemeral destroy"
