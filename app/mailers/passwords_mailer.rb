class PasswordsMailer < ApplicationMailer
  # The link is built once: its token carries its expiry, so the HTML and the text parts give the same one.
  def reset(user)
    @user = user
    @url = edit_password_url(user.password_reset_token)
    mail subject: t(".subject"), to: user.email
  end
end
