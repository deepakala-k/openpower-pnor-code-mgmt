#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# Copyright (C) 2024 IBM Corporation
#
# Test script for validate_dtb utility

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEST_DIR="${SCRIPT_DIR}/test_dtb_files"
VALIDATE_DTB="${1:-validate_dtb}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

passed=0
failed=0

echo "Testing validate_dtb utility..."
echo "Using validator: ${VALIDATE_DTB}"
echo ""

# Create test directory
mkdir -p "${TEST_DIR}"

# Cleanup function
cleanup() {
    rm -rf "${TEST_DIR}"
}
trap cleanup EXIT

# Test 1: Empty file
echo -n "Test 1: Empty file (should fail)... "
touch "${TEST_DIR}/empty.dtb"
if ! ${VALIDATE_DTB} "${TEST_DIR}/empty.dtb" > /dev/null 2>&1; then
    echo -e "${GREEN}PASS${NC}"
    ((passed++))
else
    echo -e "${RED}FAIL${NC}"
    ((failed++))
fi

# Test 2: File with all zeros
echo -n "Test 2: File with all zeros (should fail)... "
dd if=/dev/zero of="${TEST_DIR}/zeros.dtb" bs=1024 count=1 > /dev/null 2>&1
if ! ${VALIDATE_DTB} "${TEST_DIR}/zeros.dtb" > /dev/null 2>&1; then
    echo -e "${GREEN}PASS${NC}"
    ((passed++))
else
    echo -e "${RED}FAIL${NC}"
    ((failed++))
fi

# Test 3: File with random data (should fail)
echo -n "Test 3: File with random data (should fail)... "
dd if=/dev/urandom of="${TEST_DIR}/random.dtb" bs=1024 count=1 > /dev/null 2>&1
if ! ${VALIDATE_DTB} "${TEST_DIR}/random.dtb" > /dev/null 2>&1; then
    echo -e "${GREEN}PASS${NC}"
    ((passed++))
else
    echo -e "${RED}FAIL${NC}"
    ((failed++))
fi

# Test 4: Invalid magic number
echo -n "Test 4: File with invalid magic (should fail)... "
printf '\x00\x00\x00\x00' > "${TEST_DIR}/bad_magic.dtb"
dd if=/dev/urandom bs=1020 count=1 >> "${TEST_DIR}/bad_magic.dtb" 2>/dev/null
if ! ${VALIDATE_DTB} "${TEST_DIR}/bad_magic.dtb" > /dev/null 2>&1; then
    echo -e "${GREEN}PASS${NC}"
    ((passed++))
else
    echo -e "${RED}FAIL${NC}"
    ((failed++))
fi

# Test 5: Non-existent file
echo -n "Test 5: Non-existent file (should fail)... "
if ! ${VALIDATE_DTB} "${TEST_DIR}/nonexistent.dtb" > /dev/null 2>&1; then
    echo -e "${GREEN}PASS${NC}"
    ((passed++))
else
    echo -e "${RED}FAIL${NC}"
    ((failed++))
fi

# Test 6: Create a minimal valid DTB if dtc is available
if command -v dtc > /dev/null 2>&1; then
    echo -n "Test 6: Valid minimal DTB (should pass)... "
    cat > "${TEST_DIR}/minimal.dts" << 'EOF'
/dts-v1/;

/ {
    compatible = "test";
    #address-cells = <1>;
    #size-cells = <1>;
};
EOF
    if dtc -O dtb -o "${TEST_DIR}/minimal.dtb" "${TEST_DIR}/minimal.dts" > /dev/null 2>&1; then
        if ${VALIDATE_DTB} "${TEST_DIR}/minimal.dtb" > /dev/null 2>&1; then
            echo -e "${GREEN}PASS${NC}"
            ((passed++))
        else
            echo -e "${RED}FAIL${NC}"
            ((failed++))
        fi
    else
        echo -e "${YELLOW}SKIP (dtc compilation failed)${NC}"
    fi
else
    echo -e "${YELLOW}Test 6: Skipped (dtc not available)${NC}"
fi

echo ""
echo "================================"
echo "Test Results:"
echo "  Passed: ${passed}"
echo "  Failed: ${failed}"
echo "================================"

if [ ${failed} -eq 0 ]; then
    echo -e "${GREEN}All tests passed!${NC}"
    exit 0
else
    echo -e "${RED}Some tests failed!${NC}"
    exit 1
fi

# Made with Bob
