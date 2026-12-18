# The links of an address (ADR 0029): call, go there, open its site or menu.
module ContactsHelper
  MAPS_SEARCH_URL = "https://www.google.com/maps/search/?api=1&query=".freeze

  # Whether the account has more than one address book: only then do the addresses say their household (ADR 0033).
  def several_address_books?
    return @several_address_books if defined?(@several_address_books)

    @several_address_books = ContactPolicy::Scope.new(Current.user, Contact).households.many?
  end

  # The household of an address, as a tag; nothing for an account with a single address book.
  def contact_household_tag(contact)
    return unless several_address_books?

    render(
      Ui::HouseholdTagComponent.new(
        name: contact.household.name,
        active: contact.household_id == current_household.id
      )
    )
  end

  # Opens the app Maps of the phone (the universal address of Google Maps: no key, no position stored).
  def contact_map_url(contact)
    "#{MAPS_SEARCH_URL}#{ERB::Util.url_encode(contact.address)}"
  end

  # "Menu" for a restaurant, "Site" for the others.
  def contact_link_label(contact)
    t(contact.restaurant? ? "contacts.link.menu" : "contacts.link.site")
  end

  # The buttons under a row of the list, each only when its field is filled.
  def contact_buttons(contact)
    call = t("contacts.link.call")
    buttons = []
    buttons << contact_button(contact, call, :phone, contact_phone_url(contact), filled: true) if contact.phone?
    buttons << contact_button(contact, t("contacts.link.go"), :map_pin, contact_map_url(contact)) if contact.address?
    buttons << contact_button(contact, contact_link_label(contact), :globe, contact.url) if contact.url?
    safe_join(buttons)
  end

  # What the search of the list looks into, accents and case aside (contact_search_controller.js): the name, the
  # category, the notes and the address.
  def contact_search_text(contact)
    words = [ contact.name, contact.category_info.name, contact.notes, contact.address ]
    HistoryHelper.searchable(words.compact.join(" "))
  end

  def contact_phone_url(contact)
    "tel:#{contact.dialable_phone}"
  end

  # A pill button; a http link opens in the browser or the Maps app, never in the webview of the app.
  def contact_button(contact, label, icon_name, url, filled: false, css: "flex-1")
    external = url.match?(/\Ahttps?:/i)
    render(
      Ui::ButtonComponent.new(
        variant: filled ? :primary : :outline,
        href: url,
        target: ("_blank" if external),
        rel: ("noopener" if external),
        aria: { label: "#{label} : #{contact.name}" },
        data: { turbo: false },
        class: css
      )
    ) do
      safe_join([ icon(icon_name, size: 18), label ])
    end
  end

  # Whether the form offers "Retrouver l'adresse" (ADR 0030): a new address, a key in the credentials, and the
  # household has not used up its Place Details of the month. With a "Foyer" choice, one household under its cap is
  # enough: the server checks the one chosen.
  def place_search_available?(contact, households = [])
    return false unless contact.new_record? && Places.enabled?

    offered = households.presence || [ contact.household ]
    offered.any? { |household| !PlacesUsage.limit_reached?(household) }
  end

  # What the Stimulus controller of the search needs on the form.
  def place_search_data
    {
      controller: "place-search",
      place_search_url_value: contacts_place_suggestions_path,
      place_search_error_value: t("contacts.form.place_search.error")
    }
  end
end
