# The photo gallery, the same for every subject of photos: a plant, an equipment, a task ("une chose, un geste",
# docs/conception/affiches-composants.md). The including spec gives subject_record, home_path (where its photos are),
# household, user (a member), picture and sign_in, at a frozen date of 2026-11-16. photo_attributes: how a photo of the
# gallery is made, its subject by default (a task names itself, on its element).
RSpec.shared_examples "a photo gallery" do
  let(:photo_attributes) { { subject: subject_record } }

  def gallery_photo(days_ago: 0)
    create(:photo, plant: nil, **photo_attributes, taken_at: days_ago.days.ago)
  end

  def path_of(photo, action = nil)
    polymorphic_path([ action, subject_record, photo ].compact)
  end

  let(:gallery_path) { polymorphic_path([ subject_record, :photos ]) }

  it "adds a photo, and explains why a file is refused" do
    sign_in(user)

    post gallery_path, params: { photo: { file: picture } }
    expect(response).to redirect_to(home_path)
    expect(flash[:notice]).to eq("Photo ajoutée.")
    get home_path
    expect(response.body).to include(path_of(subject_record.photos.sole))

    post gallery_path, params: { photo: { file: picture("not_an_image.jpg") } }
    expect(response).to redirect_to(home_path)
    expect(flash[:alert]).to eq("Photo n'est pas une image JPEG, PNG ou WebP lisible")
    expect(subject_record.photos.count).to eq(1)
  end

  it "scrolls through all the photos, the oldest first, opened on the one asked for, with its actions" do
    newest, oldest, middle = [ 0, 3, 2 ].map { |days_ago| gallery_photo(days_ago:) }
    sign_in(user)

    get path_of(middle)

    page = response.parsed_body
    expect(page.at_css("[data-photo-viewer-target=position]").text.squish).to eq("2 / 3")
    urls = page.css("[data-photo-viewer-target=slide]").map { |slide| slide["data-url"] }
    expect(urls).to eq([ oldest, middle, newest ].map { |photo| path_of(photo) })
    expect(page.at_css("[data-controller=photo-viewer]")["data-photo-viewer-index-value"]).to eq("1")
    actions = page.css("[data-photo-viewer-target=menu] [aria-label]").map { |action| action["aria-label"] }
    expect(actions).to end_with("Modifier la date", "Supprimer la photo")
  end

  it "changes the date of a photo, and refuses a date in the future" do
    photo = gallery_photo
    sign_in(user)

    patch path_of(photo), params: { photo: { taken_at: "2026-11-02" } }
    expect(response).to redirect_to(path_of(photo))
    expect(photo.reload.taken_at.to_date).to eq(Date.new(2026, 11, 2))

    get path_of(photo, :edit)
    expect(response.body).to include("Date de la photo", "2026-11-02")

    patch path_of(photo), params: { photo: { taken_at: "2026-12-01" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Date de la photo ne peut pas être dans le futur")
    expect(photo.reload.taken_at.to_date).to eq(Date.new(2026, 11, 2))
  end

  it "goes on to the next photo after a deletion (the newer, else the older), then back once none is left" do
    oldest, middle, newest = [ 3, 2, 0 ].map { |days_ago| gallery_photo(days_ago:) }
    sign_in(user)

    delete path_of(middle)
    expect(response).to redirect_to(path_of(newest))
    delete path_of(newest)
    expect(response).to redirect_to(path_of(oldest))
    delete path_of(oldest)
    expect(response).to redirect_to(home_path)
    expect(subject_record.photos).to be_empty
  end

  it "does not find the photo of another subject through this one" do
    other_photo = create(:photo, plant: create(:plant, :watered, household:))
    sign_in(user)

    get path_of(other_photo)
    expect(response).to have_http_status(:not_found)
    delete path_of(other_photo)
    expect(response).to have_http_status(:not_found)
    expect(Photo.exists?(other_photo.id)).to be(true)
  end

  {
    "a guest of the household" => -> { create(:household_member, household:, role: :guest).user },
    "a user of another household" => -> { create(:user, :with_household) }
  }.each do |intruder_label, intruder|
    it "answers 404 to #{intruder_label}" do
      photo = gallery_photo
      sign_in(instance_exec(&intruder))

      post gallery_path, params: { photo: { file: picture } }
      expect(response).to have_http_status(:not_found)
      get path_of(photo)
      expect(response).to have_http_status(:not_found)
      get path_of(photo, :edit)
      expect(response).to have_http_status(:not_found)
      patch path_of(photo), params: { photo: { taken_at: "2026-11-01" } }
      expect(response).to have_http_status(:not_found)
      delete path_of(photo)
      expect(response).to have_http_status(:not_found)
      expect(subject_record.photos).to eq([ photo ])
      expect(photo.reload.taken_at.to_date).to eq(Date.new(2026, 11, 16))
    end
  end
end
