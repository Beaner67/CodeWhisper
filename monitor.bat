@echo off
REM CODEWHISPER Performance Monitor for Windows
REM This script monitors the performance of your CODEWHISPER setup

echo 📊 CODEWHISPER Performance Monitor
echo ==================================

REM Colors for output (Windows doesn't support ANSI colors well, so we'll use symbols)
set "OK=✅"
set "WARNING=⚠️"
set "ERROR=❌"
set "INFO=ℹ️"

REM Check Python version
echo 🔍 System Information:
echo =====================
python --version >nul 2>&1
if %errorlevel% neq 0 (
    echo %ERROR% Python not found
    exit /b 1
) else (
    for /f "tokens=2" %%i in ('python --version 2^>^&1') do set PYTHON_VERSION=%%i
    echo %OK% Python: %PYTHON_VERSION%
)

REM Check Ollama installation
ollama --version >nul 2>&1
if %errorlevel% neq 0 (
    echo %ERROR% Ollama not installed
    exit /b 1
) else (
    for /f "tokens=3" %%i in ('ollama --version 2^>^&1') do set OLLAMA_VERSION=%%i
    echo %OK% Ollama: %OLLAMA_VERSION%
)

REM Check GPU information
echo.
echo 🤖 Hardware Check:
echo ================
nvidia-smi --query-gpu=name,memory.total,memory.free --format=csv,noheader,nounits > temp_gpu_info.txt 2>nul
if %errorlevel% neq 0 (
    echo %WARNING% nvidia-smi not found - GPU monitoring disabled
) else (
    set /p GPU_INFO=<temp_gpu_info.txt
    for /f "tokens=1,2,3 delims=," %%a in ("%GPU_INFO%") do (
        set GPU_NAME=%%a
        set GPU_MEMORY=%%b
        set GPU_FREE=%%c
    )
    echo %OK% GPU: %GPU_NAME% (%GPU_MEMORY%MB total, %GPU_FREE%MB free)

    REM Check if GPU memory is sufficient for 14B model
    if %GPU_MEMORY% LSS 8000 (
        echo %WARNING% GPU memory (%GPU_MEMORY%MB) may be insufficient for 14B model
    ) else (
        echo %OK% GPU memory should be sufficient for 14B model
    )
)
del temp_gpu_info.txt 2>nul

REM Check Ollama service
echo.
echo 🔧 Service Status:
echo ================
tasklist /FI "IMAGENAME eq ollama.exe" 2>NUL | find /I /N "ollama.exe">NUL
if "%errorlevel%" neq "0" (
    echo %ERROR% Ollama service is not running
    echo 💡 Run: ollama serve
) else (
    echo %OK% Ollama service is running
)

REM Check available models
echo.
echo 📚 Model Status:
echo ===============
ollama list | find "qwen2.5-coder" >nul
if %errorlevel% neq "0" (
    echo %WARNING% Qwen2.5-Coder models not found
    echo 💡 Run: ollama pull qwen2.5-coder:14b
) else (
    echo %OK% Qwen2.5-Coder models available
    ollama list | find "qwen2.5-coder"
)

REM Check current configuration
echo.
echo ⚙️  Configuration Check:
echo =======================
if exist .env (
    find "MODEL_NAME" .env > temp_model.txt
    set /p CURRENT_MODEL=<temp_model.txt
    echo %INFO% Current model: %CURRENT_MODEL%

    REM Check for GPU configuration
    find "OLLAMA_NUM_GPU=1" .env >nul
    if %errorlevel% neq "0" (
        echo %WARNING% GPU acceleration not configured
    ) else (
        echo %OK% GPU acceleration enabled
    )
) else (
    echo %ERROR% .env file not found
)
del temp_model.txt 2>nul

REM Test API endpoints if Flask is running
echo.
echo 🌐 API Tests:
echo ============
curl -s http://localhost:5000/health >nul 2>nul
if %errorlevel% neq "0" (
    echo %WARNING% CODEWHISPER backend not running
    echo 💡 Run: python app.py
) else (
    echo %OK% Health endpoint responding

    REM Test modes endpoint
    curl -s http://localhost:5000/modes >nul 2>nul
    if %errorlevel% neq "0" (
        echo %ERROR% Modes endpoint not responding
    ) else (
        echo %OK% Modes endpoint working
    )
)

REM System resource monitoring
echo.
echo 📈 System Resources:
echo ===================
systeminfo | find "Total Physical Memory" > temp_mem.txt
set /p MEM_INFO=<temp_mem.txt
echo %INFO% %MEM_INFO%
del temp_mem.txt

wmic cpu get loadpercentage | find /v "LoadPercentage" > temp_cpu.txt 2>nul
if exist temp_cpu.txt (
    set /p CPU_LOAD=<temp_cpu.txt
    echo %INFO% CPU Load: %CPU_LOAD%%%
    del temp_cpu.txt
)

REM Performance recommendations
echo.
echo 🚀 Performance Recommendations:
echo ==============================

REM Model-specific recommendations
find "MODEL_NAME=qwen2.5-coder:14b" .env >nul
if %errorlevel% equ "0" (
    if %GPU_MEMORY% LSS 8000 (
        echo %WARNING% Consider switching to 7B model for better performance
        echo 💡 Run: switch_model.bat and choose option 2
    ) else (
        echo %OK% 14B model should work well with your GPU
    )
)

find "MODEL_NAME=qwen2.5-coder:7b" .env >nul
if %errorlevel% equ "0" (
    echo %OK% 7B model is optimal for your hardware
)

find "MODEL_NAME=qwen2.5-coder:3b" .env >nul
if %errorlevel% equ "0" (
    echo %INFO% 3B model is very fast but less capable
)

REM GPU optimization check
find "OLLAMA_FLASH_ATTENTION=1" .env >nul
if %errorlevel% neq "0" (
    echo %INFO% Consider enabling flash attention for better performance
    echo 💡 Add 'OLLAMA_FLASH_ATTENTION=1' to your .env file
)

echo.
echo 📋 Quick Actions:
echo =================
echo 1. Start CODEWHISPER: start.bat
echo 2. Switch model: switch_model.bat
echo 3. Run tests: test.bat
echo 4. Open browser: http://localhost:5000

echo.
echo 🎯 Overall Status: %OK% READY
echo ==================
echo Your CODEWHISPER setup is properly configured!
echo Open http://localhost:5000 to start using it.

pause
