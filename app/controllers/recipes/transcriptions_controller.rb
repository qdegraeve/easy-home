module Recipes
  # "Transcrire" of a new recipe (docs/conception/cuisine.md, § 7): the text on the left of the page, pasted or the
  # address of a recipe on another site, gives the recipe on the right, filled, to read, correct and save: nothing is
  # saved here and the text is never kept. An address is read (Recipes::ImportFromLink), any other text is cut into the
  # fields by rules (RecipeImport::TextTranscription). The answer is a Turbo Stream: the right part replaced, or the
  # reason under the text. Limited to 30 an hour for each member, whatever the text (not each address: behind the
  # proxy, all would look alike).
  class TranscriptionsController < ApplicationController
    include RecipeHouseholdChoice

    # Its own store: the cache of the test environment is a null store, which would never limit anything.
    RATE_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new
    WEB_ADDRESS = %r{\Ahttps?://\S+\z}i

    rate_limit(
      to: 30,
      within: 1.hour,
      by: -> { Current.user.id },
      with: -> { render_failure(:rate_limited) },
      store: RATE_LIMIT_STORE,
      only: :create
    )

    def create
      return redirect_to(new_household_path) unless current_household

      @recipe = household_for_new_recipe(params[:household_id]).recipes.build
      authorize @recipe, :create?
      return render_failure(:blank) if submitted_text.blank?

      if submitted_text.match?(WEB_ADDRESS)
        result = Recipes::ImportFromLink.new.call(url: submitted_text)
        return render_failure(result.failure.first) if result.failure?

        @transcription = RecipeImport::Transcription.from_draft(result.value!)
      else
        @transcription = RecipeImport::TextTranscription.call(submitted_text)
      end
      @recipe.assign_attributes(@transcription.attributes)
      render :create
    end

    private

    def submitted_text
      params[:text].to_s.strip
    end

    def render_failure(code)
      status = code == :rate_limited ? :too_many_requests : :unprocessable_content
      render(
        turbo_stream: turbo_stream.update(
          "recipe-transcription-error",
          partial: "recipes/transcriptions/error",
          locals: { message: t("recipes.transcriptions.errors.#{code}") }
        ),
        status:
      )
    end
  end
end
