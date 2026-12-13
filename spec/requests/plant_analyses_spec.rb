require "rails_helper"

RSpec.describe "Plant analyses", type: :request do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { create(:household) }
  let(:user) { create(:household_member, household:, role: :member).user }
  let(:plant) { create(:plant, :watered, household:, name: "Citronnier") }
  let!(:photo) { create(:photo, plant:, taken_at: Time.zone.parse("2026-11-12 09:00")) }

  around { |example| travel_to(Time.zone.parse("2026-11-16 10:00")) { example.run } }

  def sign_in(user)
    post session_path, params: { email: user.email, password: "passwordpassword" }
  end

  it "shows the form with the latest photo preselected" do
    create(:photo, plant:, taken_at: Time.zone.parse("2026-11-02 09:00"))
    sign_in(user)

    get new_plant_analysis_path(plant)

    expect(response.body).to include("Nouvelle analyse", "Analyser la photo du jeu 12 nov.")
    expect(response.body).to include("Analyser la photo du lun 2 nov.")
    expect(response.body).to match(/value="#{photo.id}"[^>]*checked/)
  end

  it "queues an analysis on its own page, then shows its result there and its summary on the plant page" do
    sign_in(user)

    params = { plant_analysis: { photo_ids: [ photo.id ], note: "Taches ?" } }
    expect { post plant_analyses_path(plant), params: }.to have_enqueued_job(AnalyzePlantJob)
    analysis = plant.analyses.sole
    expect(response).to redirect_to(plant_analysis_path(plant, analysis))
    follow_redirect!
    expect(response.body).to include("Analyse lancée", "Analyse en cours", "Ta remarque : Taches ?")
    get plant_path(plant)
    expect(response.body).to include("Analyse en cours")
    expect(response.body).not_to include("Nouvelle analyse")

    perform_enqueued_jobs
    get plant_analysis_path(plant, analysis)
    expect(response.body).to include("À surveiller", "Citrus limon", "(Citronnier)", "identification sûre")
    expect(response.body).to include("Arrosage conseillé : tous les 4 jours", "Pailler le pied", "dans 3 j")
    get plant_path(plant)
    expect(response.parsed_body.text.squish).to include("À surveiller", "3 propositions à valider", "Voir l'analyse")
  end

  it "shows a failed analysis with a restart button that reuses its photos and note" do
    @fake_plant_analyzer.error = "claude failed"
    sign_in(user)
    post plant_analyses_path(plant), params: { plant_analysis: { photo_ids: [ photo.id ], note: "Taches ?" } }
    perform_enqueued_jobs

    get plant_path(plant)
    expect(response.body).to include("L&#39;analyse n&#39;a pas abouti", "Relancer l&#39;analyse")

    post plant_analyses_path(plant), params: { plant_analysis: { photo_ids: [ photo.id ], note: "Taches ?" } }
    expect(plant.analyses.recent_first.first).to have_attributes(status: "pending", user_note: "Taches ?")
  end

  it "hides the restart button of a failed analysis whose photos were deleted" do
    analysis = create(:plant_analysis, plant:, photos: [ photo ])
    analysis.update!(status: :failed, error: "x")
    photo.destroy!
    sign_in(user)

    get plant_path(plant)

    expect(response.body).to include("L&#39;analyse n&#39;a pas abouti")
    expect(response.body).not_to include("Relancer l&#39;analyse")
  end

  it "shows the analyses of the others to a member without the AI, who launches none" do
    create(:plant_analysis, :done, plant:)
    user.update!(ai_enabled: false)
    sign_in(user)

    get plant_path(plant)
    expect(response.body).not_to include(new_plant_analysis_path(plant))

    get new_plant_analysis_path(plant)
    expect(response).to have_http_status(:forbidden)
    post plant_analyses_path(plant), params: { analysis: { photo_ids: [ photo.id ] } }
    expect(response).to have_http_status(:forbidden)
    expect(plant.analyses.count).to eq(1)
  end

  it "answers 400 to a malformed request" do
    sign_in(user)

    post plant_analyses_path(plant), params: { plant_analysis: "foo" }

    expect(response).to have_http_status(:bad_request)
    expect(plant.analyses).to be_empty
  end

  it "escapes the AI text: no link or image can come from the answer" do
    sign_in(user)
    @fake_plant_analyzer.answer = FakePlantAnalyzer::ANSWER.merge(
      "observations" => %(Voir <a href="https://evil.example/x">ici</a> <img src="https://evil.example/p.gif">)
    )
    post plant_analyses_path(plant)
    perform_enqueued_jobs

    get plant_path(plant)

    expect(response.body).not_to include("evil.example/x\">", "<img src=\"https://evil")
    expect(response.body).to include("&lt;a href=")
  end

  it "shows how to do an action on its lines, escaped" do
    sign_in(user)
    analysis = create(:plant_analysis, :with_proposals, plant:)
    analysis.actions.first["details"] = "- Couper au-dessus d'un nœud.\n- <b>Sécateur</b> propre."
    analysis.save!

    get plant_analysis_path(plant, analysis)

    details = response.parsed_body.css("p").find { |paragraph| paragraph.text.include?("Couper") }
    expect(details.css("br").size).to eq(1)
    expect(details.css("b")).to be_empty
    expect(details.text).to include("- <b>Sécateur</b> propre.")
  end

  it "offers the analysis of a plant without photo, its form leading to taking one" do
    bare = create(:plant, :watered, household:, name: "Ficus")
    sign_in(user)

    get plant_path(bare)
    expect(response.body).to include("Nouvelle analyse")
    get new_plant_analysis_path(bare)

    expect(response.parsed_body.text).to include("Cette plante n'a pas encore de photo", "Prendre une photo")
    expect(response.body).to include('name="plant_analysis[new_photos][]"')
    # Never restored from the Turbo cache, with photo previews but no files.
    expect(response.body).to include('<meta name="turbo-cache-control" content="no-cache">')
    expect(response.body).not_to include("Analyser la photo du")
  end

  it "adds a photo taken in the form to the plant's photos and analyses it with the checked one" do
    sign_in(user)

    params = { plant_analysis: { photo_ids: [ photo.id ], new_photos: [ fixture_file_upload("plant.png", "image/png") ] } }
    expect { post plant_analyses_path(plant), params: }.to change(plant.photos, :count).by(1)

    analysis = plant.analyses.sole
    expect(response).to redirect_to(plant_analysis_path(plant, analysis))
    expect(analysis.photos).to contain_exactly(photo, plant.photos.where.not(id: photo.id).sole)
  end

  it "re-renders the form, asking to take the photos again, when a new photo cannot be read" do
    sign_in(user)

    params = { plant_analysis: { new_photos: [ fixture_file_upload("not_an_image.jpg", "image/jpeg") ] } }
    post plant_analyses_path(plant), params: params

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Photo prise n&#39;est pas une image JPEG, PNG ou WebP lisible")
    expect(response.body).to include("Reprends tes photos")
    expect(plant.photos.count).to eq(1)
  end

  it "re-renders the form when more than 5 photos are chosen" do
    ids = create_list(:photo, 5, plant:).map(&:id) + [ photo.id ]
    sign_in(user)

    post plant_analyses_path(plant), params: { plant_analysis: { photo_ids: ids } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Photos à analyser : 5 au maximum")
  end

  it "refuses a second analysis while one is pending" do
    sign_in(user)
    post plant_analyses_path(plant)

    post plant_analyses_path(plant)

    expect(flash[:alert]).to eq("Une analyse est déjà en cours pour cette plante.")
    expect(plant.analyses.count).to eq(1)
  end

  # Redirected to the plant, the panel would show nothing (the plant page has an empty frame of its own).
  it "tells a refused analysis in the panel, its form and its note kept" do
    sign_in(user)
    post plant_analyses_path(plant)

    post(
      plant_analyses_path(plant),
      params: { plant_analysis: { photo_ids: [ photo.id ], note: "Taches ?" } },
      headers: { "Turbo-Frame" => "modal", "Referer" => plant_url(plant) }
    )

    expect(response).to have_http_status(:unprocessable_content)
    frame = response.parsed_body.at_css("turbo-frame#modal")
    expect(frame.at_css("[role=alert]").text).to eq("Une analyse est déjà en cours pour cette plante.")
    expect(frame.at_css("textarea").text).to eq("Taches ?")
    expect(plant.analyses.count).to eq(1)
  end

  it "shows a previous analysis on its own page" do
    analysis = create(:plant_analysis, :done, plant:, photos: [ photo ])
    sign_in(user)

    get plant_analysis_path(plant, analysis)

    expect(response.body).to include("Analyse de « Citronnier »", "En forme", "Plante en forme.")
  end

  # Opened from the plant page: in the panel over it, without the banner of a page, its forms staying in it.
  it "shows an analysis in the frame of the panel, with its title, its forms answering in it" do
    analysis = create(:plant_analysis, :with_proposals, plant:, photos: [ photo ])
    sign_in(user)

    get plant_analysis_path(plant, analysis), headers: { "Turbo-Frame" => "modal" }

    frame = response.parsed_body.at_css("turbo-frame#modal")
    expect(frame.at_css("h1").text).to eq("Analyse de « Citronnier »")
    expect(frame.css("form").map { |form| form["data-turbo-frame"] }.uniq).to eq([ "modal" ])
    expect(response.parsed_body.css("h1").size).to eq(1)
  end

  describe "accepting the proposals" do
    let(:analysis) { create(:plant_analysis, :with_proposals, plant:, photos: [ photo ]) }

    before { sign_in(user) }

    it "sets the species, the watering interval and adds an action as a task, then shows them as accepted" do
      post accept_species_plant_analysis_path(plant, analysis)
      expect(flash[:notice]).to eq("Espèce enregistrée : Citrus limon.")
      post accept_watering_plant_analysis_path(plant, analysis)
      expect(flash[:notice]).to eq("Arrosage réglé : tous les 4 jours.")
      post accept_action_plant_analysis_path(plant, analysis, index: 0)
      expect(flash[:notice]).to eq("Tâche ajoutée : Pailler le pied.")
      expect(response).to redirect_to(plant_analysis_path(plant, analysis))

      get plant_analysis_path(plant, analysis)
      expect(response.parsed_body.text.squish).to include("Retenue", "Appliqué", "Ajouté")
      expect(response.body).not_to include("Enregistrer l&#39;espèce", "Ajouter aux tâches")
    end

    # The page behind the panel is the referer of a request of its frame: the answer stays in the panel all the same.
    it "goes back to the analysis when accepted in the panel over the plant page" do
      post(
        accept_species_plant_analysis_path(plant, analysis),
        headers: { "Turbo-Frame" => "modal", "Referer" => plant_url(plant) }
      )

      expect(response).to redirect_to(plant_analysis_path(plant, analysis))
    end

    it "refuses to add the same action twice" do
      post accept_action_plant_analysis_path(plant, analysis, index: 0)

      post accept_action_plant_analysis_path(plant, analysis, index: 0)

      expect(flash[:alert]).to eq("Cette action est déjà dans les tâches.")
      expect(plant.tasks.where(title: "Pailler le pied").count).to eq(1)
    end

    it "refuses an action that does not exist" do
      post accept_action_plant_analysis_path(plant, analysis, index: 3)

      expect(flash[:alert]).to eq("Cette proposition ne peut pas être appliquée.")
    end

    it "forbids accepting the proposals of an analysis that is not done" do
      analysis.update!(status: :failed)

      post accept_species_plant_analysis_path(plant, analysis)

      expect(response).to have_http_status(:forbidden)
      expect(plant.reload.species).to be_nil
    end

    it "forbids accepting the proposals of an archived plant" do
      plant.update!(archived_at: Time.current)

      post accept_watering_plant_analysis_path(plant, analysis)

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "access denied" do
    {
      "a guest of the household" => -> { create(:household_member, household:, role: :guest).user },
      "a user of another household" => -> { create(:user, :with_household) }
    }.each do |intruder_label, intruder|
      it "answers 404 to #{intruder_label} on the form, the creation and an analysis page" do
        analysis = create(:plant_analysis, :done, plant:, photos: [ photo ])
        sign_in(instance_exec(&intruder))

        get new_plant_analysis_path(plant)
        expect(response).to have_http_status(:not_found)
        post plant_analyses_path(plant)
        expect(response).to have_http_status(:not_found)
        get plant_analysis_path(plant, analysis)
        expect(response).to have_http_status(:not_found)
        expect(plant.analyses.count).to eq(1)
      end
    end

    it "answers 404 to a guest accepting a proposal" do
      analysis = create(:plant_analysis, :with_proposals, plant:, photos: [ photo ])
      sign_in(create(:household_member, household:, role: :guest).user)

      post accept_species_plant_analysis_path(plant, analysis)
      expect(response).to have_http_status(:not_found)
      post accept_action_plant_analysis_path(plant, analysis, index: 0)
      expect(response).to have_http_status(:not_found)
      expect(plant.reload.species).to be_nil
      expect(plant.tasks.count).to eq(1)
    end

    it "forbids analysing an archived plant" do
      plant.update!(archived_at: Time.current)
      sign_in(user)

      post plant_analyses_path(plant)

      expect(response).to have_http_status(:forbidden)
    end

    it "hides the plant from a guest it is not shared with, adding no photo through an analysis" do
      guest_membership = create(:household_member, household:, role: :guest)
      sign_in(guest_membership.user)

      params = { plant_analysis: { new_photos: [ fixture_file_upload("plant.png", "image/png") ] } }
      post plant_analyses_path(plant), params: params

      expect(response).to have_http_status(:not_found)
      expect(plant.photos.count).to eq(1)
    end
  end
end
