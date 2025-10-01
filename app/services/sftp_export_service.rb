# frozen_string_literal: true

require "net/sftp"

class SftpExportService
  include Error::ExportErrors

  def initialize(host, port, username)
    @host = host
    @port = port
    @username = username
  end

  def perform!(local_path, remote_path)
    validate_sftp_config!(local_path, remote_path)

    Net::SFTP.start(@host, @username, port: @port, keys: ENV["SFTP_PUBLIC_KEY_PATH"], keys_only: true) do |sftp|
      sftp.upload!(local_path, remote_path)
    end
  rescue => e
    categorize_and_raise_error(e)
  end

  private

    def validate_sftp_config!(local_path, remote_path)
      raise ConfigurationError, "Local file path is required" if local_path.blank?
      raise ConfigurationError, "Remote file path is required" if remote_path.blank?
      raise ConfigurationError, "SFTP host is required" if @host.blank?
      raise ConfigurationError, "SFTP username is required" if @username.blank?
      raise ConfigurationError, "SFTP public key path not configured" if ENV["SFTP_PUBLIC_KEY_PATH"].blank?
    end

    def categorize_and_raise_error(error)
      Rails.logger.error("SFTP export failed: #{error.class} - #{error.message}")

      case error
      when Errno::ECONNREFUSED, Errno::ETIMEDOUT, Errno::EHOSTUNREACH,
           Errno::ENETUNREACH, SocketError, Net::SSH::ConnectionTimeout, Net::SSH::Disconnect
        raise NetworkError, "Network connection failed: #{error.message}"
      when Net::SSH::AuthenticationFailed
        raise AuthenticationError, "SFTP authentication failed: #{error.message}"
      when Net::SFTP::StatusException
        handle_sftp_status_error(error)
      when Errno::EACCES
        raise PermissionError, "Permission denied: #{error.message}"
      when Errno::ENOENT
        raise ConfigurationError, "File or directory not found: #{error.message}"
      when Errno::ENOSPC, Errno::EMFILE, Errno::ENFILE
        raise TemporaryFileSystemError, "Temporary file system issue: #{error.message}"
      else
        raise RetryableError, "Unknown SFTP error: #{error.message}"
      end
    end

    def handle_sftp_status_error(error)
      case error.code
      when 2  # SSH_FX_NO_SUCH_FILE
        raise ConfigurationError, "Remote directory does not exist: #{error.message}"
      when 3  # SSH_FX_PERMISSION_DENIED
        raise PermissionError, "Permission denied on remote server: #{error.message}"
      when 4  # SSH_FX_FAILURE
        raise TemporaryServerError, "Temporary server failure: #{error.message}"
      when 8  # SSH_FX_OP_UNSUPPORTED
        raise TemporaryServerError, "Operation not supported (may be temporary): #{error.message}"
      else
        raise RetryableError, "SFTP status error (#{error.code}): #{error.message}"
      end
    end
end
