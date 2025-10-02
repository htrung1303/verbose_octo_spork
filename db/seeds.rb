# frozen_string_literal: true

# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

puts "🌱 Seeding database..."

# Create Companies
puts "Creating companies..."

companies_data = [
  { code: "comp001", name: "Acme Corporation" },
  { code: "comp002", name: "Global Tech Solutions" },
  { code: "comp003", name: "Innovative Systems Ltd" },
  { code: "comp004", name: "Digital Dynamics Inc" },
  { code: "comp005", name: "Future Enterprises" },
  { code: "comp006", name: "Prime Industries" },
  { code: "comp007", name: "Stellar Communications" },
  { code: "comp008", name: "Advanced Analytics Co" },
  { code: "comp009", name: "NextGen Solutions" },
  { code: "comp010", name: "Quantum Innovations" },
]

companies_data.each do |company_attrs|
  company = Company.find_or_create_by!(code: company_attrs[:code]) do |c|
    c.name = company_attrs[:name]
  end

  puts "  ✅ #{company.code} - #{company.name}"
end

puts "✨ Seeding completed!"
puts "📊 Created #{Company.count} companies"

puts "Creating sftp destinations..."

sftp_destinations_data = [
  { name: "SFTP Destination 1", host: "43.207.133.25", port: 22, username: "ec2-user" },
]

sftp_destinations_data.each do |sftp_destination_attrs|
  sftp_destination = SftpDestination.find_or_create_by!(name: sftp_destination_attrs[:name]) do |sd|
    sd.host = sftp_destination_attrs[:host]
    sd.port = sftp_destination_attrs[:port]
    sd.username = sftp_destination_attrs[:username]
  end
end
