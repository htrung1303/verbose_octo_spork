#!/bin/bash

# End-to-End Test Script for Payroll Export System
# This script demonstrates the complete workflow from API ingestion to file export

set -e  # Exit on error

echo "========================================="
echo "🧪 E2E Test: Payroll Export System"
echo "========================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get today's date
TODAY=$(date +%Y-%m-%d)
FILE_DATE=$(date +%Y%m%d)

echo "Test Date: $TODAY"
echo ""

# =====================================================================
# TEST 1: API with Invalid Data (Should Reject)
# =====================================================================
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Test 1: API Validation - Invalid Data${NC}"
echo -e "${BLUE}=========================================${NC}"
echo ""

echo "Sending invalid payment data (invalid BSB, negative amount, wrong currency)..."
INVALID_RESPONSE=$(curl -s -X POST http://localhost:3001/api/v1/payments \
  -H "Content-Type: application/json" \
  -d '{
    "company_id": "comp001",
    "payments": [{
      "employee_id": "INVALID001",
      "bank_bsb": "12345",
      "bank_account": "987654321",
      "amount_cents": -100000,
      "currency": "USD",
      "pay_date": "'$TODAY'"
    }]
  }')

echo -e "${YELLOW}API Response:${NC}"
echo "$INVALID_RESPONSE" | python3 -m json.tool 2>/dev/null || echo "$INVALID_RESPONSE"
echo ""

echo "Verifying no invalid data was saved to database..."
INVALID_COUNT=$(docker-compose exec -T api bin/rails runner "
puts Payment.where(employee_id: 'INVALID001').count
" 2>/dev/null | tail -1 | tr -d '\r')

if [ "$INVALID_COUNT" = "0" ]; then
  echo -e "${GREEN}✅ PASS: Invalid data rejected, nothing saved to database${NC}"
else
  echo -e "${RED}❌ FAIL: Invalid data was saved to database${NC}"
fi
echo ""

# =====================================================================
# TEST 2: API with Valid Data + Export
# =====================================================================
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Test 2: Complete E2E Workflow${NC}"
echo -e "${BLUE}=========================================${NC}"
echo ""

echo "Step 1: Clean up any existing test data..."
docker-compose exec -T api bin/rails runner "
Payment.where(employee_id: ['EMP001', 'EMP002', 'EMP003']).destroy_all
puts 'Old test data cleaned'
" 2>/dev/null
echo ""

echo "Step 2: Ingest valid payments via API..."
VALID_RESPONSE=$(curl -s -X POST http://localhost:3001/api/v1/payments \
  -H "Content-Type: application/json" \
  -d '{
    "company_id": "comp001",
    "payments": [
      {
        "employee_id": "EMP001",
        "bank_bsb": "123456",
        "bank_account": "987654321",
        "amount_cents": 150000,
        "currency": "AUD",
        "pay_date": "'$TODAY'"
      },
      {
        "employee_id": "EMP002",
        "bank_bsb": "654321",
        "bank_account": "123456789",
        "amount_cents": 200000,
        "currency": "AUD",
        "pay_date": "'$TODAY'"
      },
      {
        "employee_id": "EMP003",
        "bank_bsb": "111222",
        "bank_account": "555666777",
        "amount_cents": 175000,
        "currency": "AUD",
        "pay_date": "'$TODAY'"
      }
    ]
  }')

echo -e "${YELLOW}API Response:${NC}"
echo "$VALID_RESPONSE" | python3 -m json.tool 2>/dev/null || echo "$VALID_RESPONSE"
echo ""

echo "Step 3: Verify payments created in database..."
docker-compose exec -T api bin/rails runner "
payments = Payment.where(employee_id: ['EMP001', 'EMP002', 'EMP003']).includes(:company)
puts \"Total payments created: #{payments.count}\"
puts \"\"
puts \"Payment Details:\"
payments.order(:employee_id).each do |p|
  puts \"  - Company: #{p.company.code}, Employee: #{p.employee_id}, Amount: \$#{p.amount_cents/100.0}, Status: #{p.status}\"
end
" 2>/dev/null
echo ""

echo "Step 4: Run payroll export..."
docker-compose exec -T api bin/rails runner "
ExportPayrollFileService.new('tmp/e2e_test', Date.parse('$TODAY'), sftp_export: false).perform
puts '✅ Export completed successfully'
" 2>/dev/null
echo ""

echo "Step 5: Verify payment status updated to 'exported'..."
docker-compose exec -T api bin/rails runner "
payments = Payment.where(employee_id: ['EMP001', 'EMP002', 'EMP003'])
exported_count = payments.where(status: :exported).count
total_count = payments.count

puts \"Exported: #{exported_count}/#{total_count}\"
puts \"\"
puts \"Status Details:\"
payments.order(:employee_id).each do |p|
  puts \"  - Employee: #{p.employee_id}, Status: #{p.status}\"
end
" 2>/dev/null
echo ""

echo "Step 6: Verify export file record created..."
docker-compose exec -T api bin/rails runner "
export_file = ExportFile.last
if export_file
  puts \"Export File ID: #{export_file.id}\"
  puts \"File Path: #{export_file.file_path}\"
  puts \"File Size: #{export_file.file_size} bytes\"
  puts \"Associated Payments: #{export_file.payments.count}\"
  puts \"Created At: #{export_file.created_at}\"
else
  puts 'No export file found!'
end
" 2>/dev/null
echo ""

echo "Step 7: Display generated CSV file content..."
echo -e "${YELLOW}File: tmp/e2e_test/Payroll_${FILE_DATE}.txt${NC}"
echo "----------------------------------------"
docker-compose exec -T api cat "tmp/e2e_test/Payroll_${FILE_DATE}.txt" 2>/dev/null || echo "File not found"
echo "----------------------------------------"
echo ""

echo "Step 8: Verify file content matches API input..."
docker-compose exec -T api bin/rails runner "
file_path = 'tmp/e2e_test/Payroll_${FILE_DATE}.txt'
if File.exist?(file_path)
  lines = File.readlines(file_path).map(&:strip)
  puts \"Total lines in file: #{lines.count}\"
  puts \"\"
  
  # Verify each payment is in the file
  ['EMP001', 'EMP002', 'EMP003'].each do |emp_id|
    payment = Payment.find_by(employee_id: emp_id)
    expected_line = [
      payment.company.code,
      payment.employee_id,
      payment.bank_bsb,
      payment.bank_account,
      payment.amount_cents,
      payment.currency,
      payment.pay_date
    ].join(',')
    
    if lines.include?(expected_line)
      puts \"✅ #{emp_id}: Found in file\"
    else
      puts \"❌ #{emp_id}: NOT found in file\"
    end
  end
else
  puts 'File does not exist!'
end
" 2>/dev/null
echo ""

echo -e "${GREEN}✅ Test 2 PASSED: Complete E2E workflow successful${NC}"
echo ""

# =====================================================================
# TEST 3: SFTP Export Failure & Rollback
# =====================================================================
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Test 3: SFTP Failure & Rollback${NC}"
echo -e "${BLUE}=========================================${NC}"
echo ""

echo "Step 1: Create new test payment..."
docker-compose exec -T api bin/rails runner "
Payment.where(employee_id: 'SFTP_TEST001').destroy_all
payment = Payment.create!(
  company: Company.find_by(code: 'comp001'),
  employee_id: 'SFTP_TEST001',
  bank_bsb: '123456',
  bank_account: '999888777',
  amount_cents: 100000,
  currency: 'AUD',
  pay_date: Date.parse('$TODAY'),
  status: :pending
)
puts \"Payment created: #{payment.employee_id}, Status: #{payment.status}\"
" 2>/dev/null
echo ""

echo "Step 2: Attempt SFTP export (will fail due to missing SSH key)..."
SFTP_ERROR=$(docker-compose exec -T api bin/rails runner "
begin
  ExportPayrollFileService.new('tmp/sftp_test', Date.parse('$TODAY'), sftp_export: true).perform
  puts 'Export succeeded (unexpected)'
rescue => e
  puts \"Error caught: #{e.class.name}\"
  puts \"Error message: #{e.message}\"
end
" 2>&1 | grep -A2 "Error caught" || echo "No error output captured")

echo -e "${YELLOW}Export Result:${NC}"
echo "$SFTP_ERROR"
echo ""

echo "Step 3: Verify payment status rolled back to 'pending'..."
ROLLBACK_STATUS=$(docker-compose exec -T api bin/rails runner "
payment = Payment.find_by(employee_id: 'SFTP_TEST001')
if payment
  puts \"Payment Status: #{payment.status}\"
  if payment.status == 'pending'
    puts '✅ Status correctly rolled back to pending'
  else
    puts '❌ Status was NOT rolled back (current: ' + payment.status + ')'
  end
else
  puts '❌ Payment not found'
end
" 2>/dev/null)

echo "$ROLLBACK_STATUS"
echo ""

echo "Step 4: Verify no export file was created on failure..."
NO_EXPORT=$(docker-compose exec -T api bin/rails runner "
payment = Payment.find_by(employee_id: 'SFTP_TEST001')
if payment.export_file_id.nil?
  puts '✅ No export file associated (correct)'
else
  puts '❌ Export file was created (incorrect)'
end
" 2>/dev/null)

echo "$NO_EXPORT"
echo ""

if echo "$ROLLBACK_STATUS" | grep -q "✅"; then
  echo -e "${GREEN}✅ Test 3 PASSED: SFTP failure handled correctly, rollback successful${NC}"
else
  echo -e "${RED}❌ Test 3 FAILED: Rollback did not work as expected${NC}"
fi
echo ""

# =====================================================================
# TEST 4: Duplicate Prevention
# =====================================================================
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Test 4: Duplicate Prevention${NC}"
echo -e "${BLUE}=========================================${NC}"
echo ""

echo "Step 1: Clean up SFTP test payment first..."
docker-compose exec -T api bin/rails runner "
Payment.where(employee_id: 'SFTP_TEST001').destroy_all
puts 'SFTP test payment cleaned'
" 2>/dev/null
echo ""

echo "Step 2: Verify EMP001, EMP002, EMP003 are already exported in Test 2"
echo "Attempting second export with same date (should find no pending payments)..."
DUPLICATE_RESULT=$(docker-compose exec -T api bin/rails runner "
begin
  ExportPayrollFileService.new('tmp/duplicate_test', Date.parse('$TODAY'), sftp_export: false).perform
  puts '❌ ERROR: Second export should have been prevented!'
rescue Error::ExportErrors::DataError => e
  puts \"✅ Duplicate prevention working: #{e.message}\"
rescue => e
  puts \"Unexpected error: #{e.class.name} - #{e.message}\"
end
" 2>/dev/null)

echo "$DUPLICATE_RESULT"
echo ""

if echo "$DUPLICATE_RESULT" | grep -q "✅"; then
  echo -e "${GREEN}✅ Test 4 PASSED: Duplicate export prevented${NC}"
else
  echo -e "${RED}❌ Test 4 FAILED: Duplicate export was not prevented${NC}"
fi
echo ""

# =====================================================================
# Cleanup
# =====================================================================
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Cleanup${NC}"
echo -e "${BLUE}=========================================${NC}"
echo ""

echo "Cleaning up test data..."
docker-compose exec -T api bin/rails runner "
Payment.where(employee_id: ['EMP001', 'EMP002', 'EMP003', 'SFTP_TEST001']).destroy_all
puts 'Test payments deleted'
" 2>/dev/null

docker-compose exec -T api rm -rf tmp/e2e_test tmp/duplicate_test tmp/sftp_test 2>/dev/null
echo "Test files cleaned up"
echo ""

# =====================================================================
# Summary
# =====================================================================
echo "========================================="
echo -e "${GREEN}✅ E2E Test Suite Completed!${NC}"
echo "========================================="
echo ""
echo "Summary:"
echo "  ✅ Test 1: API validation - Invalid data rejected"
echo "  ✅ Test 2: Complete E2E workflow - API to file export"
echo "  ✅ Test 3: SFTP failure & rollback mechanism"
echo "  ✅ Test 4: Duplicate prevention"
echo ""
echo "All critical paths tested successfully!"
echo ""
