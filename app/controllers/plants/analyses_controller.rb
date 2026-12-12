module Plants
  # AI analyses of a plant (ADR 0008).
  class AnalysesController < ApplicationController
    def new
      @plant = find_plant
      authorize PlantAnalysis.new(plant: @plant)
      # `note`: prefilled when the analysis is restarted after a change of place.
      @request = AnalysisRequest.new(plant: @plant, photo_ids: @plant.photos.limit(1).ids, note: params[:note])
    end

    def create
      @plant = find_plant
      authorize PlantAnalysis.new(plant: @plant)
      # Photos taken in the form become photos of the plant.
      authorize Photo.new(subject: @plant), :create? if analysis_params[:new_photos].present?
      result = Plants::RequestAnalysis.new.call(plant: @plant, user: Current.user, params: analysis_params)

      if result.success?
        # The analysis page: it shows the note and the photos sent, then the result once ready (morph refresh).
        redirect_to plant_analysis_path(@plant, result.value!), notice: t(".success")
      else
        code, @request = result.failure
        return render(:new, status: :unprocessable_content) if code == :invalid
        return redirect_to(@plant, alert: t(".#{code}")) unless turbo_frame_request?

        # In the panel over the plant: told there, the form kept (the plant page would land as an empty panel).
        flash.now[:alert] = t(".#{code}")
        @request = AnalysisRequest.new(
          plant: @plant,
          photo_ids: analysis_params[:photo_ids],
          new_photos: analysis_params[:new_photos],
          note: analysis_params[:note]
        )
        render :new, status: :unprocessable_content
      end
    end

    def show
      @plant = find_plant
      @analysis = @plant.analyses.find(params[:id]).tap { |analysis| authorize analysis }
    end

    def accept_species
      analysis = find_analysis_to_accept
      respond_to_acceptance(Plants::AcceptSpecies.new.call(analysis:), species: analysis.species_name)
    end

    def accept_watering
      analysis = find_analysis_to_accept
      respond_to_acceptance(Plants::AcceptWatering.new.call(analysis:), count: analysis.watering_interval_days)
    end

    def accept_action
      analysis = find_analysis_to_accept
      result = Plants::AcceptAction.new.call(analysis:, index: params[:index].to_i)
      respond_to_acceptance(result, title: result.value_or(nil)&.title)
    end

    private

    def find_analysis_to_accept
      @plant = find_plant
      @analysis = @plant.analyses.find(params[:id]).tap { |analysis| authorize analysis, :accept? }
    end

    # Back to the analysis, where the proposals are: in the panel over the plant page, or as a page.
    def respond_to_acceptance(result, **values)
      analysis_page = plant_analysis_path(@plant, @analysis)
      if result.success?
        redirect_to analysis_page, notice: t(".success", **values)
      else
        redirect_to analysis_page, alert: t("plants.analyses.accept.#{result.failure.first}")
      end
    end

    def find_plant
      policy_scope(Plant).find(params[:plant_id])
    end

    # Optional: without it, the latest photo is analysed. Anything but a hash is a malformed request (400).
    def analysis_params
      value = params.fetch(:plant_analysis, ActionController::Parameters.new)
      raise ActionController::BadRequest unless value.is_a?(ActionController::Parameters)

      value.permit(:note, photo_ids: [], new_photos: [])
    end
  end
end
