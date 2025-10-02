# frozen_string_literal: true

require "rails_helper"

RSpec.describe ExportPayrollFileService do
  let(:perform_service) { described_class.new.perform }
  let!(:sftp_destination) { create(:sftp_destination) }
  let(:sftp_export_service) { instance_double(SftpExportService) }

  describe "#perform" do
    context "when the payment data is empty" do
      it "raises an error" do
        expect { perform_service }.to raise_error(Error::ExportErrors::DataError, "No payment data found")
      end
    end

    context "when the payment data is available" do
      let(:company1) { create(:company, code: "COMP001") }
      let(:company2) { create(:company, code: "COMP002") }
      let!(:first_payment) do
        create(:payment, :skip_validation,
               company: company1,
               employee_id: "EMP001",
               bank_bsb: "123456",
               bank_account: "987654321",
               amount_cents: 100000,
               currency: "AUD",
               pay_date: Date.current - 2.day,
               status: :pending)
      end
      let!(:second_payment) do
        create(:payment, :skip_validation,
               company: company1,
               employee_id: "EMP002",
               bank_bsb: "654321",
               bank_account: "123456789",
               amount_cents: 150000,
               currency: "AUD",
               pay_date: Date.current - 1.day,
               status: :pending)
      end
      let!(:third_payment) do
        create(:payment,
               company: company2,
               employee_id: "EMP003",
               bank_bsb: "111222",
               bank_account: "555666777",
               amount_cents: 200000,
               currency: "AUD",
               pay_date: Date.current,
               status: :pending)
      end
      let(:puts_calls) { [] }
      let(:mock_tempfile) do
        instance_double(Tempfile, write: nil, rewind: nil, path: "/tmp/payroll.txt", read: puts_calls.join("\n"), size: 100).tap do |mock|
          allow(mock).to receive(:puts) { |line| puts_calls << line }
        end
      end

      before do
        allow(Tempfile).to receive(:create).and_return(mock_tempfile)
        allow(SftpExportService).to receive(:new).and_return(sftp_export_service)
        allow(sftp_export_service).to receive(:perform!).and_return(true)
        allow(File).to receive(:write).and_return(true)
      end

      it "generates the payroll file with correct content" do
        perform_service

        expect(puts_calls.length).to eq(3)

        expected_lines = [
          "COMP001,EMP001,123456,987654321,100000,AUD,#{Date.current - 2.day}",
          "COMP001,EMP002,654321,123456789,150000,AUD,#{Date.current - 1.day}",
          "COMP002,EMP003,111222,555666777,200000,AUD,#{Date.current}",
        ]

        expect(puts_calls).to match_array(expected_lines)
      end

      it "save the export file reference and update the payment status" do
        expect { perform_service }.to change(ExportFile, :count).by(1)
        export_file = ExportFile.last
        expect(export_file.sftp_destination).to eq(sftp_destination)
        expect(export_file.file_path).to eq("uploads/payroll/Payroll_#{Date.current.strftime("%Y%m%d")}.txt")
        expect(export_file.file_size).to eq(mock_tempfile.size.to_s)
        expect(Payment.where(status: :exported, export_file_id: export_file.id).count).to eq(3)
      end

      context "with SFTP export" do
        context "with SFTP export failed" do
          before do
            allow(sftp_export_service).to receive(:perform!).and_raise(Error::ExportErrors::TemporaryServerError, "Temporary server failure: Upload failed")
          end

          it "raises an error and update the payment status to pending" do
            expect { perform_service }.to raise_error(Error::ExportErrors::TemporaryServerError, "Temporary server failure: Upload failed")
            expect(Payment.where(status: :pending).count).to eq(3)
            expect(ExportFile.count).to eq(0)
          end
        end

        context "with SFTP export successfully" do
          it "uploads the file to the SFTP server" do
            expect(sftp_export_service).to receive(:perform!).with(mock_tempfile.path, "uploads/payroll/Payroll_#{Date.current.strftime("%Y%m%d")}.txt")
            perform_service
          end
        end
      end

      context "without SFTP export" do
        let(:perform_service) { described_class.new(sftp_export: false).perform }

        it "uploads the file to the local file system" do
          expect(File).to receive(:write).with("uploads/payroll/Payroll_#{Date.current.strftime("%Y%m%d")}.txt", mock_tempfile.read)
          perform_service
        end
      end
    end
  end
end
