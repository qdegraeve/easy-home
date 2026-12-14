# Search of a business or a place by name, to fill an address of the household (ADR 0030). Replaced by a fake adapter
# in tests.
module Places
  # A line of the list of choices: its secondary text is the town or the street.
  Suggestion = Data.define(:place_id, :name, :secondary_text)
  # What fills the form; the category is a key of the catalogue (contact_categories).
  Place = Data.define(:name, :phone, :address, :url, :category)

  class << self
    attr_writer :client

    def client
      @client ||= Google.new
    end

    # Without a key, the search does not exist: the form stays entirely by hand.
    def enabled?
      client.enabled?
    end
  end
end
