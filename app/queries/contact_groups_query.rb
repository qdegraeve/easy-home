# The useful addresses as the list shows them: "Favoris" first (a favorite only appears there), then one group per
# category of the catalogue, in its order; empty groups left out, and inside a group the names in alphabetical order,
# whatever their accents and case. A key gone from the catalogue is grouped with "other".
#
#   ContactGroupsQuery.new(policy_scope(Contact).where(household:)).call
#   => [ [ :favorites, [ contact ] ], [ "health", [ contact, contact ] ] ]
class ContactGroupsQuery
  FAVORITES = :favorites

  def initialize(contacts)
    @contacts = contacts
  end

  def call
    favorites, others = @contacts.to_a.partition(&:favorite)
    by_category = others.group_by { |contact| contact.category_info.key }
    groups = Catalogue.contact_category_keys.map { |key| [ key, by_category.fetch(key, []) ] }
    [ [ FAVORITES, favorites ], *groups ]
      .reject { |_, contacts| contacts.empty? }
      .map { |key, contacts| [ key, contacts.sort_by { |contact| sort_key(contact) } ] }
  end

  private

  def sort_key(contact)
    [ ActiveSupport::Inflector.transliterate(contact.name).downcase, contact.id ]
  end
end
