module Invitations
  # "Parrainer quelqu'un" (ADR 0024): an admin e-mails a link that creates an account for this address only, without
  # any household: the person then creates their own. An address that already has an account, or a link still usable,
  # is refused. The token is in the e-mail only, sent right away; not sent, nothing is kept.
  class Sponsor
    include Dry::Monads[:result, :do]

    def call(created_by:, email:)
      invitation = Invitation.new(created_by:, email:).renew_token
      yield validate(invitation)
      invitation.save!

      Invitations::Send.new.call(invitation:).or { |failure| invitation.destroy! && Failure(failure) }
    end

    private

    def validate(invitation)
      return Failure[:invalid, invitation] unless invitation.valid?

      invitation.errors.add(:email, :already_registered) if User.exists?(email: invitation.email)
      invitation.errors.add(:email, :already_sponsored) if Invitation.sponsorships.usable.exists?(email: invitation.email)
      invitation.errors.none? ? Success(invitation) : Failure[:invalid, invitation]
    end
  end
end
