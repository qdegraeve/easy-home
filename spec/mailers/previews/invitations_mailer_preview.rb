# The invitation e-mails, at /rails/mailers in development, from records built in memory: nothing is saved.
class InvitationsMailerPreview < ActionMailer::Preview
  def invite
    household = Household.new(name: "La case des Lilas")
    member = HouseholdMember.new(household:, role: :member)
    InvitationsMailer.invite(invitation(household_member: member), "preview-token")
  end

  def sponsor
    InvitationsMailer.sponsor(invitation, "preview-token")
  end

  private

  def invitation(household_member: nil)
    Invitation.new(
      email: "camille@example.com",
      household_member:,
      created_by: User.new(name: "Alex", email: "alex@example.com"),
      expires_at: Invitation::VALIDITY.from_now
    )
  end
end
