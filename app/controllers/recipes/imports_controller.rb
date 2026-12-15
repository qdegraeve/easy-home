module Recipes
  # "Depuis un lien" of a new recipe (docs/conception/cuisine.md, § 7): the address of a recipe on another site (new),
  # then the form of a recipe filled with what the page describes (create), to read, correct and save: nothing is
  # saved here. The reading is limited to 20 an hour for each member (not each address: behind the proxy, all would
  # look alike).
  class ImportsController < ApplicationController
    # Its own store: the cache of the test environment is a null store, which would never limit anything.
    RATE_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new

    rate_limit(
      to: 20,
      within: 1.hour,
      by: -> { Current.user.id },
      with: -> { render_failure(:rate_limited) },
      store: RATE_LIMIT_STORE,
      only: :create
    )

    def new
      household = current_household
      return redirect_to(new_household_path) unless household

      authorize Recipe.new(household:), :create?
    end

    def create
      household = current_household
      return redirect_to(new_household_path) unless household

      household_recipe = household.recipes.build
      authorize household_recipe, :create?
      result = Recipes::ImportFromLink.new.call(url: submitted_url)
      return render_failure(result.failure.first) if result.failure?

      @draft = result.value!
      @recipe = household_recipe
      @recipe.assign_attributes(@draft.attributes)
      # Turbo wants a redirect or an error status for a form that answers with a page.
      render :create, status: :unprocessable_content
    end

    private

    def submitted_url
      params[:url].to_s.strip
    end

    def render_failure(code)
      @url = submitted_url
      @error = t("recipes.imports.errors.#{code}")
      render :new, status: (code == :rate_limited ? :too_many_requests : :unprocessable_content)
    end
  end
end
