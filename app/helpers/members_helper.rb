module MembersHelper
  # "Gestionnaire", "Membre", "Invité", or "Invité en lecture seule" (ADR 0024).
  def member_role_label(member)
    t("households.index.roles.#{member.read_only? ? :guest_read_only : member.role}")
  end
end
