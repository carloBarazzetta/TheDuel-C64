@echo off
rem Lancia VICE e carica automaticamente la nuova versione di The Duel.
rem Il disco build\TheDuel2.d64 si rigenera con tools\build.py.
start "" "D:\App\GTK3VICE-win64\bin\x64sc.exe" -autostart "%~dp0build\TheDuel2.d64"
