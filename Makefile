.PHONY: help \
        prod-clone prod-env prod-key prod-cert prod-cert-associadas prod-install prod-up prod-down \
        prod-build prod-restart prod-ps prod-logs prod-pull prod-update prod-deploy \
        prod-deploy-lar prod-deploy-restaurante prod-deploy-associadas prod-deploy-evolution prod-deploy-totem prod-totem-consumo \
        prod-migrate prod-seed-planos prod-cache prod-setup-lar prod-setup-restaurante prod-setup-associadas \
        prod-shell-lar prod-shell-restaurante prod-shell-associadas prod-shell-mysql \
        prod-horizon-restart prod-queue-restart prod-queue-restart-associadas prod-diagnose \
        dev-up dev-down dev-ps dev-logs dev-shell-lar dev-shell-restaurante dev-shell-associadas \
        backup backup-list backup-verificar backup-restore backup-cron backup-cron-remover \n        test test-reset test-coverage

PROD := docker compose -f docker-compose.prod.yml --env-file .env.prod
DEV  := docker compose

# Nome do projeto compose (= nome da pasta) — usado p/ resolver volumes nomeados
PROJECT := $(shell basename $(CURDIR))

LAR         := lar
RESTAURANTE := restaurante
ASSOCIADAS  := associadas
LAR_REPO    := https://github.com/souedudu/lar.git
REST_REPO   := https://github.com/souedudu/restaurante.git
ASSOC_REPO  := https://github.com/souedudu/associadas.git

# ─── Cores ──────────────────────────────────────────────────────────────────
C  := \033[36m   # cyan
G  := \033[32m   # green
Y  := \033[33m   # yellow
R  := \033[31m   # red
N  := \033[0m    # reset

help: ## Mostra esta ajuda
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "$(C)%-28s$(N) %s\n", $$1, $$2}'

# ═══════════════════════════════════════════════════════════════════════════
# PRODUÇÃO — instalação do zero
# ═══════════════════════════════════════════════════════════════════════════

prod-clone: ## Clona lar/, restaurante/ e associadas/ (repos separados dentro deste repo pai)
	@echo "$(Y)Clonando lar...$(N)"
	@test -d $(LAR)/.git || git clone $(LAR_REPO) $(LAR)
	@echo "$(Y)Clonando restaurante...$(N)"
	@test -d $(RESTAURANTE)/.git || git clone $(REST_REPO) $(RESTAURANTE)
	@echo "$(Y)Clonando associadas...$(N)"
	@test -d $(ASSOCIADAS)/.git || git clone $(ASSOC_REPO) $(ASSOCIADAS)
	@echo "$(G)Repos prontos.$(N)"

prod-env: ## Copia os .env.prod.example → .env.prod (não sobrescreve se já existir)
	@test -f .env.prod              || (cp .env.prod.example .env.prod             && echo "$(G)Criado .env.prod$(N)")
	@test -f $(LAR)/.env.prod       || (cp $(LAR)/.env.prod.example $(LAR)/.env.prod && echo "$(G)Criado lar/.env.prod$(N)")
	@test -f $(RESTAURANTE)/.env.prod || (cp $(RESTAURANTE)/.env.prod.example $(RESTAURANTE)/.env.prod && echo "$(G)Criado restaurante/.env.prod$(N)")
	@test -f $(ASSOCIADAS)/.env.prod || (cp $(ASSOCIADAS)/.env.prod.example $(ASSOCIADAS)/.env.prod && echo "$(G)Criado associadas/.env.prod$(N)")
	@echo "$(Y)Edite os quatro arquivos .env.prod com senhas reais antes de continuar.$(N)"
	@echo "  nano .env.prod"
	@echo "  nano lar/.env.prod"
	@echo "  nano restaurante/.env.prod"
	@echo "  nano associadas/.env.prod"

prod-key: ## Gera APP_KEY para lar, restaurante e associadas (imprime na tela — cole no .env.prod)
	@echo "$(C)--- LAR APP_KEY ---$(N)"
	@docker run --rm php:8.4-cli php -r "echo 'base64:'.base64_encode(random_bytes(32)).PHP_EOL;"
	@echo "$(C)--- RESTAURANTE APP_KEY ---$(N)"
	@docker run --rm php:8.4-cli php -r "echo 'base64:'.base64_encode(random_bytes(32)).PHP_EOL;"
	@echo "$(C)--- ASSOCIADAS APP_KEY ---$(N)"
	@docker run --rm php:8.4-cli php -r "echo 'base64:'.base64_encode(random_bytes(32)).PHP_EOL;"
	@echo "$(Y)Cole cada valor em APP_KEY= do respectivo .env.prod$(N)"

prod-cert: ## Emite certificado TLS via Certbot (Let's Encrypt) para o domínio do lar
	@echo "$(Y)Confirme que o DNS xn--larpadronizao-7eb3d.com.br aponta para este IP antes de continuar.$(N)"
	@echo "$(Y)A porta 80 NÃO pode estar em uso (pare o nginx se já subiu): make prod-down$(N)"
	@read -p "Continuar? [s/N] " ok; [ "$$ok" = "s" ] || exit 1
	@PROJECT=$$(basename $$(pwd)) && \
	docker volume create $${PROJECT}_certbot_certs >/dev/null && \
	docker volume create $${PROJECT}_certbot_www   >/dev/null && \
	docker run --rm \
		-p 80:80 \
		-v $${PROJECT}_certbot_certs:/etc/letsencrypt \
		-v $${PROJECT}_certbot_www:/var/www/certbot \
		certbot/certbot:latest \
		certonly --standalone --agree-tos --no-eff-email --non-interactive \
		--email $$(grep LAR_CERTBOT_EMAIL .env.prod | cut -d= -f2) \
		-d xn--larpadronizao-7eb3d.com.br \
		-d www.xn--larpadronizao-7eb3d.com.br

prod-cert-associadas: ## Emite certificado TLS via Certbot (Let's Encrypt) para o domínio do associadas
	@echo "$(Y)Confirme que o DNS lobascomproposito.com.br aponta para este IP antes de continuar.$(N)"
	@echo "$(Y)A porta 80 NÃO pode estar em uso (pare o nginx se já subiu): make prod-down$(N)"
	@read -p "Continuar? [s/N] " ok; [ "$$ok" = "s" ] || exit 1
	@PROJECT=$$(basename $$(pwd)) && \
	docker volume create $${PROJECT}_certbot_certs >/dev/null && \
	docker volume create $${PROJECT}_certbot_www   >/dev/null && \
	docker run --rm \
		-p 80:80 \
		-v $${PROJECT}_certbot_certs:/etc/letsencrypt \
		-v $${PROJECT}_certbot_www:/var/www/certbot \
		certbot/certbot:latest \
		certonly --standalone --agree-tos --no-eff-email --non-interactive \
		--email $$(grep ASSOCIADAS_CERTBOT_EMAIL .env.prod | cut -d= -f2) \
		-d lobascomproposito.com.br \
		-d www.lobascomproposito.com.br

prod-db-up: ## Sobe apenas MySQL e Redis (usado antes do primeiro build)
	$(PROD) up -d mysql redis
	@echo "$(Y)Aguardando MySQL ficar pronto...$(N)"
	@until $(PROD) exec mysql mysqladmin ping -uroot -p$$(grep MYSQL_ROOT_PASSWORD .env.prod | cut -d= -f2) --silent 2>/dev/null; do sleep 3; done
	@echo "$(G)MySQL pronto.$(N)"

prod-build: ## Builda (ou rebuilda) todas as imagens
	$(PROD) build --no-cache

prod-up: ## Sobe toda a stack em produção
	$(PROD) up -d

prod-setup-lar: ## Migrations, storage:link e caches do lar
	$(PROD) exec lar_app php artisan migrate --force
	$(PROD) exec lar_app php artisan storage:link
	$(PROD) exec lar_app php artisan config:cache
	$(PROD) exec lar_app php artisan route:cache
	$(PROD) exec lar_app php artisan view:cache
	@echo "$(G)Lar configurado.$(N)"

prod-setup-restaurante: ## Migrations, storage:link, caches e horizon do restaurante
	$(PROD) exec restaurante_app php artisan migrate --force
	$(PROD) exec restaurante_app php artisan storage:link
	$(PROD) exec restaurante_app php artisan config:cache
	$(PROD) exec restaurante_app php artisan route:cache
	$(PROD) exec restaurante_app php artisan view:cache
	$(PROD) exec restaurante_app php artisan horizon:install
	@echo "$(G)Restaurante configurado.$(N)"

prod-setup-associadas: ## Migrations, storage:link e caches do associadas
	$(PROD) exec associadas_app php artisan migrate --force
	$(PROD) exec associadas_app php artisan storage:link
	$(PROD) exec associadas_app php artisan config:cache
	$(PROD) exec associadas_app php artisan route:cache
	$(PROD) exec associadas_app php artisan view:cache
	@echo "$(G)Associadas configurado.$(N)"

prod-install: prod-clone prod-env prod-key prod-db-up prod-cert prod-cert-associadas prod-up prod-setup-lar prod-setup-restaurante prod-setup-associadas ## Instalação completa do zero
	@echo ""
	@echo "$(G)════════════════════════════════════════$(N)"
	@echo "$(G) Stack em produção — instalação concluída$(N)"
	@echo "$(G)════════════════════════════════════════$(N)"
	@echo " Lar:         https://xn--larpadronizao-7eb3d.com.br"
	@echo " Restaurante: http://demo.143.95.213.17.sslip.io"
	@echo " Associadas:  https://lobascomproposito.com.br"
	@$(MAKE) prod-ps

# ─── Tenant inicial do restaurante ─────────────────────────────────────────
prod-tenant: ## Cria tenant inicial no restaurante (TENANT=slug EX: make prod-tenant TENANT=demo)
	@test -n "$(TENANT)" || (echo "$(R)Uso: make prod-tenant TENANT=nomedorestaurante$(N)"; exit 1)
	$(PROD) exec restaurante_app php artisan tinker \
		--execute="\App\Models\Tenant::firstOrCreate(['subdominio'=>'$(TENANT)'],['nome'=>'$(TENANT)','ativo'=>true]);"

# ═══════════════════════════════════════════════════════════════════════════
# PRODUÇÃO — operações do dia a dia
# ═══════════════════════════════════════════════════════════════════════════

prod-pull: ## git pull nos quatro repos (pai + lar + restaurante + associadas)
	git pull
	git -C $(LAR) pull
	git -C $(RESTAURANTE) pull
	git -C $(ASSOCIADAS) pull

prod-migrate: ## Migrations nos três apps (lar + restaurante + associadas)
	$(PROD) exec lar_app         php artisan migrate --force
	$(PROD) exec restaurante_app php artisan migrate --force
	$(PROD) exec associadas_app  php artisan migrate --force

prod-seed-planos: ## Cria os 3 planos comerciais do restaurante (idempotente; não toca em plano existente)
	$(PROD) exec restaurante_app php artisan db:seed --class=PlanosSeeder --force

prod-seed: ## Seeders nos três apps (lar + restaurante + associadas)
	$(PROD) exec lar_app         php artisan db:seed --force
	$(PROD) exec restaurante_app php artisan db:seed --force
	$(PROD) exec associadas_app  php artisan db:seed --force

prod-update: prod-pull ## Pull + rebuild + migrate + seed + cache (deploy)
	$(PROD) exec lar_app         php artisan migrate --force
	$(PROD) exec lar_app         php artisan db:seed --force
	$(PROD) exec lar_app         php artisan config:cache
	$(PROD) exec lar_app         php artisan route:cache
	$(PROD) exec lar_app         php artisan view:cache
	$(PROD) exec restaurante_app php artisan migrate --force
	$(PROD) exec restaurante_app php artisan db:seed --force
	$(PROD) exec restaurante_app php artisan config:cache
	$(PROD) exec restaurante_app php artisan route:cache
	$(PROD) exec restaurante_app php artisan view:cache
	$(PROD) exec associadas_app  php artisan migrate --force
	$(PROD) exec associadas_app  php artisan db:seed --force
	$(PROD) exec associadas_app  php artisan config:cache
	$(PROD) exec associadas_app  php artisan route:cache
	$(PROD) exec associadas_app  php artisan view:cache
	@echo "$(G)Deploy concluído.$(N)"

prod-deploy: prod-pull ## Deploy na ordem certa: pull -> build -> assets -> migrate -> cache (SEM seed)
	$(PROD) up -d --build
	docker run --rm -v $(PROJECT)_lar_public:/pub lar_app:prod \
		sh -c "[ -d /var/www/public/build ] && rm -rf /pub/build && cp -a /var/www/public/build /pub/build || echo 'lar: sem public/build na imagem'"
	docker run --rm -v $(PROJECT)_restaurante_public:/pub restaurante_app:prod \
		sh -c "[ -d /var/www/public/build ] && rm -rf /pub/build && cp -a /var/www/public/build /pub/build || echo 'restaurante: sem public/build na imagem'"
	docker run --rm -v $(PROJECT)_associadas_public:/pub associadas_app:prod \
		sh -c "[ -d /var/www/public/build ] && rm -rf /pub/build && cp -a /var/www/public/build /pub/build || echo 'associadas: sem public/build na imagem'"
	$(PROD) exec lar_app         php artisan migrate --force
	$(PROD) exec lar_app         php artisan config:cache
	$(PROD) exec lar_app         php artisan route:cache
	$(PROD) exec lar_app         php artisan view:cache
	$(PROD) exec restaurante_app php artisan migrate --force
	$(PROD) exec restaurante_app php artisan config:cache
	$(PROD) exec restaurante_app php artisan route:cache
	$(PROD) exec restaurante_app php artisan view:cache
	$(PROD) exec associadas_app  php artisan migrate --force
	$(PROD) exec associadas_app  php artisan config:cache
	$(PROD) exec associadas_app  php artisan route:cache
	$(PROD) exec associadas_app  php artisan view:cache
	$(PROD) restart
	@echo "$(G)Deploy concluído (pull -> build -> assets -> migrate -> cache, sem seed).$(N)"

# ─── Deploy por ambiente (separado) ─────────────────────────────────────────
prod-deploy-lar: ## Deploy só do lar (pull -> build -> assets -> migrate -> cache)
	git pull
	git -C $(LAR) pull
	$(PROD) build lar_app
	# Sincroniza o public INTEIRO (não só o build): o volume nomeado mascara o public da
	# imagem, e estático novo do repositório (css/lar.css, favicon.svg, img/, ícones e
	# service worker do modo campo) não chegava ao site. `storage` (link dos uploads) fica.
	docker run --rm --user root -v $(PROJECT)_lar_public:/pub lar_app:prod \
		sh -c "[ -d /var/www/public ] && find /pub -mindepth 1 -maxdepth 1 ! -name storage -exec rm -rf {} + && cp -a /var/www/public/. /pub/ && chown -R www-data:www-data /pub && echo 'lar: public sincronizado (build + css + img + estáticos)' || { echo 'ERRO: sync do public falhou — site pode estar sem index.php!'; exit 1; }"
	$(PROD) up -d lar_app lar_queue lar_scheduler
	$(PROD) exec lar_app php artisan migrate --force
	$(PROD) exec lar_app php artisan config:cache
	$(PROD) exec lar_app php artisan route:cache
	$(PROD) exec lar_app php artisan view:cache
	$(PROD) exec lar_app php artisan queue:restart
	$(PROD) restart lar_app lar_queue lar_scheduler
	@echo "$(G)Deploy do lar concluído (assets do volume public atualizados).$(N)"

prod-deploy-restaurante: ## Deploy só do restaurante (pull -> build app+frontend -> assets -> migrate -> cache)
	git pull
	git -C $(RESTAURANTE) pull
	$(PROD) build restaurante_app
	docker run --rm -v $(PROJECT)_restaurante_public:/pub restaurante_app:prod \
		sh -c "[ -d /var/www/public/build ] && rm -rf /pub/build && cp -a /var/www/public/build /pub/build || echo 'sem public/build na imagem — nada a copiar'"
	$(PROD) up -d restaurante_app restaurante_horizon restaurante_scheduler
	$(PROD) up -d --build --force-recreate restaurante_frontend_build
	$(PROD) exec restaurante_app php artisan migrate --force
	$(PROD) exec restaurante_app php artisan config:cache
	$(PROD) exec restaurante_app php artisan route:cache
	$(PROD) exec restaurante_app php artisan view:cache
	$(PROD) exec restaurante_app php artisan horizon:terminate
	$(PROD) restart restaurante_app restaurante_horizon restaurante_scheduler
	# Scheduler derrubado no meio de uma tarefa withoutOverlapping deixa a trava no Redis,
	# e a tarefa fica pulada por até 24 h (aconteceu com impressao:monitorar).
	$(PROD) exec restaurante_app php artisan schedule:clear-cache
	@echo "$(G)Deploy do restaurante concluído (assets do volume public + frontend SPA atualizados).$(N)"

prod-deploy-totem: ## Deploy do gateway de voz do totem (exige restaurante/totem-voz/.env.prod; rode depois do prod-deploy-restaurante)
	@test -f $(RESTAURANTE)/totem-voz/.env.prod || (echo "$(Y)Falta $(RESTAURANTE)/totem-voz/.env.prod (modelo: .env.prod.example)$(N)" && exit 1)
	git -C $(RESTAURANTE) pull
	$(PROD) up -d --build totem_voz
	# prod.conf é bind mount de arquivo único: reload não enxerga a mudança, só restart.
	docker restart stack_nginx
	@echo "$(G)Gateway do totem no ar: wss://bravopdv.com.br/totem/ws$(N)"

prod-totem-consumo: ## Custo do totem de voz por restaurante (DIAS=30, CAMBIO=5.50)
	$(PROD) exec restaurante_app php artisan totem:consumo --dias=$(or $(DIAS),30) --cambio=$(or $(CAMBIO),5.50)

prod-deploy-associadas: ## Deploy só do associadas (pull -> build -> assets -> migrate -> cache)
	git pull
	git -C $(ASSOCIADAS) pull
	$(PROD) build associadas_app
	docker run --rm --user root -v $(PROJECT)_associadas_public:/pub associadas_app:prod \
		sh -c "[ -d /var/www/public ] && find /pub -mindepth 1 -maxdepth 1 ! -name storage -exec rm -rf {} + && cp -a /var/www/public/. /pub/ && chown -R www-data:www-data /pub && echo 'associadas: public sincronizado (build + images + estáticos)' || { echo 'ERRO: sync do public falhou — site pode estar sem index.php!'; exit 1; }"
	$(PROD) up -d associadas_app associadas_queue associadas_scheduler
	$(PROD) exec associadas_app php artisan migrate --force
	$(PROD) exec associadas_app php artisan config:cache
	$(PROD) exec associadas_app php artisan route:cache
	$(PROD) exec associadas_app php artisan view:cache
	$(PROD) exec associadas_app php artisan queue:restart
	$(PROD) restart
	@echo "$(G)Deploy do associadas concluído (assets do volume public atualizados).$(N)"

prod-deploy-evolution: ## Atualiza só a Evolution (WhatsApp): pull da imagem da versão no compose e recria o container
	git pull
	$(PROD) pull evolution
	# Sessões e licença ficam no evolution_postgres (volume mantido): ao subir, ela reconecta
	# as instâncias. Só a Evolution é recriada; lar, restaurante e associadas seguem no ar.
	$(PROD) up -d --no-deps evolution
	@sleep 10
	@docker logs --since 1m stack_evolution 2>&1 | grep -iE "Iniciando servidor|Connecting all instances|outdated|405|error" | tail -5 || true
	@echo "$(G)Evolution atualizada. Confira a tela WhatsApp dos restaurantes; quem caiu lê o QR de novo.$(N)"

prod-cache-clear: ## Limpa todos os caches dos três apps
	$(PROD) exec lar_app         php artisan cache:clear
	$(PROD) exec lar_app         php artisan config:clear
	$(PROD) exec lar_app         php artisan route:clear
	$(PROD) exec lar_app         php artisan view:clear
	$(PROD) exec restaurante_app php artisan cache:clear
	$(PROD) exec restaurante_app php artisan config:clear
	$(PROD) exec restaurante_app php artisan route:clear
	$(PROD) exec restaurante_app php artisan view:clear
	$(PROD) exec associadas_app  php artisan cache:clear
	$(PROD) exec associadas_app  php artisan config:clear
	$(PROD) exec associadas_app  php artisan route:clear
	$(PROD) exec associadas_app  php artisan view:clear

prod-horizon-restart: ## Reinicia o Horizon (restaurante)
	$(PROD) exec restaurante_app php artisan horizon:terminate
	$(PROD) restart restaurante_horizon

prod-queue-restart: ## Reinicia os workers de fila do lar
	$(PROD) exec lar_app php artisan queue:restart
	$(PROD) restart lar_queue

prod-queue-restart-associadas: ## Reinicia os workers de fila do associadas
	$(PROD) exec associadas_app php artisan queue:restart
	$(PROD) restart associadas_queue

prod-restart: ## Reinicia todos os containers
	$(PROD) restart

prod-down: ## Para toda a stack
	$(PROD) down

prod-ps: ## Status dos containers
	$(PROD) ps

prod-logs: ## Logs de todos os containers (ctrl+c para sair)
	$(PROD) logs -f

prod-logs-lar: ## Logs do lar_app
	$(PROD) logs -f lar_app

prod-logs-restaurante: ## Logs do restaurante_app
	$(PROD) logs -f restaurante_app

prod-logs-associadas: ## Logs do associadas_app
	$(PROD) logs -f associadas_app

prod-logs-nginx: ## Logs do nginx
	$(PROD) logs -f nginx

prod-shell-lar: ## Shell no lar_app
	$(PROD) exec lar_app bash

prod-shell-restaurante: ## Shell no restaurante_app
	$(PROD) exec restaurante_app bash

prod-shell-associadas: ## Shell no associadas_app
	$(PROD) exec associadas_app bash

prod-shell-mysql: ## Shell no MySQL
	$(PROD) exec mysql mysql -uroot -p$$(grep MYSQL_ROOT_PASSWORD .env.prod | cut -d= -f2)

# ═══════════════════════════════════════════════════════════════════════════
# DIAGNÓSTICO
# ═══════════════════════════════════════════════════════════════════════════

prod-diagnose: ## Diagnóstico completo da stack em produção
	@echo ""
	@echo "$(C)════════════════════════════════════════════════════════$(N)"
	@echo "$(C) DIAGNÓSTICO — $(shell date '+%Y-%m-%d %H:%M:%S')$(N)"
	@echo "$(C)════════════════════════════════════════════════════════$(N)"

	@echo ""
	@echo "$(Y)▶ Containers$(N)"
	@$(PROD) ps

	@echo ""
	@echo "$(Y)▶ Uso de recursos (CPU / Memória)$(N)"
	@docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}" \
		$$($(PROD) ps -q) 2>/dev/null || echo "  (sem containers rodando)"

	@echo ""
	@echo "$(Y)▶ Nginx — últimas 30 linhas de log$(N)"
	@$(PROD) logs --no-log-prefix --tail=30 nginx 2>/dev/null || echo "  container nginx não encontrado"

	@echo ""
	@echo "$(Y)▶ Lar — últimas 30 linhas de log$(N)"
	@$(PROD) logs --no-log-prefix --tail=30 lar_app 2>/dev/null || echo "  container lar_app não encontrado"

	@echo ""
	@echo "$(Y)▶ Lar — PHP-FPM ouvindo?$(N)"
	@$(PROD) exec lar_app sh -c 'ss -tlnp 2>/dev/null | grep 9000 || netstat -tlnp 2>/dev/null | grep 9000 || echo "  porta 9000 não encontrada"' 2>/dev/null

	@echo ""
	@echo "$(Y)▶ Lar — últimas 20 linhas do log Laravel$(N)"
	@$(PROD) exec lar_app sh -c 'tail -n 20 /var/www/lar/storage/logs/laravel.log 2>/dev/null || echo "  log não encontrado"' 2>/dev/null

	@echo ""
	@echo "$(Y)▶ Restaurante — últimas 30 linhas de log$(N)"
	@$(PROD) logs --no-log-prefix --tail=30 restaurante_app 2>/dev/null || echo "  container restaurante_app não encontrado"

	@echo ""
	@echo "$(Y)▶ Associadas — últimas 30 linhas de log$(N)"
	@$(PROD) logs --no-log-prefix --tail=30 associadas_app 2>/dev/null || echo "  container associadas_app não encontrado"

	@echo ""
	@echo "$(Y)▶ MySQL — status$(N)"
	@$(PROD) exec mysql mysqladmin -uroot -p$$(grep MYSQL_ROOT_PASSWORD .env.prod | cut -d= -f2) status 2>/dev/null || echo "  MySQL não respondeu"

	@echo ""
	@echo "$(Y)▶ Redis — ping$(N)"
	@$(PROD) exec redis redis-cli -a $$(grep REDIS_PASSWORD .env.prod | cut -d= -f2) ping 2>/dev/null || echo "  Redis não respondeu"

	@echo ""
	@echo "$(Y)▶ Volumes$(N)"
	@docker volume ls --filter "name=$$(basename $$(pwd))" 2>/dev/null

	@echo ""
	@echo "$(Y)▶ Espaço em disco$(N)"
	@df -h / 2>/dev/null | tail -1

	@echo ""
	@echo "$(C)════════════════════════════════════════════════════════$(N)"
	@echo "$(C) FIM DO DIAGNÓSTICO$(N)"
	@echo "$(C)════════════════════════════════════════════════════════$(N)"
	@echo ""

# ═══════════════════════════════════════════════════════════════════════════
# DESENVOLVIMENTO (docker-compose.yml da raiz)
# ═══════════════════════════════════════════════════════════════════════════

dev-up: ## Sobe a stack de desenvolvimento
	$(DEV) up -d

dev-down: ## Para a stack de desenvolvimento
	$(DEV) down

dev-build: ## Rebuilda a stack de desenvolvimento
	$(DEV) up -d --build

dev-ps: ## Status da stack de desenvolvimento
	$(DEV) ps

dev-logs: ## Logs da stack de desenvolvimento
	$(DEV) logs -f

dev-shell-lar: ## Shell no lar_app (dev)
	$(DEV) exec lar_app bash

dev-shell-restaurante: ## Shell no restaurante_app (dev)
	$(DEV) exec restaurante_app bash

dev-shell-associadas: ## Shell no associadas_app (dev)
	$(DEV) exec associadas_app bash

dev-tinker-lar: ## Tinker no lar (dev)
	$(DEV) exec lar_app php artisan tinker

dev-tinker-restaurante: ## Tinker no restaurante (dev)
	$(DEV) exec restaurante_app php artisan tinker

dev-tinker-associadas: ## Tinker no associadas (dev)
	$(DEV) exec associadas_app php artisan tinker

# ═══════════════════════════════════════════════════════════════════════════
# BACKUP DO BANCO
# ═══════════════════════════════════════════════════════════════════════════
# Os dumps vão para ./backups (fora do git). Enquanto BACKUP_REMOTE não estiver
# definido, o backup mora no MESMO disco do banco e não sobrevive a perda de disco —
# os scripts avisam isso em toda execução.

backup: ## Backup dos três bancos (BANCO=restaurante para um só)
	@./scripts/backup-db.sh $(BANCO)

backup-list: ## Lista os backups existentes, do mais novo para o mais antigo
	@ls -lht backups/*.sql.gz 2>/dev/null || echo "Nenhum backup em ./backups"

backup-verificar: ## Teste de restauração de verdade (BANCO=restaurante por padrão)
	@./scripts/backup-verificar.sh $(or $(BANCO),restaurante)

backup-restore: ## Restaura um dump (FILE=backups/x.sql.gz BANCO=restaurante)
	@test -n "$(FILE)"  || (echo "Use: make backup-restore FILE=backups/arquivo.sql.gz BANCO=restaurante"; exit 1)
	@test -n "$(BANCO)" || (echo "Use: make backup-restore FILE=backups/arquivo.sql.gz BANCO=restaurante"; exit 1)
	@./scripts/restore-db.sh "$(FILE)" "$(BANCO)"

backup-cron: ## Instala no crontab do host o backup diário às 03:00
	@( crontab -l 2>/dev/null | grep -v 'scripts/backup-db.sh' ; \
	   echo "0 3 * * * cd $(CURDIR) && BACKUP_REMOTE=$${BACKUP_REMOTE} ./scripts/backup-db.sh >> $(CURDIR)/backups/backup.log 2>&1" \
	 ) | crontab -
	@echo "$(G)Agendado:$(N) backup diário às 03:00 (log em backups/backup.log)"
	@crontab -l | grep backup-db.sh

backup-cron-remover: ## Remove o backup do crontab do host
	@crontab -l 2>/dev/null | grep -v 'scripts/backup-db.sh' | crontab -
	@echo "$(Y)Removido do crontab.$(N)"

# ═══════════════════════════════════════════════════════════════════════════
# TESTES
# ═══════════════════════════════════════════════════════════════════════════
# A suíte roda contra MySQL de verdade (as migrations usam ALTER TABLE ... MODIFY
# ENUM e os relatórios usam FIELD/TIMESTAMPDIFF), num banco descartável chamado
# restaurante_test. O TestCase recusa rodar em banco que não termine em `_test`.

test: ## Roda a suíte de testes do restaurante (FILTER=NomeDoTeste para um só)
	@$(DEV) exec -e HOME=/tmp restaurante_app php artisan test $(if $(FILTER),--filter=$(FILTER),)

test-coverage: ## Suíte com cobertura (pcov); relatório HTML em restaurante/backend/storage/coverage
	@$(DEV) exec -e HOME=/tmp restaurante_app php -d pcov.enabled=1 -d pcov.directory=app -d memory_limit=2G \
	    vendor/bin/phpunit --coverage-text --only-summary-for-coverage-text --coverage-html storage/coverage \
	    $(if $(FILTER),--filter=$(FILTER),)

test-reset: ## Recria o banco de testes do zero (use quando uma execução abortar no meio)
	@$(DEV) exec mysql sh -c 'mysql -uroot -p"$$MYSQL_ROOT_PASSWORD" -e "\
	    DROP DATABASE IF EXISTS restaurante_test; \
	    CREATE DATABASE restaurante_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci; \
	    GRANT ALL PRIVILEGES ON restaurante_test.* TO \"app\"@\"%\"; FLUSH PRIVILEGES;"'
	@echo "$(G)Banco restaurante_test recriado.$(N)"
