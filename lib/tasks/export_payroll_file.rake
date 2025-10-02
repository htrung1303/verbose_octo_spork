# frozen_string_literal: true

namespace :payroll_file do
  desc "Export payroll file"
  task :export, [:path, :time, :sftp_export] => :environment do |_, args|
    path = args[:path]
    time = args[:time]
    sftp_export = args[:sftp_export] == "true"

    $stdout.puts <<~MSG
      Please confirm the following information:
        - Path: #{path}
        - Time (YYYY-MM-DD): #{time}
        - SFTP export (true/false): #{args[:sftp_export]}

      If you want to continue the export, please enter "Y/y".
    MSG
    input = $stdin.gets.chomp

    if input.downcase != "y"
      $stdout.puts "Export is canceled."
      exit
    end

    ExportPayrollFileService.new(path, time, sftp_export: sftp_export).perform
  end
end
