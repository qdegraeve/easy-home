require "io/console"

namespace :accounts do
  desc "Creates an account (the household is then created in the app): bin/rails accounts:create EMAIL=me@example.com"
  task create: :environment do
    email = ENV.fetch("EMAIL") { abort "EMAIL is missing" }

    if $stdin.tty?
      password = IO.console.getpass("Password: ")
      abort "Passwords do not match" unless IO.console.getpass("Confirmation: ") == password
    else
      password = $stdin.gets.to_s.chomp
    end

    user = User.new(email:, password:)
    abort "Failed: #{user.errors.full_messages.to_sentence}" unless user.save

    puts "Account created: #{user.email}"
  end

  desc "Allows or forbids the AI to an account (it runs on the owner's Claude plan, ADR 0008): " \
       "bin/rails accounts:ai EMAIL=me@example.com ENABLED=1"
  task ai: :environment do
    email = ENV.fetch("EMAIL") { abort "EMAIL is missing" }
    enabled = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLED") { abort "ENABLED is missing (1 or 0)" })
    user = User.find_by(email: email.strip.downcase) || abort("No account for #{email}")

    user.update!(ai_enabled: enabled)
    puts "AI #{enabled ? "allowed" : "forbidden"} for #{user.email}"
  end
end
