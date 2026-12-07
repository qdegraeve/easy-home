module Admin
  # The sponsorships not used yet (ADR 0024, 0025): sent again with a new link, or cancelled. Invitations to a
  # household are managed by its managers, not here.
  class InvitationsController < Admin::ApplicationController
    def resend
      result = Invitations::Renew.new.call(invitation: requested_resource)
      if result.success?
        redirect_to admin_invitations_path, notice: t(".success", email: requested_resource.email)
      else
        redirect_to admin_invitations_path, alert: t(".#{result.failure.first}")
      end
    end

    private

    def scoped_resource
      Invitation.sponsorships.usable.includes(:created_by)
    end
  end
end
