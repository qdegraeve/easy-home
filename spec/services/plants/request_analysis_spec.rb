require "rails_helper"

RSpec.describe Plants::RequestAnalysis do
  include ActiveJob::TestHelper

  let(:plant) { create(:plant) }
  let(:user) { create(:household_member, household: plant.household).user }
  let!(:old_photo) { create(:photo, plant:, taken_at: 3.days.ago) }
  let!(:new_photo) { create(:photo, plant:, taken_at: 1.day.ago) }

  it "analyses the latest photo by default, and queues the job" do
    analysis = nil

    expect { analysis = described_class.new.call(plant:, user:).value! }
      .to have_enqueued_job(AnalyzePlantJob)

    expect(analysis).to have_attributes(status: "pending", requested_by: user, user_note: nil, photos: [ new_photo ])
  end

  it "records the place of the plant, to tell later when it has changed" do
    plant.update!(location: create(:location, household: plant.household, exposure: :shade, sheltered: true))

    analysis = described_class.new.call(plant:, user:).value!

    expect(analysis.place).to eq({ "exposure" => "shade", "sheltered" => true })
  end

  it "analyses the chosen photos with the user's note" do
    analysis = described_class.new.call(
      plant:, user:, params: { photo_ids: [ old_photo.id.to_s, new_photo.id.to_s, "" ], note: " Feuilles jaunes ? " }
    ).value!

    expect(analysis.photos).to contain_exactly(old_photo, new_photo)
    expect(analysis.user_note).to eq("Feuilles jaunes ?")
  end

  it "refuses more than 5 photos" do
    photos = create_list(:photo, 4, plant:)
    ids = (photos + [ old_photo, new_photo ]).map(&:id)

    result = described_class.new.call(plant:, user:, params: { photo_ids: ids })

    expect(result.failure.last.errors.full_messages).to eq([ "Photos à analyser : 5 au maximum" ])
    expect(PlantAnalysis.count).to eq(0)
  end

  it "refuses a photo of another plant" do
    result = described_class.new.call(plant:, user:, params: { photo_ids: [ create(:photo).id ] })

    expect(result.failure.last.errors.full_messages)
      .to eq([ "Photos à analyser : choisis parmi les photos de cette plante" ])
  end

  describe "photos taken in the form" do
    def upload(name, type = "image/png")
      Rack::Test::UploadedFile.new(file_fixture(name), type)
    end

    it "adds a new photo to the plant's photos and analyses it alone" do
      plant = create(:plant, household: user.households.first)

      analysis = described_class.new.call(plant:, user:, params: { new_photos: [ "", upload("plant.png") ] }).value!

      expect(plant.photos.count).to eq(1)
      expect(analysis.photos).to eq(plant.photos.to_a)
      expect(analysis.photos.first.image.content_type).to eq("image/jpeg") # normalized as from the Photos tab
    end

    it "analyses the new photos with the chosen ones, the new ones dated by their EXIF data" do
      analysis = described_class.new.call(
        plant:, user:, params: { photo_ids: [ old_photo.id ], new_photos: [ upload("plant_with_gps.jpg", "image/jpeg") ] }
      ).value!

      taken = plant.photos.where.not(id: [ old_photo.id, new_photo.id ]).sole
      expect(analysis.photos).to contain_exactly(old_photo, taken)
      expect(taken.taken_at).to be < 1.day.ago
    end

    it "refuses more than 5 photos, checked and new ones together, without adding any" do
      ids = create_list(:photo, 3, plant:).map(&:id) + [ old_photo.id ]

      result = described_class.new.call(
        plant:, user:, params: { photo_ids: ids, new_photos: [ upload("plant.png"), upload("plant.png") ] }
      )

      expect(result.failure.last.errors.full_messages).to eq([ "Photos à analyser : 5 au maximum" ])
      expect(plant.photos.count).to eq(5)
      expect(PlantAnalysis.count).to eq(0)
    end

    it "refuses a file that is not a picture, and keeps neither the other new photo nor the analysis" do
      result = described_class.new.call(
        plant:, user:, params: { new_photos: [ upload("plant.png"), upload("not_an_image.jpg", "image/jpeg") ] }
      )

      expect(result.failure.first).to eq(:invalid)
      expect(result.failure.last.errors.full_messages)
        .to eq([ "Photo prise n'est pas une image JPEG, PNG ou WebP lisible" ])
      expect(plant.photos.count).to eq(2)
      expect(PlantAnalysis.count).to eq(0)
    end

    it "deletes the file of a new photo already stored when a later one is refused" do
      stored_keys = []
      allow(ActiveStorage::Blob).to receive(:create_and_upload!).and_wrap_original do |original, **options|
        original.call(**options).tap { |blob| stored_keys << blob.key }
      end

      described_class.new.call(
        plant:, user:, params: { new_photos: [ upload("plant.png"), upload("not_an_image.jpg", "image/jpeg") ] }
      )

      expect(stored_keys.size).to eq(1)
      expect(ActiveStorage::Blob.service.exist?(stored_keys.first)).to be(false)
    end
  end

  it "answers already_pending when two requests cross each other" do
    allow(plant.analyses).to receive(:pending).and_return(PlantAnalysis.none) # both requests saw no pending analysis
    described_class.new.call(plant:, user:)

    expect(described_class.new.call(plant:, user:).failure.first).to eq(:already_pending)
    expect(plant.analyses.count).to eq(1)
  end

  it "refuses a plant without photo, an archived plant, and a second analysis while one is pending" do
    expect(described_class.new.call(plant: create(:plant), user:).failure.first).to eq(:invalid)

    described_class.new.call(plant:, user:)
    expect(described_class.new.call(plant:, user:).failure.first).to eq(:already_pending)

    plant.update!(archived_at: Time.current)
    expect(described_class.new.call(plant:, user:).failure.first).to eq(:subject_archived)
  end
end
