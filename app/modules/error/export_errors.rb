# frozen_string_literal: true

module Error
  module ExportErrors
    class ExportError < StandardError; end

    class RetryableError < ExportError; end
    class PermanentError < ExportError; end

    class NetworkError < RetryableError; end
    class TemporaryServerError < RetryableError; end
    class TemporaryFileSystemError < RetryableError; end

    class AuthenticationError < PermanentError; end
    class ConfigurationError < PermanentError; end
    class DataError < PermanentError; end
    class PermissionError < PermanentError; end
  end
end
