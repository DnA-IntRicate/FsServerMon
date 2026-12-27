:: Builds FsServerMon.apk using a Dockerized-build.
@echo off
setlocal

:: Container state is persisted in `.container`, with the home dir set to `.container/home`.
if not exist .container\home mkdir .container\home

:: Spinup the Docker container.
docker build -t fsservermon-build:latest .
if errorlevel 1 exit /b %errorlevel%
docker run --rm -it ^
  -v "%cd%":/FsServerMon ^
  -e HOME=/FsServerMon/.container/home ^
  fsservermon-build:latest %*
