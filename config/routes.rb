Rails.application.routes.draw do
  resource :session
  resource :account, only: [ :edit, :update, :destroy ]
  # Public, required by the app stores: what the app stores and how to delete one's account.
  get "confidentialite", to: "privacy#show", as: :privacy
  # The members of the current household and the invitations (ADR 0019).
  resources :members, only: [ :index, :new, :create, :edit, :update, :destroy ] do
    resource :resend, only: :create, module: :members
    resource :access, only: :update, module: :members
  end

  # The admin panel (ADR 0025): the accounts, and the sponsorships not used yet (ADR 0024).
  scope ENV.fetch("ADMIN_NAMESPACE", "nimda") do
    namespace :admin do
      resources :users, only: [ :index, :show, :new, :create, :edit, :update ] do
        member do
          patch :disable
          patch :enable
        end
      end
      resources :invitations, only: [ :index, :show, :destroy ] do
        post :resend, on: :member
      end
      root to: "users#index"
    end
  end

  resources :invitations, only: :show, param: :token do
    resource :acceptance, only: :create, module: :invitations
  end
  resource :notification_settings, only: [ :edit, :update ]
  resources :push_devices, only: :create
  resource :test_notification, only: :create
  get "configurations/android_v1", to: "configurations#android_v1", as: :android_v1_configuration
  # Called by the apps without a session (ADR 0021). Versioned: a breaking change gets a v2.
  namespace :api do
    namespace :v1 do
      resources :push_completions, only: :create
    end
  end
  resources :passwords, param: :token

  # "Changer de foyer", the dialog opened by the household line of the sections (ADR 0033).
  namespace :households do
    resource :switcher, only: :show
  end
  resources :households, only: [ :index, :new, :create, :edit, :update ] do
    resource :selection, only: :create, module: :households
    resources :locations, only: :create
  end
  resources :locations, only: [ :index, :edit, :update, :destroy ]
  resources :address_suggestions, only: :index
  # The sections of the app (Section), opened from the wall: today first.
  get "today", to: "home#show", as: :today
  # What was the page of Maison, now the wall: the tab of an older Android app still asks for it.
  get "house", to: redirect("/", status: 302), as: :house
  # The agenda's week view (?week=2026-12-07): today's list is /today, apart from the agenda.
  get "agenda", to: "agenda_weeks#show", as: :agenda
  # The agenda's month view (?month=2026-12), a day of the agenda and what is late (modals in the Android app).
  get "agenda/month", to: "agenda_months#show", as: :agenda_month
  get "agenda/days/:date", to: "agenda_days#show", as: :agenda_day, constraints: { date: /\d{4}-\d{2}-\d{2}/ }
  get "agenda/late", to: "agenda_late#show", as: :agenda_late
  # "Que voulez-vous ajouter ?" (the + of the wall), and the tasks of the house itself (bins…).
  get "house/new", to: "house#new", as: :new_house_item
  get "house/tasks", to: "house_tasks#index", as: :house_tasks
  # The history (one line per task) replaces the journal; the old address still leads there (Android tab, links).
  resource :history, only: :show, controller: "history"
  get "journal", to: redirect("/history", status: 302)
  resource :settings, only: :show
  resources :plants do
    resource :archive, only: [ :create, :destroy ], module: :plants
    # Dragged to another location from the list of plants.
    resource :location, only: :update, module: :plants
    resources :tasks, only: [ :new, :create ]
    resources :photos, only: [ :create, :show, :edit, :update, :destroy ] do
      # This photo becomes the face of the plant.
      resource :cover, only: :create, controller: "plants/covers"
    end
    # Comments (ADR 0026): written here, or from a task of the plant.
    resources :comments, only: :create
    resources :analyses, only: [ :new, :create, :show ], module: :plants do
      member do
        post :accept_species
        post :accept_watering
        post "actions/:index/accept", action: :accept_action, as: :accept_action, constraints: { index: /\d+/ }
      end
      resources :questions, only: :create, controller: "analysis_questions" do
        post :ask_again, on: :member
      end
    end
  end
  # The shopping list of the household (docs/conception/liste-de-courses.md), a tab of its own. The clearing first:
  # "courses/clearance" and "courses/stores" would otherwise be read as articles.
  resource :shopping_clearance, only: [ :create, :destroy ], path: "courses/clearance"
  resources :stores, path: "courses/stores", except: :show
  resources :shopping_items, path: "courses", only: [ :index, :create, :edit, :update, :destroy ] do
    resource :check, only: [ :create, :destroy ], module: :shopping_items
    resource :placement, only: :update, module: :shopping_items
    resource :quantity, only: :update, module: :shopping_items
  end
  # Practical information of the house (UX review v3): the Wi-Fi, the gate code, the meters.
  resources :household_infos, path: "infos", except: :show
  # Useful addresses of the house (ADR 0029): a doctor, a plumber, a restaurant. show is the sheet (a modal).
  # Retrouver l'adresse (ADR 0030): Google Places through the server. Before the contacts: "suggestions" is no id.
  namespace :contacts, path: "adresses" do
    resources :place_suggestions, path: "suggestions", only: [ :index, :show ]
  end
  resources :contacts, path: "adresses" do
    resource :favorite, only: [ :create, :destroy ], module: :contacts
  end
  # "Transcrire" of a new recipe (a pasted text or a link), before the recipes: it is not the sheet of one.
  resource :recipe_transcription, path: "recettes/transcription", controller: "recipes/transcriptions", only: :create
  # The recipes of the house (ADR 0031, "Cuisine"). show is the sheet (a modal).
  # "Ajouter aux courses" of its ingredients, and its "Annuler".
  # Its notes (comments, ADR 0026), the opinion of each member and its "faite aujourd'hui", its cooking mode.
  resources :recipes, path: "recettes" do
    resource :shopping_addition, only: [ :create, :destroy ], path: "courses", module: :recipes
    resource :rating, only: :update, path: "avis", module: :recipes
    resource :cooking, only: :create, path: "faite", module: :recipes
    # The full-screen cooking mode, step by step; "Terminé" (create) notes it cooked today.
    resource :cooking_mode, only: [ :show, :create ], path: "cuisiner", module: :recipes
    resources :comments, only: :create
  end
  # What the household maintains (ADR 0016): "equipment" is uncountable, its list is equipment_index_path.
  resources :equipment do
    # The screen after adding one: its suggested upkeep tasks.
    resource :suggestions, only: [ :new, :create ], module: :equipments
    resources :tasks, only: [ :new, :create ]
    resources :photos, only: [ :create, :show, :edit, :update, :destroy ]
    resources :comments, only: :create
  end
  # The next dates of the rhythm as typed in the task form (a Turbo Frame refreshed on each change).
  resource :rhythm_preview, only: :show
  # A task without subject is created here (the house); show is the task sheet.
  resources :tasks, only: [ :new, :create, :show, :edit, :update, :destroy ] do
    resources :photos, only: [ :create, :show, :edit, :update, :destroy ]
    # "Fait" on a task done when needed (no open occurrence).
    resource :completion, only: [ :new, :create ], module: :tasks
    # A comment written from the sheet: it belongs to the task's element, if any (ADR 0026).
    resources :comments, only: :create
  end
  resources :comments, only: [ :edit, :update, :destroy ]
  resources :task_occurrences, only: [] do
    resource :completion, only: [ :new, :create, :destroy ], module: :task_occurrences
    resource :postponement, only: [ :create, :destroy ], module: :task_occurrences
  end
  # Several occurrences at once: "Arroser · 4" on the home page, and the "Annuler" of a toast.
  resource :task_occurrences_batch_completion, only: [ :new, :create, :destroy ], path: "task_occurrences/completions",
                                               controller: "task_occurrences/batch_completions"
  namespace :today do
    # Detail of the watering line of the home page: the plants to water, to uncheck those not done.
    resource :watering, only: :show
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # The e-mails of development, read in the browser instead of sent (letter_opener_web). Never behind bin/tunnel: its
  # address is public and these e-mails hold invitation and password reset links.
  mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development? && ENV["DEV_TUNNEL"].blank?

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # The wall: a poster per section (docs/conception/affiches-composants.md).
  root "wall#show"
end
