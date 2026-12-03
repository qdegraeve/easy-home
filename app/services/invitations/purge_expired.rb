module Invitations
  # Deletes the places still reserved by an expired invitation: nobody can take them any more; an expired sponsorship
  # goes itself (ADR 0024). An accepted invitation stays, with its place. Each invitation is locked and checked again, like Accept and Renew lock it: one renewed
  # ("Nouveau lien") or accepted meanwhile stays.
  class PurgeExpired
    include Dry::Monads[:result]

    def call
      purged = Invitation.where(accepted_at: nil, expires_at: ...Time.current).find_each.count do |invitation|
        invitation.with_lock do
          next false if invitation.accepted_at || invitation.usable?
          next invitation.destroy! if invitation.sponsorship?

          place = invitation.household_member
          next false unless place.pending?

          place.destroy!
        end
      end
      Success(purged)
    end
  end
end
