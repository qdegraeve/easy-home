module RecipeImport
  # A page that could not be read. The code says why, for the message shown to the person:
  # :invalid_url, :refused_address, :unreachable, :too_large, :not_html.
  class FetchError < StandardError
    CODES = [ :invalid_url, :refused_address, :unreachable, :too_large, :not_html ].freeze

    attr_reader :code

    def initialize(code)
      raise(ArgumentError, "Unknown code #{code.inspect}") unless CODES.include?(code)

      @code = code
      super("Recipe page not read: #{code}")
    end
  end
end
