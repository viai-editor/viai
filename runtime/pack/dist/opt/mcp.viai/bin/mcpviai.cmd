@echo off
rem Starts mcp.viai: a ViAI that serves the Model Context Protocol on its
rem stdin and stdout.  %MCPVIAI_VIM% names the ViAI to use, "viai" from
rem %PATH% otherwise.
setlocal
if "%MCPVIAI_VIM%"=="" set MCPVIAI_VIM=viai
"%MCPVIAI_VIM%" --clean --stdio-channel -S "%~dp0..\autoload\mcpviai.vim"
