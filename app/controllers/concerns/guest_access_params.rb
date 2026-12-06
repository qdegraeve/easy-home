# The guest access fields of a form (members/_guest_access): "Tout ouvrir", the shopping list, the period, the
# subjects opened.
module GuestAccessParams
  FIELDS = [ :full_access, :shopping_access, :starts_on, :ends_on, { subjects: [] } ].freeze

  def self.from(params)
    params.fetch(:guest_access, {}).permit(*FIELDS).to_h.symbolize_keys
  end
end
