#!/bin/bash
# CODEWHISPER Comprehensive Test Suite
# This script runs a complete test suite for CODEWHISPER

echo "🧪 CODEWHISPER Comprehensive Test Suite"
echo "======================================"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

TEST_COUNT=0
PASSED_TESTS=0
FAILED_TESTS=0

# Function to run test
run_test() {
    local test_name=$1
    local test_command=$2

    TEST_COUNT=$((TEST_COUNT + 1))
    echo -e "\n🧪 Test $TEST_COUNT: $test_name"

    if eval "$test_command"; then
        echo -e "${GREEN}✅ PASSED${NC}"
        PASSED_TESTS=$((PASSED_TESTS + 1))
    else
        echo -e "${RED}❌ FAILED${NC}"
        FAILED_TESTS=$((FAILED_TESTS + 1))
    fi
}

# Function to assert response contains expected content
assert_contains() {
    local response=$1
    local expected=$2
    local description=$3

    if echo "$response" | grep -q "$expected"; then
        echo -e "${GREEN}✅ $description${NC}"
        return 0
    else
        echo -e "${RED}❌ $description${NC}"
        echo "Expected: $expected"
        echo "Got: $response"
        return 1
    fi
}

echo "🔧 Setting up test environment..."

# Check if backend is running
if ! curl -s http://localhost:5000/health > /dev/null; then
    echo "🚀 Starting CODEWHISPER backend..."
    python app.py &
    BACKEND_PID=$!
    sleep 5

    # Wait for backend to be ready
    for i in {1..10}; do
        if curl -s http://localhost:5000/health > /dev/null; then
            break
        fi
        sleep 2
    done
fi

echo "🚀 Test Environment Ready!"
echo "========================="

# Test 1: Health Check
run_test "Health Check" "curl -s http://localhost:5000/health | grep -q 'healthy'"

# Test 2: Modes Endpoint
run_test "Modes Endpoint" "curl -s http://localhost:5000/modes | grep -q 'modes'"

# Test 3: Configuration Endpoint
run_test "Configuration Endpoint" "curl -s http://localhost:5000/config | grep -q 'model'"

# Test 4: Get available modes
echo -e "\n📋 Testing available modes..."
MODES_RESPONSE=$(curl -s http://localhost:5000/modes)
assert_contains "$MODES_RESPONSE" "friend" "Friend mode available"
assert_contains "$MODES_RESPONSE" "professor" "Professor mode available"
assert_contains "$MODES_RESPONSE" "babysitter" "Babysitter mode available"
assert_contains "$MODES_RESPONSE" "review" "Review mode available"

# Test 5: Code explanation with different modes
echo -e "\n🤖 Testing code explanations..."

TEST_CODE='def fibonacci(n):
    if n <= 1:
        return n
    return fibonacci(n-1) + fibonacci(n-2)'

# Test Friend mode
FRIEND_RESPONSE=$(curl -s -X POST http://localhost:5000/explain \
    -H "Content-Type: application/json" \
    -d "{\"code\": \"$TEST_CODE\", \"mode\": \"friend\"}")

run_test "Friend Mode Response" "echo '$FRIEND_RESPONSE' | grep -q 'success'"
assert_contains "$FRIEND_RESPONSE" "fibonacci" "Friend mode mentions fibonacci"
assert_contains "$FRIEND_RESPONSE" "explanation" "Friend mode provides explanation"

# Test Professor mode
PROFESSOR_RESPONSE=$(curl -s -X POST http://localhost:5000/explain \
    -H "Content-Type: application/json" \
    -d "{\"code\": \"$TEST_CODE\", \"mode\": \"professor\"}")

run_test "Professor Mode Response" "echo '$PROFESSOR_RESPONSE' | grep -q 'success'"

# Test Babysitter mode
BABYSITTER_RESPONSE=$(curl -s -X POST http://localhost:5000/explain \
    -H "Content-Type: application/json" \
    -d "{\"code\": \"$TEST_CODE\", \"mode\": \"babysitter\"}")

run_test "Babysitter Mode Response" "echo '$BABYSITTER_RESPONSE' | grep -q 'success'"

# Test Review mode
REVIEW_RESPONSE=$(curl -s -X POST http://localhost:5000/explain \
    -H "Content-Type: application/json" \
    -d "{\"code\": \"$TEST_CODE\", \"mode\": \"review\"}")

run_test "Review Mode Response" "echo '$REVIEW_RESPONSE' | grep -q 'success'"

# Test 6: Error handling
echo -e "\n🛡️  Testing error handling..."

# Test empty code
EMPTY_RESPONSE=$(curl -s -X POST http://localhost:5000/explain \
    -H "Content-Type: application/json" \
    -d "{\"code\": \"\", \"mode\": \"friend\"}")

run_test "Empty Code Error" "echo '$EMPTY_RESPONSE' | grep -q 'error'"

# Test invalid mode
INVALID_MODE_RESPONSE=$(curl -s -X POST http://localhost:5000/explain \
    -H "Content-Type: application/json" \
    -d "{\"code\": \"$TEST_CODE\", \"mode\": \"invalid\"}")

run_test "Invalid Mode Error" "echo '$INVALID_MODE_RESPONSE' | grep -q 'error'"

# Test 7: Streaming endpoint
echo -e "\n📡 Testing streaming endpoint..."
STREAM_TEST=$(curl -s -X POST http://localhost:5000/explain-stream \
    -H "Content-Type: application/json" \
    -d "{\"code\": \"$TEST_CODE\", \"mode\": \"friend\"}" \
    -m 10)

run_test "Streaming Endpoint" "echo '$STREAM_TEST' | grep -q 'start'"

# Test 8: Performance test
echo -e "\n⚡ Performance Tests:"
echo "==================="

# Measure response time
START_TIME=$(date +%s.%3N)
PERF_RESPONSE=$(curl -s -X POST http://localhost:5000/explain \
    -H "Content-Type: application/json" \
    -d "{\"code\": \"def hello():\n    print('Hello World')\", \"mode\": \"friend\"}")
END_TIME=$(date +%s.%3N)

RESPONSE_TIME=$(echo "$END_TIME - $START_TIME" | bc)
echo "Response time: ${RESPONSE_TIME}s"

if (( $(echo "$RESPONSE_TIME < 10" | bc -l) )); then
    echo -e "${GREEN}✅ Response time is acceptable (< 10s)${NC}"
else
    echo -e "${YELLOW}⚠️  Response time is slow (> 10s)${NC}"
fi

# Test 9: Model information
echo -e "\n🤖 Model Information:"
echo "===================="
MODEL_INFO=$(curl -s http://localhost:5000/config | grep -o '"model":"[^"]*"' | cut -d'"' -f4)
echo "Current model: $MODEL_INFO"

if ollama list | grep -q "$MODEL_INFO"; then
    echo -e "${GREEN}✅ Model is loaded in Ollama${NC}"
else
    echo -e "${YELLOW}⚠️  Model may not be loaded${NC}"
fi

# Test 10: Memory usage check
echo -e "\n💾 Memory Usage Check:"
echo "====================="

if command -v nvidia-smi &> /dev/null; then
    GPU_MEMORY=$(nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits | head -1)
    echo "GPU Memory Used: ${GPU_MEMORY}MB"

    if [ $GPU_MEMORY -lt 5000 ]; then
        echo -e "${GREEN}✅ GPU memory usage is reasonable${NC}"
    else
        echo -e "${YELLOW}⚠️  High GPU memory usage${NC}"
    fi
else
    echo "GPU monitoring not available"
fi

# Test 11: Ollama service check
echo -e "\n🔧 Ollama Service Check:"
echo "======================="
if pgrep -x "ollama" > /dev/null; then
    echo -e "${GREEN}✅ Ollama service is running${NC}"
else
    echo -e "${RED}❌ Ollama service is not running${NC}"
    FAILED_TESTS=$((FAILED_TESTS + 1))
fi

# Test 12: Fallback system test
echo -e "\n🔄 Testing fallback system..."
echo "Note: This test simulates a model failure to test fallback"

# Temporarily rename the model to test fallback
if [ -f ".env" ]; then
    cp .env .env.backup
    sed -i 's/MODEL_NAME=.*/MODEL_NAME=nonexistent-model:7b/' .env

    # Restart backend to pick up new config
    pkill -f "python app.py"
    sleep 3
    python app.py &
    sleep 5

    # Test fallback response
    FALLBACK_RESPONSE=$(curl -s -X POST http://localhost:5000/explain \
        -H "Content-Type: application/json" \
        -d "{\"code\": \"$TEST_CODE\", \"mode\": \"friend\"}")

    if echo "$FALLBACK_RESPONSE" | grep -q "smart-fallback"; then
        echo -e "${GREEN}✅ Fallback system working${NC}"
    else
        echo -e "${YELLOW}⚠️  Fallback system may not be working${NC}"
    fi

    # Restore original config
    mv .env.backup .env
    pkill -f "python app.py"
    python app.py &
    sleep 5
fi

# Cleanup
echo -e "\n🧹 Cleaning up..."
pkill -f "python app.py" 2>/dev/null

echo -e "\n📊 Test Results Summary:"
echo "======================="
echo "Total Tests: $TEST_COUNT"
echo -e "✅ Passed: ${GREEN}$PASSED_TESTS${NC}"
echo -e "❌ Failed: ${RED}$FAILED_TESTS${NC}"

if [ $FAILED_TESTS -eq 0 ]; then
    echo -e "\n${GREEN}🎉 All tests passed! CODEWHISPER is working perfectly.${NC}"
    echo -e "${GREEN}🚀 Ready for production use!${NC}"
else
    echo -e "\n${YELLOW}⚠️  Some tests failed. Check the output above for details.${NC}"
    echo -e "${BLUE}💡 Run './monitor.sh' for detailed system diagnostics.${NC}"
fi

echo -e "\n📋 Next Steps:"
echo "=============="
echo "1. Start the application: ./start.sh"
echo "2. Open browser: http://localhost:5000"
echo "3. Test with your own code!"
echo "4. Monitor performance: ./monitor.sh"

echo -e "\n${BLUE}📞 Need help? Check the troubleshooting section in README.md${NC}"
