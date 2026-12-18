module Contacts
  # "Retrouver l'adresse" of the address form (ADR 0030): the places Google suggests for what is typed (index, a list
  # of choices), then the fields of the chosen one (show, JSON). Called in the background by the form, under one
  # session token. Nothing is saved here. The safeguards of the quota: input checked before Google sees it, a rate
  # limit per user, and a monthly cap of suggestions and details per household.
  class PlaceSuggestionsController < ApplicationController
    include HouseholdChoice

    QUERY_LENGTH = 3..100
    SESSION_FORMAT = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i
    PLACE_ID_FORMAT = /\A[A-Za-z0-9_-]{10,300}\z/
    # Its own store: the cache of the test environment is a null store, which would never limit anything.
    RATE_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new
    TOO_MANY_REQUESTS = -> { head :too_many_requests }

    rate_limit(
      to: 30,
      within: 1.minute,
      by: -> { Current.user.id },
      with: TOO_MANY_REQUESTS,
      store: RATE_LIMIT_STORE,
      name: "suggestions",
      only: :index
    )
    rate_limit(
      to: 10,
      within: 1.minute,
      by: -> { Current.user.id },
      with: TOO_MANY_REQUESTS,
      store: RATE_LIMIT_STORE,
      name: "details",
      only: :show
    )

    def index
      household = searchable_household
      return head(:not_found) unless household

      query = params[:q].to_s.strip
      return head(:unprocessable_content) unless QUERY_LENGTH.cover?(query.length) && valid_session?
      return head(:forbidden) if PlacesUsage.limit_reached?(household)

      @suggestions = Places.client.suggest(
        query:,
        session_token: params[:session],
        latitude: household.latitude,
        longitude: household.longitude
      )
      PlacesUsage.record_suggestions_call!(household)
      render layout: false
    end

    def show
      household = searchable_household
      return head(:not_found) unless household

      return head(:unprocessable_content) unless valid_session? && params[:id].to_s.match?(PLACE_ID_FORMAT)
      return head(:forbidden) if PlacesUsage.limit_reached?(household)

      place = Places.client.details(place_id: params[:id], session_token: params[:session])
      PlacesUsage.record_details_call!(household)
      return head(:bad_gateway) unless place

      render json: place.to_h
    end

    private

    # The household the user adds an address to (the one chosen in the form, else as for a new address), nil when the
    # search is not configured (no key): it does not exist.
    def searchable_household
      return unless Places.enabled?
      return unless current_household

      household = household_for_new(Contact, params[:household_id])
      authorize Contact.new(household:), :create?
      household
    end

    def valid_session?
      params[:session].to_s.match?(SESSION_FORMAT)
    end

    # Background request (fetch): no redirect to sign in, and no return URL pointing to this fragment.
    def request_authentication
      head :unauthorized
    end
  end
end
