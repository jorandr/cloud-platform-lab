.PHONY: render logs

# Lanza a mano una tarea de render en Fargate (VIDEO = carpeta de tomas en uploads/)
render:
	@echo "TODO: aws ecs run-task ... para VIDEO=$(VIDEO)"

# Muestra los logs del último render
logs:
	@echo "TODO: aws logs tail /ecs/render --since 1h"
