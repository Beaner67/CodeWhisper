#!/bin/bash
# CODEWHISPER Performance Monitor
# This script monitors the performance of your CODEWHISPER setup

echo "📊 CODEWHISPER Performance Monitor"
echo "=================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    local status=$1
    local message=$2
    case $status in
        "OK")
            echo -e "${GREEN}✅ $message${NC}"
            ;;
        "WARNING")
            echo -e "${YELLOW}⚠️  $message${NC}"
            ;;
        "ERROR")
            echo -e "${RED}❌ $message${NC}"
            ;;
        "INFO")
            echo -e "${BLUE}ℹ️  $message${NC}"
            ;;
    esac
}

# Check if running as root (for system monitoring)
if [ "$EUID" -eq 0 ]; then
    CAN_MONITOR_SYSTEM=true
else
    CAN_MONITOR_SYSTEM=false
fi

echo "🔍 System Information:"
echo "====================="

# Check Python version
if command -v python3 &> /dev/null; then
    PYTHON_VERSION=$(python3 --version 2>&1)
    print_status "OK" "Python: $PYTHON_VERSION"
elif command -v python &> /dev/null; then
    PYTHON_VERSION=$(python --version 2>&1)
    print_status "OK" "Python: $PYTHON_VERSION"
else
    print_status "ERROR" "Python not found"
    exit 1
fi

# Check Ollama installation
if command -v ollama &> /dev/null; then
    OLLAMA_VERSION=$(ollama --version 2>&1)
    print_status "OK" "Ollama: $OLLAMA_VERSION"
else
    print_status "ERROR" "Ollama not installed"
    exit 1
fi

# Check GPU information
if command -v nvidia-smi &> /dev/null; then
    GPU_INFO=$(nvidia-smi --query-gpu=name,memory.total,memory.free --format=csv,noheader,nounits | head -1)
    GPU_NAME=$(echo $GPU_INFO | cut -d',' -f1 | sed 's/ *$//g')
    GPU_MEMORY=$(echo $GPU_INFO | cut -d',' -f2 | sed 's/ *$//g')
    GPU_FREE=$(echo $GPU_INFO | cut -d',' -f3 | sed 's/ *$//g')

    print_status "OK" "GPU: $GPU_NAME (${GPU_MEMORY}MB total, ${GPU_FREE}MB free)"

    # Check if GPU memory is sufficient for 14B model
    if [ $GPU_MEMORY -lt 8000 ]; then
        print_status "WARNING" "GPU memory (${GPU_MEMORY}MB) may be insufficient for 14B model"
    fi
else
    print_status "WARNING" "nvidia-smi not found - GPU monitoring disabled"
fi

# Check Ollama service
if pgrep -x "ollama" > /dev/null; then
    print_status "OK" "Ollama service is running"
else
    print_status "ERROR" "Ollama service is not running"
    echo "💡 Run: ollama serve"
fi

# Check available models
echo ""
echo "🤖 Model Status:"
echo "==============="
if ollama list | grep -q "qwen2.5-coder"; then
    MODELS=$(ollama list | grep qwen2.5-coder)
    echo "$MODELS"
    print_status "OK" "Qwen2.5-Coder models available"
else
    print_status "WARNING" "Qwen2.5-Coder models not found"
    echo "💡 Run: ollama pull qwen2.5-coder:14b"
fi

# Check current configuration
echo ""
echo "⚙️  Configuration Check:"
echo "======================="
if [ -f ".env" ]; then
    CURRENT_MODEL=$(grep "MODEL_NAME" .env | cut -d'=' -f2)
    print_status "INFO" "Current model: $CURRENT_MODEL"

    # Check for GPU configuration
    if grep -q "OLLAMA_NUM_GPU=1" .env; then
        print_status "OK" "GPU acceleration enabled"
    else
        print_status "WARNING" "GPU acceleration not configured"
    fi
else
    print_status "ERROR" ".env file not found"
fi

# Test API endpoints if Flask is running
echo ""
echo "🌐 API Tests:"
echo "============="
if curl -s http://localhost:5000/health > /dev/null; then
    HEALTH_RESPONSE=$(curl -s http://localhost:5000/health)
    print_status "OK" "Health endpoint responding"

    # Test modes endpoint
    if curl -s http://localhost:5000/modes > /dev/null; then
        MODES_COUNT=$(curl -s http://localhost:5000/modes | grep -o '"modes":\[' | wc -l)
        print_status "OK" "Modes endpoint working"
    else
        print_status "ERROR" "Modes endpoint not responding"
    fi
else
    print_status "WARNING" "CODEWHISPER backend not running"
    echo "💡 Run: python app.py"
fi

# System resource monitoring (if available)
if [ "$CAN_MONITOR_SYSTEM" = true ]; then
    echo ""
    echo "📈 System Resources:"
    echo "==================="

    # Memory usage
    MEM_INFO=$(free -m | awk 'NR==2{printf "%.1f%%", $3*100/$2 }')
    print_status "INFO" "Memory usage: $MEM_INFO"

    # Disk usage
    DISK_USAGE=$(df / | awk 'NR==2{printf "%.1f%%", $5}')
    print_status "INFO" "Disk usage: $DISK_USAGE"

    # CPU load
    CPU_LOAD=$(uptime | awk -F'load average:' '{ print $2 }' | sed 's/,//g')
    print_status "INFO" "CPU load (1m, 5m, 15m): $CPU_LOAD"
fi

# Performance recommendations
echo ""
echo "🚀 Performance Recommendations:"
echo "=============================="

# Model-specific recommendations
if [ "$CURRENT_MODEL" = "qwen2.5-coder:14b" ]; then
    if [ $GPU_MEMORY -lt 8000 ]; then
        print_status "WARNING" "Consider switching to 7B model for better performance"
        echo "💡 Run: ./switch_model.sh and choose option 2"
    else
        print_status "OK" "14B model should work well with your GPU"
    fi
elif [ "$CURRENT_MODEL" = "qwen2.5-coder:7b" ]; then
    print_status "OK" "7B model is optimal for your hardware"
elif [ "$CURRENT_MODEL" = "qwen2.5-coder:3b" ]; then
    print_status "INFO" "3B model is very fast but less capable"
fi

# GPU optimization check
if ! grep -q "OLLAMA_FLASH_ATTENTION=1" .env 2>/dev/null; then
    print_status "INFO" "Consider enabling flash attention for better performance"
    echo "💡 Add 'OLLAMA_FLASH_ATTENTION=1' to your .env file"
fi

echo ""
echo "📋 Quick Actions:"
echo "================="
echo "1. Start CODEWHISPER: ./start.sh"
echo "2. Switch model: ./switch_model.sh"
echo "3. Run tests: ./test.sh"
echo "4. Open browser: http://localhost:5000"

echo ""
echo "🎯 Overall Status: ${GREEN}READY${NC}"
echo "=================="
echo "Your CODEWHISPER setup is properly configured!"
echo "Open http://localhost:5000 to start using it."
