module Recipes
  # "Depuis un lien" (docs/conception/cuisine.md, § 7): reads the page of a recipe on another site, finds the
  # schema.org Recipe in it and gives back a RecipeImport::Draft to pre-fill the form. Nothing is saved.
  # Failure[:invalid_url | :refused_address | :unreachable | :too_large | :not_html | :no_recipe].
  class ImportFromLink
    include Dry::Monads[:result, :do]

    def call(url:)
      return Failure[:invalid_url] if url.blank?

      page = yield fetch(url)
      node = RecipeImport::JsonLd.recipe_from(page.body)
      draft = RecipeImport::DraftBuilder.call(node, url: page.url)
      return Failure[:no_recipe] unless draft

      Success(draft)
    end

    private

    def fetch(url)
      Success(RecipeImport.fetcher.fetch(url))
    rescue RecipeImport::FetchError => error
      Failure[error.code]
    end
  end
end
