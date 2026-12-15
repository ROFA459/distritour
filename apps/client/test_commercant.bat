@echo off
REM Instance COMMERCANT, sur le bureau Windows.
REM Connecte-toi avec un compte "client" (ex: commerce1).
REM
REM Pourquoi deux plateformes differentes ? Deux instances Windows de la meme
REM application partagent le meme stockage (shared_preferences + gestionnaire
REM d'identifiants Windows) : se connecter dans l'une deconnecte l'autre.
REM Windows + Chrome = deux sessions reellement independantes.
cd /d %~dp0
set "API=%~1"
if "%API%"=="" (
  echo Specify the API URL as the first argument.
  echo Example: test_commercant.bat http://127.0.0.1:8088
  exit /b 2
)
echo Backend : %API%
flutter run -d windows --dart-define=API_URL=%API%
