require "rails_helper"

# Photos of an equipment and of a task (ADR 0016).
RSpec.describe "Subject photos", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { create(:household) }
  let(:user) { create(:household_member, household:, role: :member).user }
  let(:equipment) { create(:equipment, household:, name: "Clim") }
  let(:task) { Tasks::Add.new.call(subject: equipment, params: { title: "Filtre", due_on: "2026-11-16" }).value! }

  around { |example| travel_to(Time.zone.parse("2026-11-16 10:00")) { example.run } }

  def sign_in(user)
    post session_path, params: { email: user.email, password: "passwordpassword" }
  end

  def picture(name = "plant.png")
    Rack::Test::UploadedFile.new(file_fixture(name))
  end

  describe "of an equipment" do
    it_behaves_like "a photo gallery" do
      let(:subject_record) { equipment }
      let(:home_path) { equipment_path(equipment, tab: "photos") }
    end
  end

  describe "of a task" do
    it_behaves_like "a photo gallery" do
      let(:subject_record) { task }
      let(:home_path) { task_path(task) }
      let(:photo_attributes) { { subject: equipment, task: } }
    end
  end

  it "adds a photo from the sheet of a task to its element, shown in both" do
    sign_in(user)

    post task_photos_path(task), params: { photo: { file: picture } }

    photo = Photo.sole
    expect(photo).to have_attributes(subject: equipment, task:)
    expect(response).to redirect_to(task_path(task))
    follow_redirect!
    expect(response.body).to include(task_photo_path(task, photo))
    get equipment_path(equipment, tab: "photos")
    expect(response.body).to include(equipment_photo_path(equipment, photo))
  end

  it "opens the photo of a comment on a task of the house, beside the photos of its sheet" do
    bins = create(:task, household:, subject: nil, template_key: nil, title: "Poubelle jaune")
    of_sheet = create(:photo, plant: nil, subject: bins, task: bins, taken_at: 1.day.ago)
    comment = Comments::Add.new.call(author: user, on: bins, params: { body: "Bac cassé.", photo: picture }).value!
    sign_in(user)

    get task_photo_path(bins, comment.photo)

    expect(response).to have_http_status(:ok)
    urls = response.parsed_body.css("[data-photo-viewer-target=slide]").map { |slide| slide["data-url"] }
    expect(urls).to eq([ task_photo_path(bins, of_sheet), task_photo_path(bins, comment.photo) ])
  end

  it "keeps the photo on the element once the task is deleted" do
    photo = Photos::Add.new.call(subject: equipment, task:, file: picture).value!

    task.destroy!

    expect(photo.reload).to have_attributes(subject: equipment, task: nil)
  end

  it "goes back to the sheet of the task in the app, once its last photo is deleted" do
    photo = Photos::Add.new.call(subject: equipment, task:, file: picture).value!
    sign_in(user)

    delete task_photo_path(task, photo), headers: { "User-Agent" => "Hotwire Native Android" }

    expect(response).to redirect_to("/recede_historical_location")
  end

  it "shows its photos to the guest an equipment is opened to, without any action" do
    photo = Photos::Add.new.call(subject: equipment, file: picture).value!
    guest = create(:household_member, household:, role: :guest)
    Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Equipment:#{equipment.id}" ] })
    sign_in(guest.user)

    get equipment_photo_path(equipment, photo)

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Supprimer la photo", "Modifier la date", "photo de couverture")
    get edit_equipment_photo_path(equipment, photo)
    expect(response).to have_http_status(:forbidden)
    patch equipment_photo_path(equipment, photo), params: { photo: { taken_at: "2026-11-01" } }
    expect(response).to have_http_status(:forbidden)
    delete equipment_photo_path(equipment, photo)
    expect(response).to have_http_status(:forbidden)
    expect(photo.reload.taken_at.to_date).to eq(Date.new(2026, 11, 16))
  end

  it "changes nothing to the photos of a task set up from its subject (the watering of a plant)" do
    watering = create(:plant, :watered, household:).watering_task
    photo = create(:photo, plant: nil, subject: watering.subject, task: watering)
    sign_in(user)

    get edit_task_photo_path(watering, photo)
    expect(response).to have_http_status(:forbidden)
    patch task_photo_path(watering, photo), params: { photo: { taken_at: "2026-11-01" } }
    expect(response).to have_http_status(:forbidden)
    delete task_photo_path(watering, photo)
    expect(response).to have_http_status(:forbidden)
    expect(photo.reload.taken_at.to_date).to eq(Date.new(2026, 11, 16))
  end

  it "adds a photo to an equipment, shows it as its face and in its Photos tab, then deletes it" do
    sign_in(user)

    post equipment_photos_path(equipment), params: { photo: { file: picture } }

    photo = equipment.photos.sole
    expect(response).to redirect_to(equipment_path(equipment, tab: "photos"))
    get equipment_path(equipment)
    expect(response.body).to include(equipment_photo_path(equipment, photo))
    get equipment_path(equipment, tab: "photos")
    # The gallery, and the tile of the equipment in its column beside the sheet.
    expect(response.parsed_body.css("li a[href='#{equipment_photo_path(equipment, photo)}'] img").size).to eq(1)
    expect(response.parsed_body.css("[data-tile] img[aria-hidden=true]").size).to eq(1)
    get equipment_photo_path(equipment, photo)
    expect(response.parsed_body.text.squish).to include("Photo du 16 novembre 2026")

    delete equipment_photo_path(equipment, photo)
    expect(response).to redirect_to(equipment_path(equipment, tab: "photos"))
    expect(Photo.count).to eq(0)
  end

  it "refuses a file that is not a picture, and a photo of a stopped task" do
    sign_in(user)

    post equipment_photos_path(equipment), params: { photo: { file: picture("not_an_image.jpg") } }
    expect(flash[:alert]).to include("n'est pas une image")

    task.update!(active: false)
    post task_photos_path(task), params: { photo: { file: picture } }
    expect(response).to have_http_status(:forbidden)
    expect(Photo.count).to eq(0)
  end
end
