# A practical information of the household (UX review v3, "Infos pratiques"): a kind of the catalogue (Wi-Fi, gate
# code, meter, useful contact, other), a title, a value (the password, the code, the number) encrypted in the
# database, a detail in clear (the network, where the meter is) and whether it is sensitive: masked, never in a
# notification, an e-mail or a log, opened to a guest one by one (decisions 5 and 6).
class HouseholdInfo < ApplicationRecord
  belongs_to :household

  encrypts :value

  VALUE_MAX = 500
  DETAIL_MAX = 1_000

  validates :kind, inclusion: { in: ->(_) { Catalogue.info_kind_keys } }
  validates :title, presence: true, length: { maximum: 100 }
  validates :value, length: { maximum: VALUE_MAX }
  validates :detail, length: { maximum: DETAIL_MAX }

  # Its kind in the catalogue; "other" for a kind no longer there (the list and the form keep working).
  def kind_info
    Catalogue.info_kind(kind) || Catalogue.info_kind("other")
  end
end
