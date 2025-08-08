@echo off
echo ========================================
echo  INICIANDO CONTAINER POSTGRESQL BRASILEIRAO
echo ========================================
echo.

echo Verificando se Docker esta rodando...
docker version >nul 2>&1
if %errorlevel% neq 0 (
    echo ERRO: Docker nao esta rodando ou nao esta instalado!
    echo Por favor, inicie o Docker Desktop e tente novamente.
    pause
    exit /b 1
)

echo ✅ Docker detectado!
echo.

echo Criando container PostgreSQL...
docker-compose -f docker-compose-postgres.yml up -d

if %errorlevel% equ 0 (
    echo.
    echo ========================================
    echo  CONTAINER POSTGRESQL CRIADO COM SUCESSO!
    echo ========================================
    echo.
    echo 🎯 INFORMACOES DE CONEXAO:
    echo    Host: localhost
    echo    Porta: 5433
    echo    Database: brasileirao_db
    echo    Usuario: brasileirao_user
    echo    Senha: brasileirao2024
    echo.
    echo 🌐 PGADMIN (Interface Web):
    echo    URL: http://localhost:8081
    echo    Email: admin@brasileirao.com
    echo    Senha: admin2024
    echo.
    echo 📊 STATUS DOS CONTAINERS:
    docker-compose -f docker-compose-postgres.yml ps
    echo.
    echo ✅ Banco pronto para receber os dados do Brasileirao!
    echo    Use a lista em 'lista_migracao_postgresql.txt'
    echo.
) else (
    echo.
    echo ❌ ERRO ao criar o container!
    echo Verifique os logs acima para mais detalhes.
)

pause