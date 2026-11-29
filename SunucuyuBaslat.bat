@echo off
title huso-sunucu (FiveM)
cd /d C:\FXServer
call "C:\FXServer\VeritabaniYedekle.bat"
echo Sunucu baslatiliyor... Bu pencereyi kapatirsan sunucu da kapanir.
"C:\FXServer\server\FXServer.exe"
pause
