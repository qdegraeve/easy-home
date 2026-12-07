module Plants
  # Queues an AI analysis of a plant from the chosen photos (the latest one by default) and the user's note. The photos
  # taken in the form are added to the plant's photos first, as from its Photos tab, all or nothing with the analysis.
  class RequestAnalysis
    include Dry::Monads[:result, :do]

    def call(plant:, user:, params: {})
      return Failure[:ai_disabled, user] unless user&.ai_enabled?

      yield check_plant(plant)
      request = yield validate_request(plant, params)
      analysis = yield create_analysis(plant, user, request)
      AnalyzePlantJob.perform_later(analysis)

      Success(analysis)
    end

    private

    def check_plant(plant)
      return Failure[:subject_archived, plant] if plant.archived?
      return Failure[:already_pending, plant] if plant.analyses.pending.exists?

      Success(plant)
    end

    def validate_request(plant, params)
      request = AnalysisRequest.new(params.to_h.merge(plant:))
      request.valid? ? Success(request) : Failure[:invalid, request]
    end

    def create_analysis(plant, user, request)
      added_photos = []
      analysis = nil
      ActiveRecord::Base.transaction do
        yield add_new_photos(plant, request, added_photos)
        analysis = plant.analyses.create!(
          requested_by: user,
          user_note: request.note.to_s.strip.presence,
          photos: request.photos + added_photos,
          place: plant.place
        )
      end
      Success(analysis)
    rescue ActiveRecord::RecordNotUnique # two requests at the same time: the unique index lets only one through
      Failure[:already_pending, plant]
    ensure
      delete_stored_files(added_photos) unless analysis&.persisted?
    end

    # A file that cannot be read fails the whole request, with the reason on the form.
    def add_new_photos(plant, request, added_photos)
      request.new_photos.each do |file|
        result = Photos::Add.new.call(subject: plant, file:)
        added_photos << yield(result.or { |(_code, upload)| refuse_photo(request, upload) })
      end
      Success(added_photos)
    end

    # The rollback forgets the rows, not the files already stored (Photos::Add uploads at once): without this, they
    # would stay on the disk, referenced by nothing, and go into the backups.
    def delete_stored_files(photos)
      photos.each { |photo| photo.image.blob.service.delete(photo.image.blob.key) }
    end

    def refuse_photo(request, upload)
      upload.errors.messages_for(:file).each { |message| request.errors.add(:new_photos, message) }
      Failure[:invalid, request]
    end
  end
end
