@echo off
rem --------------------------------------------------------------
rem copilot-container.bat
rem   Wrapper for:  docker run -it --rm --name copilot-cli …
rem   Works with Docker Desktop **Linux‑container** mode.
rem --------------------------------------------------------------

set "IMAGE=ai-agents-container"

rem ----- 1. Get the UID and GID the container expects -----------------
rem Docker prints a plain number, so we capture it with FOR /F.
for /f "usebackq delims=" %%u in (`docker run --rm %IMAGE% id -u`) do set "UID=%%u"
for /f "usebackq delims=" %%g in (`docker run --rm %IMAGE% id -g`) do set "GID=%%g"

rem ----- 2. Build and run the Docker command -------------------------
rem   ^   = line‑continuation character for batch files
rem   %cd%               = current directory (the one you run the .bat from)
rem   %USERPROFILE%      = your Windows home directory
rem   %*                 = all arguments that were passed to this .bat
rem   Quotes are used around any path that might contain spaces.
docker run -it --rm ^
    -v "%cd%:/project" ^
    -v "%USERPROFILE%\.ai-agents-container:/home/appuser" ^
    --cap-drop=ALL ^
    --cap-add=CHOWN ^
    --tmpfs /tmp ^
    --read-only ^
    --user "%UID%:%GID%" ^
    %IMAGE% copilot %*

rem --------------------------------------------------------------
rem End of script – the container will inherit the exit code of
rem the command it ran, so you can check %ERRORLEVEL% after the call.
rem --------------------------------------------------------------