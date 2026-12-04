module Shopping
  # Tells every page showing the shopping list of the household to refresh itself (Turbo morph, through Solid Cable):
  # an article added on one phone appears on the others. The page that made the change is not refreshed twice: its
  # request carries a Turbo request id, which Turbo ignores when the refresh comes back to it.
  class RefreshList
    include Dry::Monads[:result]

    def call(household:)
      Turbo::StreamsChannel.broadcast_refresh_to(household, :shopping)
      Success()
    end
  end
end
