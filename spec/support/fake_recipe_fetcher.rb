# Fake recipe page fetcher, injected by default in every spec (ADR 0031): no page is read from the network. A spec
# gives the page of an address with #serve, or makes it fail with #fail_with; any other address is unreachable.
class FakeRecipeFetcher
  attr_reader :requested

  def initialize
    @pages = {}
    @failures = {}
    @requested = []
  end

  def serve(url, body)
    @pages[url] = body
  end

  def fail_with(url, code)
    @failures[url] = code
  end

  def fetch(url)
    @requested << url
    raise(RecipeImport::FetchError, @failures.fetch(url)) if @failures.key?(url)
    raise(RecipeImport::FetchError, :unreachable) unless @pages.key?(url)

    RecipeImport::Page.new(url:, body: @pages.fetch(url))
  end
end

RSpec.configure do |config|
  config.before do
    RecipeImport.fetcher = FakeRecipeFetcher.new
  end

  config.after do
    RecipeImport.fetcher = nil
  end
end
