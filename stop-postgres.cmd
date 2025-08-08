@echo off
echo ========================================
echo  PARANDO CONTAINERS POSTGRESQL BRASILEIRAO
echo ========================================
echo.

echo Parando containers...
docker-compose -f docker-compose-postgres.yml down

if %errorlevel% equ 0 (
    echo.
    echo ✅ Containers parados com sucesso!
    echo.
    echo 📊 Para remover completamente (incluindo dados):
    echo    docker-compose -f docker-compose-postgres.yml down -v
    echo.
) else (
    echo.
    echo ❌ ERRO ao parar os containers!
)

pause