module Accounts
  # The account created from an invitation link (ADR 0019, 0020, 0024): with the e-mail of the invitation, never one
  # from the form (clicking the link proved it), a first name and a confirmed password.
  #
  #   account: { name:, password:, password_confirmation: }
  class CreateFromInvitation
    include Dry::Monads[:result]

    def call(invitation:, account:)
      attributes = account.to_h.slice(:name, :password).merge(email: invitation.email)
      # The confirmation is required: missing, it does not match.
      user = User.new(attributes.merge(password_confirmation: account.to_h[:password_confirmation].to_s))
      user.errors.add(:password, :blank) if user.password.blank?
      user.save if user.errors.none?
      user.persisted? ? Success(user) : Failure[:invalid_account, user]
    end
  end
end
