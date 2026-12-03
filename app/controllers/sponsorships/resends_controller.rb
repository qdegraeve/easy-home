module Sponsorships
  # "Renvoyer" a sponsorship (ADR 0024): a new link, e-mailed again; the previous one stops working.
  class ResendsController < ApplicationController
    def create
      invitation = policy_scope(Invitation, policy_scope_class: SponsorshipPolicy::Scope).find(params[:sponsorship_id])
      authorize invitation, :renew?, policy_class: SponsorshipPolicy
      result = Invitations::Renew.new.call(invitation:)

      if result.success?
        redirect_to sponsorships_path, notice: t(".success", email: invitation.email)
      else
        redirect_to sponsorships_path, alert: t(".#{result.failure.first}")
      end
    end
  end
end
