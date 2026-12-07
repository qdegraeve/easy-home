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
      ActiveRecord::Base.transaction do
        new_photos = yield add_new_photos(plant, request)
        Success(
          plant.analyses.create!(
            requested_by: user,
            user_note: request.note.to_s.strip.presence,
            photos: request.photos + new_photos,
            place: plant.place
          )
        )
      end
    rescue ActiveRecord::RecordNotUnique # two requests at the same time: the unique index lets only one through
      Failure[:already_pending, plant]
    end

    # A file that cannot be read fails the whole request, with the reason on the form.
    def add_new_photos(plant, request)
      photos = request.new_photos.map do |file|
        yield Photos::Add.new.call(subject: plant, file:).or { |(_code, upload)| refuse_photo(request, upload) }
      end
      Success(photos)
    end

    def refuse_photo(request, upload)
      upload.errors.messages_for(:file).each { |message| request.errors.add(:new_photos, message) }
      Failure[:invalid, request]
    end
  end
end
