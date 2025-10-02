# frozen_string_literal: true

require "rails_helper"

RSpec.describe SftpExportService do
  let(:host) { "test.com" }
  let(:port) { 22 }
  let(:username) { "test" }
  let(:file_path) { "test.txt" }
  let(:remote_path) { "inbound/test.txt" }
  let(:sftp_response_double) { Object.new }

  let(:perform_service) { described_class.new(host, port, username).perform!(file_path, remote_path) }

  describe "#perform" do
    context "when the SFTP session is opened successfully" do
      let(:sftp_session) { instance_double(Net::SFTP::Session) }

      before do
        allow(Net::SFTP).to receive(:start).with(host, username, port: port, keys: ENV["SFTP_PUBLIC_KEY_PATH"], keys_only: true).and_yield(sftp_session)
      end

      context "with the file upload successfully" do
        before do
          allow(sftp_session).to receive(:upload!).and_return(true)
        end

        it "uploads the file to the SFTP server" do
          expect(perform_service).to be_truthy
        end
      end

      context "with the file upload failed" do
        before do
          def sftp_response_double.code; 1 end
          def sftp_response_double.message; "Upload failed" end
          allow(sftp_session).to receive(:upload!).and_raise(Net::SFTP::StatusException.new(sftp_response_double))
        end

        it "raises an error" do
          expect { perform_service }.to raise_error(Error::ExportErrors::RetryableError)
        end
      end
    end

    context "when the SFTP session is not opened" do
      before do
        allow(Net::SFTP).to receive(:start).with(host, username, port: port, keys: ENV["SFTP_PUBLIC_KEY_PATH"], keys_only: true).and_raise(Net::SSH::AuthenticationFailed)
      end

      it "raises an error" do
        expect { perform_service }.to raise_error(Error::ExportErrors::PermanentError)
      end
    end
  end
end
