require "rails_helper"

# The useful addresses of the house (ADR 0029, "Adresses"): grouped by category with the favorites first, buttons to
# call, go and open the site, a sheet in the modal; members only, never a guest nor another household.
RSpec.describe "Contacts", type: :request do
  let(:user) { create(:user, :with_household) }
  let(:household) { user.households.sole }

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def contact(name, category = "other", **attributes)
    create(:contact, household:, name:, category:, **attributes)
  end

  it "redirects a visitor to the sign in form" do
    get contacts_path

    expect(response).to redirect_to(new_session_path)
  end

  describe "list" do
    it "groups by Favoris then by category, a favorite only in Favoris, alphabetical without accents" do
      contact("Snack Lulu", "restaurants", favorite: true)
      contact("Étienne Électricien", "repairs")
      contact("Dr Payet", "health")
      contact("Alain Plombier", "repairs")
      sign_in

      get contacts_path

      page = response.parsed_body
      expect(page.css("main section h2").map { |heading| heading.text.squish })
        .to eq([ "Favoris", "Santé", "Dépannage" ])
      expect(page.css("section[aria-labelledby=contacts-repairs] li h3, section[aria-labelledby=contacts-repairs] li a")
        .map { |link| link.text.squish }).to eq([ "Alain Plombier", "Étienne Électricien" ])
      expect(page.css("section[aria-labelledby=contacts-restaurants]")).to be_empty
      expect(page.at_css("section[aria-labelledby=contacts-favorites]").text).to include("Snack Lulu")
    end

    it "shows the notes first line and a button only for each filled field" do
      contact(
        "Snack Lulu",
        "restaurants",
        phone: "0262 12 34 56",
        address: "12 rue de l'Église, Saint-Denis",
        url: "https://example.com/menu",
        notes: "Fermé le lundi\nDemander Lulu"
      )
      contact("Dr Payet", "health", phone: "0262 65 43 21")
      sign_in

      get contacts_path

      page = response.parsed_body
      lulu = page.at_css("#contact_#{Contact.find_by!(name: 'Snack Lulu').id}")
      expect(lulu.text.squish).to include("Fermé le lundi")
      expect(lulu.text).not_to include("Demander Lulu")
      expect(lulu.css("a[href^='tel:']").map { |link| link["href"] }).to eq([ "tel:0262123456" ])
      go = lulu.at_css("a[href^='https://www.google.com/maps/search/?api=1&query=']")
      expect(go["href"]).to end_with("query=12%20rue%20de%20l%27%C3%89glise%2C%20Saint-Denis")
      expect([ go["target"], go["rel"] ]).to eq([ "_blank", "noopener" ])
      menu = lulu.at_css("a[href='https://example.com/menu']")
      expect(menu.text.squish).to eq("Menu")
      expect([ menu["target"], menu["rel"] ]).to eq([ "_blank", "noopener" ])

      payet = page.at_css("#contact_#{Contact.find_by!(name: 'Dr Payet').id}")
      expect(payet.css("a").map { |link| link.text.squish }).to eq([ "Dr Payet", "Appeler" ])
    end

    it "calls a link of any other category Site, and opens a row in the modal frame" do
      contact("Pharmacie", "health", url: "https://example.com")
      sign_in

      get contacts_path

      page = response.parsed_body
      expect(page.at_css("a[href='https://example.com']").text.squish).to eq("Site")
      row = page.at_css("a[href='#{contact_path(Contact.sole)}']")
      expect(row["data-turbo-frame"]).to eq("modal")
    end

    it "invites to add the first address" do
      sign_in

      get contacts_path

      expect(response.body).to include("Aucune adresse pour l&#39;instant", "Ajouter une adresse")
    end
  end

  describe "sheet" do
    it "shows one line per filled means, with the notes in full" do
      lulu = contact(
        "Snack Lulu",
        "restaurants",
        phone: "0262 12 34 56",
        address: "12 rue de l'Église",
        notes: "Fermé le lundi\nDemander Lulu",
        favorite: true
      )
      sign_in

      get contact_path(lulu), headers: { "Turbo-Frame" => "modal" }

      page = response.parsed_body
      expect(page.at_css("turbo-frame#modal")).to be_present
      sheet = page.text.squish
      expect(sheet).to include("Snack Lulu", "Restos", "Appeler", "0262 12 34 56", "Copier", "Y aller")
      expect(sheet).to include("12 rue de l'Église", "Fermé le lundi", "Demander Lulu")
      expect(sheet).not_to include("Menu")
      expect(page.at_css("a[href='#{edit_contact_path(lulu)}']")).to be_present
      expect(page.at_css("[data-secret-target=value]").text).to eq("0262 12 34 56")
    end

    it "is a page of its own when visited directly" do
      sign_in

      get contact_path(contact("Snack Lulu"))

      # Only the empty frame of the dialog in the layout, not the sheet.
      expect(response.parsed_body.css("turbo-frame#modal").map { |frame| frame.text.squish }).to eq([ "" ])
      expect(response.parsed_body.at_css("h1").text).to include("Snack Lulu")
    end
  end

  describe "form" do
    it "offers the categories in pills, Autre checked, and a phone field with the phone keyboard" do
      sign_in

      get new_contact_path

      page = response.parsed_body
      expect(page.css("form label").map { |label| label.text.squish }).to include(
        "Santé", "Dépannage", "Restos", "Commerces", "Services", "Autre", "Nom", "Téléphone", "Adresse", "Lien",
        "À savoir", "Favori"
      )
      expect(page.at_css("input[type=radio][value=other]")["checked"]).to be_present
      phone = page.at_css("input[name='contact[phone]']")
      expect([ phone["type"], phone["inputmode"] ]).to eq([ "tel", "tel" ])
      expect(page.at_css("input[name='contact[url]']")["type"]).to eq("url")
    end

    it "offers to add an address from the +" do
      sign_in

      get new_house_item_path

      expect(response.parsed_body.at_css("a[href='#{new_contact_path}']").text.squish).to include("Une adresse")
    end
  end

  describe "adding, changing and deleting" do
    it "does all three for a member of the household" do
      sign_in

      post contacts_path, params: { contact: { name: "Snack Lulu", category: "restaurants", phone: " 0262 12 34 56 ",
                                               url: "https://example.com", favorite: "1" } }

      added = household.contacts.sole
      expect(response).to redirect_to(contacts_path)
      expect(flash[:notice]).to eq("Adresse « Snack Lulu » ajoutée.")
      expect(added).to have_attributes(category: "restaurants", phone: "0262 12 34 56", favorite: true, address: nil)

      patch contact_path(added), params: { contact: { name: "Chez Lulu", favorite: "0" } }
      expect(response).to redirect_to(contacts_path)
      expect(flash[:notice]).to eq("Adresse « Chez Lulu » enregistrée.")
      expect(added.reload).to have_attributes(name: "Chez Lulu", favorite: false)

      delete contact_path(added)
      expect(response).to redirect_to(contacts_path)
      expect(household.contacts).to be_empty
    end

    it "refuses a javascript link, showing the error and keeping what was typed" do
      sign_in

      post contacts_path, params: { contact: { name: "Piège", category: "other", url: "javascript:alert(1)" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body.at_css("[role=alert]").text).to include("doit commencer par http:// ou https://")
      expect(response.parsed_body.at_css("input[name='contact[name]']")["value"]).to eq("Piège")
      expect(Contact.count).to eq(0)

      lulu = contact("Lulu")
      patch contact_path(lulu), params: { contact: { url: "javascript:alert(1)" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(lulu.reload.url).to be_nil
    end

    it "refuses an unknown category and a missing name" do
      sign_in

      post contacts_path, params: { contact: { name: "Lulu", category: "pirates" } }
      expect(response).to have_http_status(:unprocessable_content)

      post contacts_path, params: { contact: { name: "", category: "other" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(Contact.count).to eq(0)
    end
  end

  describe "search" do
    it "carries the words of each row, without accents, and hides the field when there is no address" do
      contact("Dr Payet", "health", notes: "Médecin généraliste", address: "12 rue des Lilas")
      sign_in

      get contacts_path

      page = response.parsed_body
      expect(page.at_css("input[type=search][placeholder='Chercher : médecin, pizza, plombier…']")).to be_present
      expect(page.at_css("[data-contact-search-target=row]")["data-search-text"])
        .to eq("dr payet sante medecin generaliste 12 rue des lilas")
    end

    it "shows no search field without any address" do
      sign_in

      get contacts_path

      expect(response.parsed_body.at_css("input[type=search]")).to be_nil
    end
  end

  describe "favorite" do
    it "adds an address to the favorites and shows its sheet again in the dialog" do
      payet = contact("Dr Payet", "health")
      sign_in

      post contact_favorite_path(payet), headers: { "Turbo-Frame" => "modal" }

      expect(payet.reload.favorite).to be(true)
      expect(response).to redirect_to(contact_path(payet))
      follow_redirect!(headers: { "Turbo-Frame" => "modal" })
      button = response.parsed_body.at_css("form[action='#{contact_favorite_path(payet)}'][data-turbo-frame=modal]")
      expect(button.at_css("input[name=_method]")["value"]).to eq("delete")
      expect(button.at_css("button")["aria-label"]).to eq("Retirer « Dr Payet » des favoris")
    end

    it "takes an address back from the favorites" do
      payet = contact("Dr Payet", "health", favorite: true)
      sign_in

      delete contact_favorite_path(payet)

      expect(payet.reload.favorite).to be(false)
      expect(response).to redirect_to(contact_path(payet))
      follow_redirect!
      expect(response.parsed_body.at_css("form[action='#{contact_favorite_path(payet)}'] button")["aria-label"])
        .to eq("Ajouter « Dr Payet » aux favoris")
    end
  end

  describe "rights" do
    it "keeps another household's addresses out of reach" do
      secret = create(:contact, name: "Voisin")
      sign_in

      get contact_path(secret)
      expect(response).to have_http_status(:not_found)
      get edit_contact_path(secret)
      expect(response).to have_http_status(:not_found)
      patch contact_path(secret), params: { contact: { name: "Mien" } }
      expect(response).to have_http_status(:not_found)
      delete contact_path(secret)
      expect(response).to have_http_status(:not_found)
      post contact_favorite_path(secret)
      expect(response).to have_http_status(:not_found)
      expect(secret.reload.name).to eq("Voisin")
      expect(secret.favorite).to be(false)

      get contacts_path
      expect(response.body).not_to include("Voisin")
    end

    it "refuses a guest, even given everything, and hides the section from them" do
      lulu = contact("Snack Lulu")
      guest = create(:household_member, household:, role: :guest, guest_full_access: true).user
      sign_in(guest)

      get contacts_path
      expect(response).to have_http_status(:forbidden)
      get contact_path(lulu)
      expect(response).to have_http_status(:not_found)
      post contacts_path, params: { contact: { name: "Intrus", category: "other" } }
      expect(response).to have_http_status(:forbidden)
      post contact_favorite_path(lulu)
      expect(response).to have_http_status(:not_found)
      expect(lulu.reload.favorite).to be(false)
      expect(household.contacts.pluck(:name)).to eq([ "Snack Lulu" ])

      get root_path
      expect(response.parsed_body.at_css("a[href='#{contacts_path}']")).to be_nil
      expect(response.body).not_to include("Snack Lulu")
    end
  end

  describe "the wall" do
    it "shows the poster with the number of addresses" do
      sign_in

      get root_path
      expect(response.parsed_body.at_css("[data-section=addresses]").text.squish).to eq("Adresses Aucune adresse")

      contact("Dr Payet")
      get root_path
      expect(response.parsed_body.at_css("[data-section=addresses]").text.squish).to eq("Adresses Une adresse")

      contact("Snack Lulu")
      create(:contact)
      get root_path
      expect(response.parsed_body.at_css("[data-section=addresses]").text.squish).to eq("Adresses 2 adresses")
      expect(response.parsed_body.at_css("[data-section=addresses] a")["href"]).to eq(contacts_path)
    end
  end
end
