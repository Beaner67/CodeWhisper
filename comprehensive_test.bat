@echo off
REM CODEWHISPER Comprehensive Test Suite for Windows
REM This script runs a complete test suite for CODEWHISPER

echo 🧪 CODEWHISPER Comprehensive Test Suite
echo ======================================

set TEST_COUNT=0
set PASSED_TESTS=0
set FAILED_TESTS=0

REM Function to run test
:run_test
set test_name=%1
set test_command=%2

set /a TEST_COUNT+=1
echo.
echo 🧪 Test %TEST_COUNT%: %test_name%

REM Run the test command
%test_command% >nul 2>nul
if %errorlevel% equ 0 (
    echo ✅ PASSED
    set /a PASSED_TESTS+=1
) else (
    echo ❌ FAILED
    set /a FAILED_TESTS+=1
)
goto :eof

REM Function to assert response contains expected content
:assert_contains
set response=%1
set expected=%2
set description=%3

echo %response% | find "%expected%" >nul
if %errorlevel% equ 0 (
    echo ✅ %description%
    exit /b 0
) else (
    echo ❌ %description%
    echo Expected: %expected%
    echo Got: %response%
    exit /b 1
)
goto :eof

echo 🔧 Setting up test environment...
echo.

REM Check if backend is running
curl -s http://localhost:5000/health >nul 2>nul
if %errorlevel% neq 0 (
    echo 🚀 Starting CODEWHISPER backend...
    start python app.py
    timeout /t 5 /nobreak >nul

    REM Wait for backend to be ready
    for /l %%i in (1,1,10) do (
        curl -s http://localhost:5000/health >nul 2>nul
        if !errorlevel! equ 0 goto backend_ready
        timeout /t 2 /nobreak >nul
    )
)
:backend_ready

echo 🚀 Test Environment Ready!
echo =========================

REM Test 1: Health Check
call :run_test "Health Check" "curl -s http://localhost:5000/health | find \"healthy\""

REM Test 2: Modes Endpoint
call :run_test "Modes Endpoint" "curl -s http://localhost:5000/modes | find \"modes\""

REM Test 3: Configuration Endpoint
call :run_test "Configuration Endpoint" "curl -s http://localhost:5000/config | find \"model\""

REM Test 4: Get available modes
echo.
echo 📋 Testing available modes...
for /f "delims=" %%i in ('curl -s http://localhost:5000/modes') do set MODES_RESPONSE=%%i
call :assert_contains "%MODES_RESPONSE%" "friend" "Friend mode available"
call :assert_contains "%MODES_RESPONSE%" "professor" "Professor mode available"
call :assert_contains "%MODES_RESPONSE%" "babysitter" "Babysitter mode available"
call :assert_contains "%MODES_RESPONSE%" "review" "Review mode available"

REM Test 5: Code explanation with different modes
echo.
echo 🤖 Testing code explanations...

set TEST_CODE=def fibonacci(n):^

if n ^<= 1:^

    return n^

return fibonacci(n-1) + fibonacci(n-2)

REM Test Friend mode
for /f "delims=" %%i in ('curl -s -X POST http://localhost:5000/explain -H "Content-Type: application/json" -d "{\"code\": \"%TEST_CODE%\", \"mode\": \"friend\"}"') do set FRIEND_RESPONSE=%%i
call :run_test "Friend Mode Response" "echo %FRIEND_RESPONSE% | find \"success\""
call :assert_contains "%FRIEND_RESPONSE%" "fibonacci" "Friend mode mentions fibonacci"
call :assert_contains "%FRIEND_RESPONSE%" "explanation" "Friend mode provides explanation"

REM Test Professor mode
for /f "delims=" %%i in ('curl -s -X POST http://localhost:5000/explain -H "Content-Type: application/json" -d "{\"code\": \"%TEST_CODE%\", \"mode\": \"professor\"}"') do set PROFESSOR_RESPONSE=%%i
call :run_test "Professor Mode Response" "echo %PROFESSOR_RESPONSE% | find \"success\""

REM Test Babysitter mode
for /f "delims=" %%i in ('curl -s -X POST http://localhost:5000/explain -H "Content-Type: application/json" -d "{\"code\": \"%TEST_CODE%\", \"mode\": \"babysitter\"}"') do set BABYSITTER_RESPONSE=%%i
call :run_test "Babysitter Mode Response" "echo %BABYSITTER_RESPONSE% | find \"success\""

REM Test Review mode
for /f "delims=" %%i in ('curl -s -X POST http://localhost:5000/explain -H "Content-Type: application/json" -d "{\"code\": \"%TEST_CODE%\", \"mode\": \"review\"}"') do set REVIEW_RESPONSE=%%i
call :run_test "Review Mode Response" "echo %REVIEW_RESPONSE% | find \"success\""

REM Test 6: Error handling
echo.
echo 🛡️  Testing error handling...

REM Test empty code
for /f "delims=" %%i in ('curl -s -X POST http://localhost:5000/explain -H "Content-Type: application/json" -d "{\"code\": \"\", \"mode\": \"friend\"}"') do set EMPTY_RESPONSE=%%i
call :run_test "Empty Code Error" "echo %EMPTY_RESPONSE% | find \"error\""

REM Test invalid mode
for /f "delims=" %%i in ('curl -s -X POST http://localhost:5000/explain -H "Content-Type: application/json" -d "{\"code\": \"%TEST_CODE%\", \"mode\": \"invalid\"}"') do set INVALID_MODE_RESPONSE=%%i
call :run_test "Invalid Mode Error" "echo %INVALID_MODE_RESPONSE% | find \"error\""

REM Test 7: Streaming endpoint
echo.
echo 📡 Testing streaming endpoint...
for /f "delims=" %%i in ('curl -s -X POST http://localhost:5000/explain-stream -H "Content-Type: application/json" -d "{\"code\": \"%TEST_CODE%\", \"mode\": \"friend\"}" -m 10') do set STREAM_TEST=%%i
call :run_test "Streaming Endpoint" "echo %STREAM_TEST% | find \"start\""

REM Test 8: Performance test
echo.
echo ⚡ Performance Tests:
echo ===================

REM Measure response time
echo Measuring response time...
for /f "tokens=1-2 delims= " %%a in ('powershell -command "$start = Get-Date; Invoke-WebRequest -Uri http://localhost:5000/explain -Method POST -Headers @{'Content-Type'='application/json'} -Body '{\"code\": \"def hello():\n    print(\\\"Hello World\\\")\", \"mode\": \"friend\"}' -TimeoutSec 30 | Out-Null; (Get-Date) - $start | Select-Object -ExpandProperty TotalSeconds"') do set RESPONSE_TIME=%%a

echo Response time: %RESPONSE_TIME%s

if %RESPONSE_TIME% LSS 10 (
    echo ✅ Response time is acceptable (^< 10s)
) else (
    echo ⚠️  Response time is slow (^> 10s)
)

REM Test 9: Model information
echo.
echo 🤖 Model Information:
echo ===================
for /f "tokens=4 delims=:" %%i in ('curl -s http://localhost:5000/config ^| find "model"') do set MODEL_INFO=%%i
set MODEL_INFO=%MODEL_INFO:~2,-2%
echo Current model: %MODEL_INFO%

ollama list | find "%MODEL_INFO%" >nul
if %errorlevel% equ 0 (
    echo ✅ Model is loaded in Ollama
) else (
    echo ⚠️  Model may not be loaded
)

REM Test 10: Memory usage check
echo.
echo 💾 Memory Usage Check:
echo ====================

nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits > temp_gpu_mem.txt 2>nul
if exist temp_gpu_mem.txt (
    set /p GPU_MEMORY=<temp_gpu_mem.txt
    echo GPU Memory Used: %GPU_MEMORY%MB

    if %GPU_MEMORY% LSS 5000 (
        echo ✅ GPU memory usage is reasonable
    ) else (
        echo ⚠️  High GPU memory usage
    )
    del temp_gpu_mem.txt
) else (
    echo GPU monitoring not available
)

REM Test 11: Ollama service check
echo.
echo 🔧 Ollama Service Check:
echo =======================
tasklist /FI "IMAGENAME eq ollama.exe" 2>NUL | find /I /N "ollama.exe">NUL
if "%errorlevel%" neq "0" (
    echo ❌ Ollama service is not running
    set /a FAILED_TESTS+=1
) else (
    echo ✅ Ollama service is running
)

REM Test 12: Fallback system test
echo.
echo 🔄 Testing fallback system...
echo Note: This test simulates a model failure to test fallback

REM Temporarily rename the model to test fallback
if exist .env (
    copy .env .env.backup >nul

    REM Use PowerShell to replace the model name
    powershell -Command "(Get-Content .env) -replace 'MODEL_NAME=.*', 'MODEL_NAME=nonexistent-model:7b' | Set-Content .env"

    REM Restart backend to pick up new config
    taskkill /f /im python.exe >nul 2>nul
    timeout /t 3 /nobreak >nul
    start python app.py
    timeout /t 5 /nobreak >nul

    REM Test fallback response
    for /f "delims=" %%i in ('curl -s -X POST http://localhost:5000/explain -H "Content-Type: application/json" -d "{\"code\": \"%TEST_CODE%\", \"mode\": \"friend\"}"') do set FALLBACK_RESPONSE=%%i

    echo %FALLBACK_RESPONSE% | find "smart-fallback" >nul
    if %errorlevel% equ 0 (
        echo ✅ Fallback system working
    ) else (
        echo ⚠️  Fallback system may not be working
    )

    REM Restore original config
    move .env.backup .env >nul
    taskkill /f /im python.exe >nul 2>nul
    start python app.py
    timeout /t 5 /nobreak >nul
)

REM Cleanup
echo.
echo 🧹 Cleaning up...
taskkill /f /im python.exe >nul 2>nul

echo.
echo 📊 Test Results Summary:
echo =======================
echo Total Tests: %TEST_COUNT%
echo ✅ Passed: %PASSED_TESTS%
echo ❌ Failed: %FAILED_TESTS%

if %FAILED_TESTS% equ 0 (
    echo.
    echo 🎉 All tests passed! CODEWHISPER is working perfectly.
    echo 🚀 Ready for production use!
) else (
    echo.
    echo ⚠️  Some tests failed. Check the output above for details.
    echo 💡 Run 'monitor.bat' for detailed system diagnostics.
)

echo.
echo 📋 Next Steps:
echo ==============
echo 1. Start the application: start.bat
echo 2. Open browser: http://localhost:5000
echo 3. Test with your own code!
echo 4. Monitor performance: monitor.bat

echo.
echo 📞 Need help? Check the troubleshooting section in README.md

pause
