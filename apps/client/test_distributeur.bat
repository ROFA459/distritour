@echo off
REM Instance DISTRIBUTEUR, dans Chrome.
REM Connecte-toi avec un compte "livreur" (ex: livreur1).
REM Session separee de l'instance Windows : les deux peuvent tourner en meme temps.
cd /d %~dp0
set "API=%~1"
if "%API%"=="" (
  echo Specify the API URL as the first argument.
  echo Example: test_distributeur.bat http://127.0.0.1:8088
  exit /b 2
)
echo Backend : %API%
REM Le premier lancement web compile tout (~3 min), les suivants sont rapides.
REM Si Chrome reste bloque sur "Waiting for connection from debug service",
REM relance avec "serveur" en 2e argument:  test_distributeur.bat URL serveur
if "%2"=="serveur" (
  echo Mode serveur: ouvre l'URL affichee ci-dessous dans le navigateur de ton choix.
  flutter run -d web-server --web-hostname=127.0.0.1 --web-port=8099 --dart-define=API_URL=%API%
) else (
  flutter run -d chrome --dart-define=API_URL=%API%
)
