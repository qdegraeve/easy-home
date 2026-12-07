module Invitations
  # Creating one's account from a sponsorship link (ADR 0024): the account of the address sponsored, signed in by the
  # controller, with no household yet. The invitation is locked: two taps create one account.
  class AcceptSponsorship
    include Dry::Monads[:result, :do]

    # account: { name:, password:, password_confirmation: }
    def call(token:, account:)
      ActiveRecord::Base.transaction do
        invitation = yield find(token)
        user = yield Accounts::CreateFromInvitation.new.call(invitation:, account:)

        invitation.update!(accepted_at: Time.current)
        Success(user)
      end
    end

    private

    def find(token)
      invitation = Invitation.sponsorships.lock.find_usable(token)
      invitation ? Success(invitation) : Failure[:unusable]
    end
  end
end
