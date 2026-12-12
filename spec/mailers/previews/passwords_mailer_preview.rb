# The password reset e-mail, at /rails/mailers in development, for a user built in memory: nothing is saved.
class PasswordsMailerPreview < ActionMailer::Preview
  def reset
    PasswordsMailer.reset(User.new(id: 0, email: "alex@example.com", password: "passwordpassword"))
  end
end
