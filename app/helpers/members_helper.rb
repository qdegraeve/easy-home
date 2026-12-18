module MembersHelper
  # "Gestionnaire", "Membre", "Invité", or "Invité en lecture seule" (ADR 0024).
  def member_role_label(member)
    t("households.index.roles.#{member.read_only? ? :guest_read_only : member.role}")
  end

  # What a household of the switcher says of the account in it: its role, and for a guest its period ("Invité · jusqu'au
  # 4 janvier", "Invité · à partir du 4 janvier", "Invité · terminé").
  def member_period_label(member)
    label = member_role_label(member)
    return label unless member.guest?

    case member.access_period_state
    when :upcoming
      t("households.switchers.show.upcoming", role: label, date: l(member.access_starts_on, format: :long_day_month))
    when :over then t("households.switchers.show.over", role: label)
    else
      return label unless member.access_ends_on

      t("households.switchers.show.until", role: label, date: l(member.access_ends_on, format: :long_day_month))
    end
  end
end
