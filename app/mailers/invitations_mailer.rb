# The invitation to join a household (ADR 0020): sent to the address the manager typed. The token is passed here and
# never stored (only its digest is), so the e-mail is sent right away rather than through a job.
class InvitationsMailer < ApplicationMailer
  def invite(invitation, token)
    @invitation = invitation
    @url = invitation_url(token)
    @household = invitation.household_member.household
    @inviter = invitation.created_by&.display_name
    mail subject: t(".subject", household: @household.name), to: invitation.email
  end

  # A sponsorship (ADR 0024): an account to create, for one's own household.
  def sponsor(invitation, token)
    @invitation = invitation
    @url = invitation_url(token)
    @inviter = invitation.created_by&.display_name
    mail subject: t(".subject"), to: invitation.email
  end
end
