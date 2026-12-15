# Reading the page of a recipe on another site, to pre-fill the form (ADR 0031, docs/conception/cuisine.md, § 7).
# The fetcher is the only part that touches the network; it is replaced by a fake adapter in tests.
module RecipeImport
  # What the fetcher brings back: the address finally read (after the redirections) and the page, as UTF-8 text.
  Page = Data.define(:url, :body)

  class << self
    attr_writer :fetcher

    def fetcher
      @fetcher ||= Fetcher.new
    end
  end
end
